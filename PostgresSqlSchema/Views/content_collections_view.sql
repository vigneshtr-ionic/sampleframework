CREATE VIEW content_collections_view AS  WITH content_collection_audience_for_modules AS (
         SELECT lj.journey_id AS content_collection_id,
                CASE
                    WHEN ((lj.journey_metadata IS JSON) AND ((lj.journey_metadata ->> 'isPublished'::text) = 'true'::text)) THEN 1
                    ELSE 0
                END AS is_collection_published,
            m.module_id AS content_id,
            ma.user_id,
            COALESCE(ma.is_complete, false) AS is_user_completed,
            ma.last_accessed_on,
                CASE
                    WHEN ((lj.journey_metadata IS JSON) AND ((lj.journey_metadata ->> 'isPublished'::text) = 'true'::text) AND (ma.published_on IS NOT NULL)) THEN iif_sql((ma.published_on > COALESCE(((lj.journey_metadata ->> 'publishedOn'::text))::timestamp without time zone, (make_date(1753, 1, 1))::timestamp without time zone)), ma.published_on, COALESCE(((lj.journey_metadata ->> 'publishedOn'::text))::timestamp without time zone, (make_date(1753, 1, 1))::timestamp without time zone))
                    ELSE NULL::timestamp without time zone
                END AS enrolled_on,
            ma.completed_on,
            ma.completion_percentage,
            1 AS learning_item_type,
            jml.mandatory_item_id
           FROM (((learner_journeys lj
             LEFT JOIN journey_mandatory_learning jml ON (((lj.journey_id = jml.journey_id) AND (jml.learning_item_type = 1))))
             LEFT JOIN modules m ON ((m.module_id = jml.learning_item_id)))
             LEFT JOIN module_audiences ma ON (((m.module_id = ma.module_id) AND ((((lj.journey_metadata -> 'audienceType'::text))::numeric = (1)::numeric) OR (ma.user_id IS NOT NULL)))))
          WHERE (lj.journey_type = 3)
        ), is_artifact_enabled AS (
         SELECT 1 AS is_enabled
           FROM application_settings
          WHERE ((application_settings.setting_id = 44) AND (((((application_settings.setting_value)::json -> 'artifactmoduleconfig'::text) ->> 'enabled'::text))::integer = 1))
        ), content_collection_audience_for_artifacts AS (
         SELECT lj.journey_id AS content_collection_id,
            iif_sql(((lj.journey_metadata IS JSON) AND ((lj.journey_metadata ->> 'isPublished'::text) = 'true'::text)), 1, 0) AS is_collection_published,
            a.id AS content_id,
            aa.user_id,
            COALESCE(aa.is_complete, false) AS is_user_completed,
            aa.updated_on AS last_accessed_on,
                CASE
                    WHEN ((lj.journey_metadata IS JSON) AND ((lj.journey_metadata ->> 'isPublished'::text) = 'true'::text) AND (aa.enrolled_on IS NOT NULL)) THEN iif_sql((aa.enrolled_on > COALESCE(((lj.journey_metadata ->> 'publishedOn'::text))::timestamp without time zone, (make_date(1753, 1, 1))::timestamp without time zone)), aa.enrolled_on, COALESCE(((lj.journey_metadata ->> 'publishedOn'::text))::timestamp without time zone, (make_date(1753, 1, 1))::timestamp without time zone))
                    ELSE NULL::timestamp without time zone
                END AS enrolled_on,
            aa.completed_on,
            aa.percentage_completion AS completion_percentage,
            2 AS learning_item_type,
            jml.mandatory_item_id
           FROM (((learner_journeys lj
             LEFT JOIN journey_mandatory_learning jml ON (((lj.journey_id = jml.journey_id) AND (jml.learning_item_type = 2))))
             LEFT JOIN artifacts a ON ((a.id = jml.learning_item_id)))
             LEFT JOIN artifact_audiences aa ON ((((a.artifact_id)::text = (aa.artifact_id)::text) AND ((((lj.journey_metadata -> 'audienceType'::text))::integer = 1) OR (aa.user_id IS NOT NULL)))))
          WHERE ((lj.journey_type = 3) AND (EXISTS ( SELECT 1
                   FROM is_artifact_enabled)))
        )
 SELECT content_collection_audience_for_modules.content_collection_id,
    content_collection_audience_for_modules.is_collection_published,
    content_collection_audience_for_modules.content_id,
    content_collection_audience_for_modules.user_id,
    content_collection_audience_for_modules.is_user_completed,
    content_collection_audience_for_modules.last_accessed_on,
    content_collection_audience_for_modules.enrolled_on,
    content_collection_audience_for_modules.completed_on,
    content_collection_audience_for_modules.completion_percentage,
    content_collection_audience_for_modules.learning_item_type,
    content_collection_audience_for_modules.mandatory_item_id
   FROM content_collection_audience_for_modules
UNION
 SELECT content_collection_audience_for_artifacts.content_collection_id,
    content_collection_audience_for_artifacts.is_collection_published,
    content_collection_audience_for_artifacts.content_id,
    content_collection_audience_for_artifacts.user_id,
    content_collection_audience_for_artifacts.is_user_completed,
    content_collection_audience_for_artifacts.last_accessed_on,
    content_collection_audience_for_artifacts.enrolled_on,
    content_collection_audience_for_artifacts.completed_on,
    content_collection_audience_for_artifacts.completion_percentage,
    content_collection_audience_for_artifacts.learning_item_type,
    content_collection_audience_for_artifacts.mandatory_item_id
   FROM content_collection_audience_for_artifacts;