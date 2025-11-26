CREATE VIEW module_trainers_view AS  SELECT modules.module_id,
    'presenter'::text AS trainer_type,
    ((modules.module_metadata ->> 'sessionPresenterId'::text))::integer AS trainer_id
   FROM modules
  WHERE ((modules.module_type = 2) AND (modules.module_metadata IS NOT NULL))
UNION
 SELECT m.module_id,
    'moderator'::text AS trainer_type,
    u.user_id AS trainer_id
   FROM ((modules m
     CROSS JOIN LATERAL jsonb_array_elements((m.module_metadata -> 'moderators'::text)) meta(value))
     JOIN users u ON ((u.user_id = (meta.value)::integer)))
  WHERE ((m.module_type = 2) AND (m.module_metadata IS NOT NULL) AND (m.module_metadata IS JSON))
UNION
 SELECT modules.module_id,
    'privateauthor'::text AS trainer_type,
    modules.module_author AS trainer_id
   FROM modules
  WHERE ((modules.module_metadata IS NOT NULL) AND (((modules.module_metadata -> 'isPrivate'::text))::boolean = true));