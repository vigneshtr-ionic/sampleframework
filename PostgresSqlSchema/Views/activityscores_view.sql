CREATE VIEW activityscores_view AS  SELECT learner_activity_completion.activity_id AS activityid,
    learner_activity_completion.user_id AS userid,
    COALESCE(learner_activity_completion.activity_score, (0)::numeric) AS userscorepercentage,
        CASE
            WHEN ((activities.activity_type_id = 2) AND (ap.participant_status = 2) AND (ap.participant_metadata IS NOT NULL)) THEN 'pending evaluation'::character varying
            ELSE
            CASE
                WHEN ((activities.activity_type_id = 2) AND (COALESCE(((asg.grading_settings -> 'allowGrading'::text))::boolean, false) = false)) THEN NULL::character varying
                ELSE COALESCE(learner_activity_completion.activity_result, 'fail'::character varying)
            END
        END AS result
   FROM (((learner_activity_completion
     JOIN activities ON ((learner_activity_completion.activity_id = activities.activity_id)))
     LEFT JOIN assignment_participants ap ON (((ap.assignment_id = learner_activity_completion.activity_id) AND (learner_activity_completion.user_id = ap.participant_user_id))))
     LEFT JOIN assignments asg ON (((asg.assignment_id = learner_activity_completion.activity_id) AND (activities.activity_type_id = 2))))
  WHERE (((activities.activity_type_id = ANY (ARRAY[2, 3])) OR ((activities.activity_type_id = 6) AND ((activities.activity_meta_information)::text ~~ '%thetrainingarcade.com%'::text) AND (learner_activity_completion.completion_metadata IS NOT NULL))) AND (asg.grading_settings IS JSON));