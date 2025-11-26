CREATE VIEW modules_discoverability_view AS  SELECT module_id,
    ( SELECT json_agg(temp_4.*) AS json_agg
           FROM ( SELECT COALESCE(m.allow_self_enrollment, false) AS "coalesce",
                    COALESCE(m.target_competency_level, 0) AS "coalesce",
                    (COALESCE(m.search_keywords, ''::character varying))::text AS "coalesce",
                    ( SELECT COALESCE(( SELECT json_agg(temp_1.*) AS json_agg
                                   FROM ( SELECT mtm.tag_id,
    mt.tag_name,
    mt.is_primary
   FROM (module_tag_mapping mtm
     LEFT JOIN module_tags mt ON ((mt.tag_id = mtm.tag_id)))
  WHERE (mtm.module_id = m.module_id)) temp_1), '[]'::json) AS "coalesce") AS "coalesce",
                    ( SELECT COALESCE(( SELECT json_agg(temp_2.*) AS json_agg
                                   FROM ( SELECT mudfa.field_id,
    mudfa.list_item_id
   FROM module_user_defined_field_associations mudfa
  WHERE (mudfa.module_id = m.module_id)) temp_2), '[]'::json) AS "coalesce") AS "coalesce",
                    ( SELECT COALESCE(( SELECT json_agg(temp_3.*) AS json_agg
                                   FROM ( SELECT mav.attribute_id,
    (COALESCE(mad.attribute_name, ''::character varying))::text AS "coalesce",
    regexp_replace(mav.attribute_value, '[\n\r]+'::text, ' '::text, 'g'::text) AS regexp_replace,
    (ROW(mad.attribute_metadata, ''))::text AS "row"
   FROM (module_attribute_values mav
     LEFT JOIN module_attribute_definitions mad ON ((mad.attribute_id = mav.attribute_id)))
  WHERE (mav.module_id = m.module_id)) temp_3), '[]'::json) AS "coalesce") AS "coalesce") temp_4("coalesce", coalesce_1, coalesce_2, coalesce_3, coalesce_4, coalesce_5)) AS discoverability_settings
   FROM modules m;