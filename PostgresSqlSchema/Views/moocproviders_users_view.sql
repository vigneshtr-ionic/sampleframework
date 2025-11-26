CREATE VIEW moocproviders_users_view AS  WITH providerscte AS (
         SELECT cpp.rule_id,
            (cpp.mooc_access -> 'providerIds'::text) AS mooc,
            eudfa.field_id,
            string_agg((eudfa.list_item_id)::text, ','::text) AS field_value,
            count(eudfa.field_id) OVER (PARTITION BY cpp.rule_id) AS totalconditions
           FROM (content_provider_permissions cpp
             JOIN entity_user_defined_field_associations eudfa ON (((cpp.rule_id = eudfa.context_id) AND (eudfa.context_type = 4))))
          GROUP BY eudfa.field_id, cpp.rule_id, (cpp.mooc_access -> 'providerIds'::text)
        ), userscte AS (
         SELECT umd.user_id,
            p.rule_id,
            p.mooc
           FROM (user_meta_data umd
             JOIN providerscte p ON (((umd.field_id = p.field_id) AND ((umd.field_value)::text IN ( SELECT value.value
                   FROM unnest(string_to_array(p.field_value, ','::text)) value(value))))))
          GROUP BY umd.user_id, p.rule_id, p.totalconditions, p.mooc
         HAVING (count(umd.user_id) = p.totalconditions)
        )
 SELECT DISTINCT u.user_id AS userid,
    m.value AS providerid
   FROM (userscte u
     CROSS JOIN LATERAL jsonb_array_elements(u.mooc) m(value));