CREATE VIEW user_fields_view AS  SELECT udf_summary.user_id,
    (replace(replace(x.feild_id, 'list_item_value_'::text, ''::text), 'field_value_'::text, ''::text))::integer AS feild_id,
    x.field_value
   FROM udf_summary,
    LATERAL jsonb_each_text(to_jsonb(udf_summary.*)) x(feild_id, field_value)
  WHERE (x.feild_id IN ( SELECT unnamed_subquery.columnname
           FROM ( SELECT
                        CASE
                            WHEN (lower((organisation_meta_data_definitions.field_type)::text) = lower('string'::text)) THEN ('field_value_'::text || ((organisation_meta_data_definitions.field_id)::character varying)::text)
                            ELSE ('list_item_value_'::text || ((organisation_meta_data_definitions.field_id)::character varying(10))::text)
                        END AS columnname
                   FROM organisation_meta_data_definitions) unnamed_subquery));