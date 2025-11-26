CREATE VIEW flashcard_analytics_by_card_view AS  SELECT fp.card_number,
    fp.card_type,
    sum(iif_sql((COALESCE(la.time_spent, (0)::bigint) = 0), 0, 1)) AS viewed_by_count,
    (sum(COALESCE(la.time_spent, (0)::bigint)) / (iif_sql((sum(iif_sql((la.time_spent = 0), 0, 1)) = 0), (1)::bigint, sum(iif_sql((la.time_spent = 0), 0, 1))))::numeric) AS avg_time_spent,
        CASE
            WHEN (fp.card_type = 'question card'::text) THEN
            CASE
                WHEN ((qr.user_response_metadata ->> 'isCorrect'::text) = 'true'::text) THEN 1
                ELSE 0
            END
            ELSE NULL::integer
        END AS correct_answer_count,
    fp.flashcard_activity_id AS activity_id,
    fp.attempts
   FROM (((( SELECT row_number() OVER (PARTITION BY flashcard_activity_pages.flashcard_activity_id ORDER BY flashcard_activity_pages.page_sequence) AS card_number,
            flashcard_activity_pages.flashcard_activity_id,
                CASE
                    WHEN ((flashcard_activity_pages.page_metadata IS JSON) AND ((flashcard_activity_pages.page_metadata -> 'isQuizTemplate'::text) = 'true'::jsonb)) THEN 'question card'::text
                    ELSE 'flash card'::text
                END AS card_type,
                CASE
                    WHEN ((flashcard_activity_pages.page_metadata IS JSON) AND ((flashcard_activity_pages.page_metadata -> 'isQuizTemplate'::text) = 'true'::jsonb)) THEN (COALESCE((((flashcard_activity_pages.page_metadata -> 'questionConfig'::text) ->> 'reattemptCount'::text))::numeric, (0)::numeric) + (1)::numeric)
                    ELSE NULL::numeric
                END AS attempts,
            flashcard_activity_pages.page_metadata
           FROM flashcard_activity_pages) fp
     LEFT JOIN ( SELECT ((x.key)::integer + 1) AS card_number,
            max((COALESCE((x.value)::numeric, (0)::numeric))::bigint) AS time_spent,
            a.activity_id,
            la_1.user_id
           FROM ((learner_activity_analytics la_1
             JOIN activities a ON ((a.activity_id = la_1.activity_id)))
             CROSS JOIN LATERAL jsonb_each(la_1.meta_data) x(key, value))
          WHERE ((la_1.meta_data IS JSON) AND (a.activity_type_id = 12))
          GROUP BY x.key, a.activity_id, la_1.user_id) la ON (((la.card_number = fp.card_number) AND (la.activity_id = fp.flashcard_activity_id))))
     LEFT JOIN question_collection qc ON (((qc.question_context_id = la.activity_id) AND (qc.question_context_type = 3) AND (((fp.page_metadata -> 'questionId'::text))::numeric = (qc.question_id)::numeric))))
     LEFT JOIN question_user_responses qr ON (((qc.question_id = qr.question_id) AND (qr.user_id = la.user_id))))
  GROUP BY fp.flashcard_activity_id, fp.card_number, fp.card_type, fp.attempts,
        CASE
            WHEN (fp.card_type = 'question card'::text) THEN
            CASE
                WHEN ((qr.user_response_metadata ->> 'isCorrect'::text) = 'true'::text) THEN 1
                ELSE 0
            END
            ELSE NULL::integer
        END;