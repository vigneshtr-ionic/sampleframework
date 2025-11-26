CREATE VIEW leaderboard_view AS  SELECT leaderboard.user_id,
    leaderboard.score,
    dense_rank() OVER (ORDER BY leaderboard.score DESC) AS user_rank,
    users.user_contexts,
    users.first_name,
    users.last_name,
    users.profile_pic,
    users.user_status
   FROM (leaderboard
     JOIN users ON ((leaderboard.user_id = users.user_id)))
  WHERE ((leaderboard.is_opted_out = false) AND (users.user_status <> 2) AND (users.user_status <> 4));