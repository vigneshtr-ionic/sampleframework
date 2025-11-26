CREATE VIEW flashcard_analytics_by_user_view AS  SELECT u.display_name AS user_full_name,
    ts.started_on,
    lc.completed_on,
        CASE
            WHEN (ts.total_time_spent IS NOT NULL) THEN (ts.total_time_spent)::bigint
            ELSE (0)::bigint
        END AS total_time_spent,
        CASE
            WHEN (q.score IS NOT NULL) THEN (q.score)::bigint
            ELSE (0)::bigint
        END AS score,
    a.activity_id,
    u.user_id
   FROM ((((users u
     JOIN ( SELECT sum((la.time_spent)::bigint) AS total_time_spent,
            min(la.started_on) AS started_on,
            la.activity_id,
            la.user_id
           FROM ( SELECT max((x.value)::integer) AS time_spent,
                    min(la_1.start_time) AS started_on,
                    a_1.activity_id,
                    la_1.user_id,
                    x.key
                   FROM ((learner_activity_analytics la_1
                     JOIN activities a_1 ON ((a_1.activity_id = la_1.activity_id)))
                     CROSS JOIN LATERAL jsonb_each(la_1.meta_data) x(key, value))
                  WHERE ((la_1.meta_data IS JSON) AND (a_1.activity_type_id = 12))
                  GROUP BY a_1.activity_id, la_1.user_id, x.key) la
          GROUP BY la.activity_id, la.user_id) ts ON ((ts.user_id = u.user_id)))
     JOIN activities a ON ((a.activity_id = ts.activity_id)))
     LEFT JOIN learner_activity_completion lc ON (((ts.activity_id = lc.activity_id) AND (ts.user_id = lc.user_id))))
     LEFT JOIN ( SELECT sum(
                CASE
                    WHEN ((qr.user_response_metadata ->> 'score'::text) = ''::text) THEN (0)::numeric
                    ELSE ((qr.user_response_metadata -> 'score'::text))::numeric
                END) AS score,
            qr.user_id,
            qc.question_context_type,
            qc.question_context_id AS activity_id
           FROM (question_collection qc
             JOIN question_user_responses qr ON ((qc.question_id = qr.question_id)))
          WHERE (qc.question_context_type = 3)
          GROUP BY qr.user_id, qc.question_context_type, qc.question_context_id) q ON (((q.user_id = u.user_id) AND (ts.activity_id = q.activity_id))));