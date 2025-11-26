CREATE VIEW quizscore_view AS  WITH ctepasscriteriaforactivity AS (
         SELECT activities.activity_id,
                CASE
                    WHEN (COALESCE((activities.activity_meta_information ->> 'passCriteria'::text), ''::text) = ''::text) THEN 0
                    ELSE ((activities.activity_meta_information ->> 'passCriteria'::text))::integer
                END AS passcriteria
           FROM activities
          WHERE ((activities.activity_type_id = 3) AND (activities.activity_meta_information IS NOT NULL) AND (activities.activity_meta_information IS JSON))
        ), ctequizpointsfordifficultylevel AS (
         SELECT activities.activity_id,
            ((markingscheme.value -> 'difficultyLevelId'::text))::numeric(18,1) AS difficultylevelid,
            ((markingscheme.value -> 'positivePoints'::text))::numeric(18,1) AS positivepoints,
            ((markingscheme.value -> 'negativePoints'::text))::numeric(18,1) AS negativepoints,
                CASE
                    WHEN (COALESCE((activities.activity_meta_information ->> 'selectallquestions'::text), ''::text) = ''::text) THEN false
                    WHEN ((activities.activity_meta_information ->> 'selectallquestions'::text) = '0'::text) THEN false
                    WHEN ((activities.activity_meta_information ->> 'selectallquestions'::text) = '1'::text) THEN true
                    WHEN ((activities.activity_meta_information ->> 'selectallquestions'::text) = 'true'::text) THEN true
                    ELSE NULL::boolean
                END AS ignoresubset
           FROM (activities
             CROSS JOIN LATERAL jsonb_array_elements((activities.activity_meta_information -> 'markingScheme'::text)) markingscheme(value))
          WHERE ((activities.activity_type_id = 3) AND (activities.activity_meta_information IS NOT NULL) AND (activities.activity_meta_information IS JSON))
        ), ctesubsetquestiontotalscore AS (
         SELECT activities.activity_id,
            ((qb.value ->> 'id'::text))::integer AS subsetdifficultylevelid,
            sum(((qb.value ->> 'value'::text))::integer) AS totalsubsetquestion
           FROM (activities
             CROSS JOIN LATERAL jsonb_array_elements((activities.activity_meta_information -> 'questionBreakdown'::text)) qb(value))
          WHERE ((activities.activity_type_id = 3) AND (activities.activity_meta_information IS NOT NULL) AND (activities.activity_meta_information IS JSON))
          GROUP BY activities.activity_id, (qb.value ->> 'id'::text)
        ), ctequestionscore AS (
         SELECT activities.activity_id,
            ( SELECT ctequizpointsfordifficultylevel.positivepoints
                   FROM ctequizpointsfordifficultylevel
                  WHERE ((ctequizpointsfordifficultylevel.activity_id = activities.activity_id) AND (ctequizpointsfordifficultylevel.difficultylevelid = (quiz_question_objects.difficulty_level)::numeric))) AS score
           FROM (activities
             JOIN quiz_question_objects ON ((activities.activity_id = quiz_question_objects.quiz_id)))
          WHERE ((activities.activity_type_id = 3) AND (activities.activity_meta_information IS NOT NULL))
        ), cteaggregatescore AS (
         SELECT ctequestionscore.activity_id,
            sum(ctequestionscore.score) AS score
           FROM ctequestionscore
          GROUP BY ctequestionscore.activity_id
        ), ctetotalscoretarget AS (
         SELECT a.activity_id,
            a.totalsubsetscore
           FROM ( SELECT ctequizpointsfordifficultylevel.activity_id,
                    sum(((ctesubsetquestiontotalscore.totalsubsetquestion)::numeric * ctequizpointsfordifficultylevel.positivepoints)) AS totalsubsetscore
                   FROM (ctequizpointsfordifficultylevel
                     JOIN ctesubsetquestiontotalscore ON (((ctesubsetquestiontotalscore.activity_id = ctequizpointsfordifficultylevel.activity_id) AND ((ctesubsetquestiontotalscore.subsetdifficultylevelid)::numeric = ctequizpointsfordifficultylevel.difficultylevelid))))
                  GROUP BY ctequizpointsfordifficultylevel.activity_id) a
        ), ctequizdetails AS (
         SELECT activities.activity_id,
            quiz_participant_answers.participant_user_id AS user_id,
            quiz_participant_answers.question_no,
            ctequizpointsfordifficultylevel.positivepoints AS questionscore,
                CASE
                    WHEN (quiz_participant_answers.is_correct = true) THEN ctequizpointsfordifficultylevel.positivepoints
                    ELSE ctequizpointsfordifficultylevel.negativepoints
                END AS score,
            quiz_participant_answers.is_correct
           FROM (((activities
             JOIN quiz_question_objects ON ((activities.activity_id = quiz_question_objects.quiz_id)))
             JOIN quiz_participant_answers ON (((activities.activity_id = quiz_participant_answers.quiz_id) AND (quiz_question_objects.question_no = quiz_participant_answers.question_no))))
             JOIN ctequizpointsfordifficultylevel ON (((ctequizpointsfordifficultylevel.activity_id = activities.activity_id) AND (ctequizpointsfordifficultylevel.difficultylevelid = (quiz_question_objects.difficulty_level)::numeric))))
          WHERE (activities.activity_type_id = 3)
        ), ctecomputedtotalscore AS (
         SELECT ctequizpointsfordifficultylevel.activity_id,
            iif_sql((ctequizpointsfordifficultylevel.ignoresubset = false), ctetotalscoretarget.totalsubsetscore, cteaggregatescore.score) AS questiontotalscore
           FROM ((ctequizpointsfordifficultylevel
             JOIN cteaggregatescore ON ((cteaggregatescore.activity_id = ctequizpointsfordifficultylevel.activity_id)))
             LEFT JOIN ctetotalscoretarget ON ((ctetotalscoretarget.activity_id = ctequizpointsfordifficultylevel.activity_id)))
          GROUP BY ctequizpointsfordifficultylevel.activity_id, (iif_sql((ctequizpointsfordifficultylevel.ignoresubset = false), ctetotalscoretarget.totalsubsetscore, cteaggregatescore.score))
        )
 SELECT activity_id AS activityid,
    user_id AS userid,
    sum(score) AS userscore,
    ( SELECT ctecomputedtotalscore.questiontotalscore
           FROM ctecomputedtotalscore
          WHERE (ctecomputedtotalscore.activity_id = basetable.activity_id)
         LIMIT 1) AS questiontotalscore,
        CASE
            WHEN (sum(COALESCE(score, (0)::numeric)) > (0)::numeric) THEN
            CASE
                WHEN (sum(COALESCE(questionscore, (0)::numeric)) > (0)::numeric) THEN (COALESCE(((sum(COALESCE(score, (0)::numeric)) / sum(questionscore)) * (100)::numeric), (0)::numeric))::numeric(18,0)
                ELSE (COALESCE(sum(COALESCE(score, (0)::numeric)), (0)::numeric))::numeric(18,0)
            END
            ELSE (0)::numeric
        END AS userscorepercentage,
        CASE
            WHEN (0 < ( SELECT cpc.passcriteria
               FROM ctepasscriteriaforactivity cpc
              WHERE (cpc.activity_id = basetable.activity_id))) THEN
            CASE
                WHEN (sum(questionscore) > (0)::numeric) THEN
                CASE
                    WHEN (round(((sum(score) / sum(questionscore)) * (100)::numeric), 0) >= (( SELECT cpc.passcriteria
                       FROM ctepasscriteriaforactivity cpc
                      WHERE (cpc.activity_id = basetable.activity_id)))::numeric) THEN 'pass'::text
                    ELSE 'fail'::text
                END
                ELSE 'pass'::text
            END
            ELSE 'pass'::text
        END AS result,
    sum(is_correct) AS correctcount,
    ( SELECT count(qqo.question_no) AS count
           FROM quiz_question_objects qqo
          WHERE (qqo.quiz_id = basetable.activity_id)) AS questioncount
   FROM ( SELECT ctequizdetails.activity_id,
            ctequizdetails.user_id,
            ctequizdetails.question_no,
            ctequizdetails.questionscore,
            max(ctequizdetails.score) AS score,
            max((COALESCE(ctequizdetails.is_correct, false))::integer) AS is_correct
           FROM ctequizdetails
          GROUP BY ctequizdetails.activity_id, ctequizdetails.user_id, ctequizdetails.question_no, ctequizdetails.questionscore) basetable
  GROUP BY activity_id, user_id;