CREATE VIEW modules_participation_view AS  SELECT module_audiences.id,
    module_audiences.module_id,
    module_audiences.user_id,
    ((module_audiences.participation_log -> 'batchId'::text))::integer AS batchid,
    ((module_audiences.participation_log -> 'attendance'::text))::integer AS attendance,
    ((module_audiences.participation_log -> 'comments'::text))::text AS comments
   FROM module_audiences
  WHERE (module_audiences.participation_log IS JSON)
UNION
 SELECT module_audiences.id,
    module_audiences.module_id,
    module_audiences.user_id,
    ((participation.value -> 'batchId'::text))::integer AS batchid,
    ((participation.value -> 'attendance'::text))::integer AS attendance,
    ((participation.value -> 'comments'::text))::text AS comments
   FROM (module_audiences
     CROSS JOIN LATERAL jsonb_array_elements((module_audiences.participation_log -> 'additionalParticipationLogs'::text)) participation(value))
  WHERE (module_audiences.participation_log IS JSON);