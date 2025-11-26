CREATE VIEW modules_view AS  SELECT p.program_id,
    p.program_name,
    m.skill_id,
    s.skill_name,
    m.module_id,
    lower((m.module_name)::text) AS module_name,
    m.module_description,
    lower((mt.type_name)::text) AS module_type,
    m.search_keywords,
    m.search_priority,
    m.target_competency_level,
    m.module_state,
    cpmv.provider_id,
    u.udf_associations,
    mf.udf_fields_with_restriction,
        CASE
            WHEN (m.module_type = 3) THEN ( SELECT mooc_partners.partner_name
               FROM mooc_partners
              WHERE (mooc_partners.partner_id IN ( SELECT mooc_course_catalog.partner_id
                       FROM mooc_course_catalog
                      WHERE (mooc_course_catalog.mooc_course_id = m.module_lessonid))))
            WHEN ((m.module_type = 1) AND (m.module_metadata IS NOT NULL)) THEN COALESCE(( SELECT mooc_partners.partner_name
               FROM mooc_partners
              WHERE (mooc_partners.partner_id = ((m.module_metadata ->> 'modulecoursetype'::text))::integer)), (mt.pluralform)::character varying, mt.type_name)
            ELSE NULL::character varying
        END AS partner_name,
        CASE
            WHEN (((m.module_metadata ->> 'targetaudiencefor'::text))::integer = 2) THEN 0
            ELSE 1
        END AS check_learner_discoverability,
    mtag.module_tags,
    mtag.primary_module_tags,
    mtag.secondary_module_tags,
        CASE
            WHEN (((m.module_type = 2) OR (m.module_state = ANY (ARRAY[2, 4]))) AND (m.allow_self_enrollment = true)) THEN 1
            ELSE 0
        END AS is_learner_searchable,
        CASE
            WHEN ((m.module_type = 2) AND (m.module_metadata IS NOT NULL) AND ((m.module_metadata ->> 'scheduleddate'::text) <> ''::text)) THEN 1
            ELSE
            CASE
                WHEN (m.module_state = ANY (ARRAY[2, 4])) THEN 1
                ELSE 0
            END
        END AS is_trainer_searchable,
    ( SELECT concat('[', string_agg(md.module_dates, ','::text), ']') AS concat
           FROM ( SELECT DISTINCT
                        CASE
                            WHEN ((module_batches.batch_start_date IS NULL) AND (module_batches.batch_end_date IS NOT NULL)) THEN concat('"', to_char(module_batches.batch_end_date, 'yyyymm'::text), '"')
                            WHEN ((module_batches.batch_start_date IS NOT NULL) AND (module_batches.batch_end_date IS NULL)) THEN concat('"', to_char(module_batches.batch_start_date, 'yyyymm'::text), '"')
                            WHEN ((module_batches.batch_start_date IS NULL) AND (module_batches.batch_end_date IS NULL)) THEN NULL::text
                            WHEN (to_char(module_batches.batch_start_date, 'yyyymm'::text) = to_char(module_batches.batch_end_date, 'yyyymm'::text)) THEN concat('"', to_char(module_batches.batch_start_date, 'yyyymm'::text), '"')
                            ELSE concat('"', to_char(module_batches.batch_start_date, 'yyyymm'::text), '"')
                        END AS module_dates,
                    module_batches.module_id
                   FROM module_batches
                  WHERE (module_batches.module_id = m.module_id)) md
          GROUP BY md.module_id) AS module_dates,
    m.updated_on,
        CASE
            WHEN ((b.batch_count IS NULL) AND (m.module_type = 4)) THEN (make_date(1970, 1, 1))::timestamp without time zone
            WHEN ((b.batch_end_date_count <> b.batch_count) AND (m.module_type = 4)) THEN NULL::timestamp without time zone
            ELSE b.batch_end_date
        END AS batch_end_date,
    m.module_author,
    COALESCE(ma.self_enrollment_count, (0)::bigint) AS self_enrollment_count,
        CASE
            WHEN ((m.module_type = 1) AND (m.module_state <> ALL (ARRAY[2, 4]))) THEN NULL::text
            ELSE ma.enrolled_user_ids
        END AS enrolled_user_ids,
        CASE
            WHEN (m.module_type <> 3) THEN ( SELECT concat('[', COALESCE(activitylanguages.language_code, 'en'::text), ']') AS concat
               FROM ( SELECT DISTINCT (module_activities_mapping.mapping_meta_data ->> 'contentLanguage'::text) AS language_code
                       FROM module_activities_mapping
                      WHERE (module_activities_mapping.module_id = m.module_id)) activitylanguages
             LIMIT 1)
            WHEN (m.module_metadata IS NOT NULL) THEN concat('["', COALESCE((m.module_metadata ->> 'language'::text), 'en'::text), '"]')
            ELSE '["en"]'::text
        END AS languages,
        CASE
            WHEN ((m.module_type = 1) OR (m.module_type = 3)) THEN (NULLIF(m.module_est_time, 0))::double precision
            WHEN (m.module_type = 4) THEN (b.estimated_duration)::double precision
            WHEN ((m.module_type = 2) AND (m.module_metadata IS NOT NULL)) THEN (NULLIF((COALESCE((m.module_metadata ->> 'actualsessionduration'::text), (m.module_metadata ->> 'sessionduration'::text)))::numeric(18,2), (0)::numeric))::double precision
            ELSE NULL::double precision
        END AS estimated_duration,
        CASE
            WHEN ((m.module_type = 2) AND (m.module_metadata IS NOT NULL)) THEN ((m.module_metadata ->> 'scheduleddate'::text))::timestamp without time zone
            WHEN (m.module_type = 4) THEN COALESCE(b.batch_start_date, b.batch_end_date)
            ELSE m.module_publish_date
        END AS module_publish_date,
        CASE
            WHEN ((m.module_type = 1) AND (m.module_metadata IS NOT NULL)) THEN
            CASE
                WHEN (((COALESCE((m.module_metadata ->> 'isfixedduedate'::text), '0'::text))::integer = 1) AND ((COALESCE((m.module_metadata ->> 'isduelockneeded'::text), '0'::text))::integer = 1)) THEN m.module_due_date
                ELSE NULL::timestamp without time zone
            END
            ELSE NULL::timestamp without time zone
        END AS fixed_due_date
   FROM (((((((((modules m
     JOIN content_providers_modules_view cpmv ON ((cpmv.module_id = m.module_id)))
     JOIN skills s ON ((s.skill_id = m.skill_id)))
     JOIN programs p ON ((s.program_id = p.program_id)))
     LEFT JOIN ( SELECT module_user_defined_field_associations.module_id,
            concat('[', string_agg(concat('"', module_user_defined_field_associations.field_id, ':', module_user_defined_field_associations.list_item_id, '"'), ','::text), ']') AS udf_associations
           FROM module_user_defined_field_associations
          GROUP BY module_user_defined_field_associations.module_id) u ON ((m.module_id = u.module_id)))
     LEFT JOIN ( SELECT module_field_with_restriction.module_id,
            concat('[', string_agg(concat('"', module_field_with_restriction.field_id, '"'), ','::text), ']') AS udf_fields_with_restriction
           FROM ( SELECT DISTINCT module_user_defined_field_associations.field_id,
                    module_user_defined_field_associations.module_id
                   FROM module_user_defined_field_associations) module_field_with_restriction
          GROUP BY module_field_with_restriction.module_id) mf ON ((m.module_id = mf.module_id)))
     LEFT JOIN ( SELECT mtm.module_id,
            concat('[', string_agg(concat('"', mt_1.tag_id, '"'), ','::text), ']') AS module_tags,
            concat('[', string_agg(
                CASE
                    WHEN (mt_1.is_primary = true) THEN concat('"', mt_1.tag_name, '"')
                    ELSE NULL::text
                END, ','::text), ']') AS primary_module_tags,
            concat('[', string_agg(
                CASE
                    WHEN (mt_1.is_primary = true) THEN NULL::text
                    ELSE concat('"', mt_1.tag_name, '"')
                END, ','::text), ']') AS secondary_module_tags
           FROM (module_tag_mapping mtm
             JOIN module_tags mt_1 ON ((mt_1.tag_id = mtm.tag_id)))
          GROUP BY mtm.module_id) mtag ON ((m.module_id = mtag.module_id)))
     LEFT JOIN ( SELECT modules.module_id,
            max(module_batches.batch_end_date) AS batch_end_date,
            max(module_batches.batch_start_date) AS batch_start_date,
            count(*) AS batch_count,
            count(module_batches.batch_end_date) AS batch_end_date_count,
            (sum(NULLIF(get_estimated_duration_for_classroom(modules.module_id, module_batches.batch_id, fdhrs.value), 0)) / count(1)) AS estimated_duration
           FROM module_batches,
            ((modules
             LEFT JOIN ( SELECT application_settings.setting_value AS value
                   FROM application_settings
                  WHERE (application_settings.setting_id = 13)) tzone ON ((1 = 1)))
             LEFT JOIN ( SELECT ((((application_settings.setting_value)::jsonb -> 'classroommoduleconfig'::text) -> 'fulldayhours'::text))::numeric AS value
                   FROM application_settings
                  WHERE ((application_settings.setting_id = 44) AND (application_settings.setting_value IS NOT NULL) AND (application_settings.setting_value <> ''::text) AND ((application_settings.setting_value IS JSON) = true))) fdhrs ON ((1 = 1)))
          WHERE ((module_batches.module_id = modules.module_id) AND (modules.module_type = 4) AND (module_batches.batch_status = ANY (ARRAY[2, 3, 4])))
          GROUP BY modules.module_id) b ON ((m.module_id = b.module_id)))
     JOIN ( SELECT en_terminology.itemidentifier,
            en_terminology.itemname,
            en_terminology.pluralform,
            mt_1.type_id,
            mt_1.type_name,
            mt_1.item_identifier
           FROM (( SELECT constants_module_types.type_id,
                    constants_module_types.type_name,
                        CASE
                            WHEN (constants_module_types.type_id = 1) THEN 'term_selfpaced_module'::text
                            WHEN (constants_module_types.type_id = 2) THEN 'term_live_module'::text
                            WHEN (constants_module_types.type_id = 3) THEN 'term_mooc_module'::text
                            WHEN (constants_module_types.type_id = 4) THEN 'term_classroom_module'::text
                            ELSE NULL::text
                        END AS item_identifier
                   FROM constants_module_types) mt_1
             LEFT JOIN ( SELECT (en_terminology_1.data ->> 'itemIdentifier'::text) AS itemidentifier,
                    (en_terminology_1.data ->> 'itemName'::text) AS itemname,
                    (en_terminology_1.data ->> 'pluralForm'::text) AS pluralform
                   FROM ( SELECT jsonb_array_elements((organization_information.terminology_information -> 'en'::text)) AS data
                           FROM organization_information) en_terminology_1) en_terminology ON ((mt_1.item_identifier = en_terminology.itemidentifier)))) mt ON ((m.module_type = mt.type_id)))
     LEFT JOIN ( SELECT sum(
                CASE
                    WHEN (module_audiences.enrollment_type = 2) THEN 1
                    ELSE 0
                END) AS self_enrollment_count,
            module_audiences.module_id,
            concat('[', string_agg(concat('"', (module_audiences.user_id)::text, '"'), ','::text), ']') AS enrolled_user_ids,
            max((module_audiences.audience_metadata)::text) AS audience_metadata
           FROM module_audiences
          GROUP BY module_audiences.module_id) ma ON ((m.module_id = ma.module_id)));