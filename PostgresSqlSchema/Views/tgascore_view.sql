CREATE VIEW tgascore_view AS  SELECT userid,
    activityid,
    questioncount,
    percentrequired,
        CASE
            WHEN (max(percentagecorrect) > (100)::numeric) THEN (100)::numeric
            ELSE max(percentagecorrect)
        END AS userscorepercentage,
        CASE
            WHEN (max(percentagecorrect) > percentrequired) THEN 'pass'::text
            ELSE 'fail'::text
        END AS result
   FROM ( SELECT learner_activity_completion.user_id AS userid,
            learner_activity_completion.activity_id AS activityid,
            ((activities.activity_meta_information -> 'questionCount'::text))::numeric AS questioncount,
            ((activities.activity_meta_information -> 'percentRequired'::text))::numeric AS percentrequired,
            (learner_activity_completion.completion_metadata -> 'total_answered'::text) AS totalanswered,
            (learner_activity_completion.completion_metadata -> 'total_correct'::text) AS totalcorrect,
            (learner_activity_completion.completion_metadata -> 'total_incorrect'::text) AS totalincorrect,
            ((((learner_activity_completion.completion_metadata -> 'total_correct'::text))::numeric / ((activities.activity_meta_information -> 'questionCount'::text))::numeric) * (100)::numeric) AS percentagecorrect
           FROM (learner_activity_completion
             JOIN activities ON ((learner_activity_completion.activity_id = activities.activity_id)))
          WHERE ((activities.activity_type_id = 6) AND ((activities.activity_meta_information)::text ~~ '%thetrainingarcade.com%'::text) AND (learner_activity_completion.completion_metadata IS NOT NULL))) a
  GROUP BY userid, activityid, questioncount, percentrequired;