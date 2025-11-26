CREATE VIEW user_sessions_view AS  SELECT user_sessions.user_id,
    user_sessions.session_identifier,
    user_sessions.login_time,
    user_sessions.logout_time,
    user_sessions.performed_logout,
    user_sessions.browser_details,
    user_sessions.updated_on,
    user_sessions.client_ip
   FROM user_sessions
UNION ALL
 SELECT user_sessions_archived.user_id,
    user_sessions_archived.session_identifier,
    user_sessions_archived.login_time,
    user_sessions_archived.logout_time,
    user_sessions_archived.performed_logout,
    user_sessions_archived.browser_details,
    user_sessions_archived.updated_on,
    user_sessions_archived.client_ip
   FROM user_sessions_archived;