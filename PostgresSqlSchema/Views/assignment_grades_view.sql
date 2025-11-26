CREATE VIEW assignment_grades_view AS  SELECT activity_id AS activityid,
    user_id AS userid,
        CASE
            WHEN (total_score > (0)::numeric) THEN ((((100)::numeric * avg_score) / total_score))::numeric(18,2)
            ELSE (100)::numeric(18,2)
        END AS userscorepercentage,
    result
   FROM assignment_scores_view
  WHERE (participant_status = ANY (ARRAY[4, 7]));