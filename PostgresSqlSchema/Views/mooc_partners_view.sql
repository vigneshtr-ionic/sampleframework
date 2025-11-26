CREATE VIEW mooc_partners_view AS  SELECT DISTINCT
        CASE
            WHEN ((partner_id >= 20000) AND (partner_id < 30000)) THEN 20000
            WHEN ((partner_id >= 30000) AND (partner_id < 40000)) THEN 30000
            ELSE partner_id
        END AS id,
        CASE
            WHEN ((partner_id >= 20000) AND (partner_id < 30000)) THEN 'go1'::character varying
            WHEN ((partner_id >= 30000) AND (partner_id < 40000)) THEN 'opensesame'::character varying
            ELSE partner_name
        END AS name,
        CASE
            WHEN ((partner_id >= 20000) AND (partner_id < 30000)) THEN 'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/modulecoursetypes/go1-transparent.png'::text
            WHEN ((partner_id >= 30000) AND (partner_id < 40000)) THEN 'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/modulecoursetypes/opensesame-transparent.png'::text
            ELSE COALESCE((meta_data ->> 'icon'::text), (meta_data ->> 'imageurl'::text), ''::text)
        END AS icon
   FROM mooc_partners mp
  WHERE (partner_id < 50000);