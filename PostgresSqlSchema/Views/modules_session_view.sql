CREATE VIEW modules_session_view AS  SELECT ma.id,
    ma.module_id,
    ma.user_id,
    ((ma.participation_log -> 'batchId'::text))::integer AS batchid,
    ((sessions.value -> 'sessionId'::text))::integer AS sessionid,
    ((sessions.value -> 'attendance'::text))::integer AS attendance,
    ((sessions.value -> 'comments'::text))::text AS comments
   FROM (module_audiences ma
     CROSS JOIN LATERAL jsonb_array_elements((ma.participation_log -> 'sessionParticipationLog'::text)) sessions(value));