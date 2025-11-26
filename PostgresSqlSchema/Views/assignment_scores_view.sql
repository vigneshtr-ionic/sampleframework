CREATE VIEW assignment_scores_view AS  WITH cteassignmentmetadata AS (
         SELECT ass.assignment_id,
            sum(
                CASE
                    WHEN ((x.value ->> 'maxPoint'::text) = ''::text) THEN (0)::numeric
                    ELSE (((x.value ->> 'maxPoint'::text))::integer)::numeric
                END) AS total_score,
            ((ass.grading_settings -> 'allowGrading'::text))::boolean AS allowgrading
           FROM (assignments ass
             CROSS JOIN LATERAL jsonb_array_elements((ass.grading_settings -> 'grades'::text)) x(value))
          WHERE ((ass.grading_settings IS NOT NULL) AND (ass.grading_settings IS JSON))
          GROUP BY ass.assignment_id
        ), cteparticipantresponses AS (
         SELECT asp.assignment_id,
            asp.participant_user_id,
            max(asp.participant_status) AS participant_status,
            sum(
                CASE
                    WHEN ((qsr.user_response_metadata ->> 'grade'::text) = ''::text) THEN (0)::numeric(18,2)
                    ELSE ((qsr.user_response_metadata ->> 'grade'::text))::numeric(18,2)
                END) AS user_score,
            sum(((qsr.user_response_metadata -> 'averageGrade'::text))::numeric(18,2)) AS avg_score,
            max((qsr.user_response_metadata ->> 'comment'::text)) AS comment
           FROM ((assignment_participants asp
             LEFT JOIN question_collection qc ON ((qc.question_context_id = asp.assignment_id)))
             JOIN question_user_responses qsr ON (((qc.question_id = qsr.question_id) AND (qsr.user_id = asp.participant_user_id))))
          GROUP BY asp.assignment_id, asp.participant_user_id
        )
 SELECT amd.assignment_id AS activity_id,
    pr.participant_user_id AS user_id,
    amd.total_score,
    pr.user_score,
    pr.avg_score,
    pr.comment,
    pr.participant_status,
        CASE
            WHEN (pr.participant_status <> ALL (ARRAY[4, 7])) THEN NULL::text
            WHEN ((((a.activity_meta_information -> 'passPercentage'::text))::numeric <=
            CASE
                WHEN (amd.total_score > (0)::numeric) THEN ((((100)::numeric * pr.avg_score) / amd.total_score))::numeric(18,2)
                ELSE (100)::numeric(18,2)
            END) OR (((a.activity_meta_information -> 'passPercentage'::text) IS NULL) AND (pr.participant_status = ANY (ARRAY[4, 7])))) THEN 'pass'::text
            ELSE 'fail'::text
        END AS result
   FROM ((cteassignmentmetadata amd
     JOIN activities a ON (((amd.assignment_id = a.activity_id) AND (a.activity_type_id = 2))))
     JOIN cteparticipantresponses pr ON ((pr.assignment_id = amd.assignment_id)))
  WHERE (a.activity_meta_information IS JSON);