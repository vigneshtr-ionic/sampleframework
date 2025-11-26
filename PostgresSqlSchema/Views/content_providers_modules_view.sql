CREATE VIEW content_providers_modules_view AS  SELECT
        CASE
            WHEN (m.module_type = 3) THEN mp.partner_id
            WHEN ((m.module_type = 1) AND (((m.module_metadata ->> 'modulecoursetype'::text))::integer >= 20000) AND (((m.module_metadata ->> 'modulecoursetype'::text))::integer < 30000)) THEN 20000
            WHEN ((m.module_type = 1) AND (((m.module_metadata ->> 'modulecoursetype'::text))::integer >= 30000) AND (((m.module_metadata ->> 'modulecoursetype'::text))::integer < 40000)) THEN 30000
            ELSE 0
        END AS provider_id,
        CASE
            WHEN (m.module_type = 3) THEN mp.partner_name
            WHEN ((m.module_type = 1) AND (((m.module_metadata ->> 'modulecoursetype'::text))::integer >= 20000) AND (((m.module_metadata ->> 'modulecoursetype'::text))::integer < 30000)) THEN 'go1'::character varying
            WHEN ((m.module_type = 1) AND (((m.module_metadata ->> 'modulecoursetype'::text))::integer >= 30000) AND (((m.module_metadata ->> 'modulecoursetype'::text))::integer < 40000)) THEN 'opensesame'::character varying
            ELSE 'self-paced modules'::character varying
        END AS provider_name,
    m.module_id
   FROM ((modules m
     LEFT JOIN mooc_course_catalog mcc ON ((m.module_lessonid = mcc.mooc_course_id)))
     LEFT JOIN mooc_partners mp ON ((mp.partner_id = mcc.partner_id)));