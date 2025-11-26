CREATE VIEW flashcard_analytics_by_user_card_view AS  SELECT (la.s_no + 1) AS card_number,
    u.display_name AS user_full_name,
    la.time_spent,
    u.user_id,
    la.activity_id,
    (qr.user_response_metadata -> 'score'::text) AS score,
    (COALESCE(((qr.user_response_metadata -> 'pastAttemptsCount'::text))::numeric, (0)::numeric) + (1)::numeric) AS attempts,
        CASE
            WHEN ((fp.page_metadata IS JSON) AND ((fp.page_metadata ->> 'isQuizTemplate'::text) = 'true'::text)) THEN 'question card'::text
            ELSE 'flash card'::text
        END AS card_type
   FROM ((((( SELECT (row_number() OVER (PARTITION BY flashcard_activity_pages.flashcard_activity_id ORDER BY flashcard_activity_pages.page_sequence) - 1) AS s_no,
            flashcard_activity_pages.flashcard_activity_id,
            flashcard_activity_pages.flashcard_page_id,
            flashcard_activity_pages.page_sequence,
            flashcard_activity_pages.page_metadata,
            flashcard_activity_pages.updated_on
           FROM flashcard_activity_pages) fp
     JOIN ( SELECT (x.key)::integer AS s_no,
            max((COALESCE((x.value)::numeric, (0)::numeric))::bigint) AS time_spent,
            a.activity_id,
            la_1.user_id
           FROM ((learner_activity_analytics la_1
             JOIN activities a ON ((a.activity_id = la_1.activity_id)))
             CROSS JOIN LATERAL jsonb_each(la_1.meta_data) x(key, value))
          WHERE ((la_1.meta_data IS JSON) AND (a.activity_type_id = 12))
          GROUP BY x.key, a.activity_id, la_1.user_id) la ON (((fp.flashcard_activity_id = la.activity_id) AND (fp.s_no = la.s_no))))
     JOIN users u ON ((u.user_id = la.user_id)))
     LEFT JOIN question_collection qc ON (((qc.question_context_id = la.activity_id) AND (qc.question_context_type = 3) AND (((fp.page_metadata -> 'questionId'::text))::numeric = (qc.question_id)::numeric))))
     LEFT JOIN question_user_responses qr ON (((qc.question_id = qr.question_id) AND (qr.user_id = u.user_id))));