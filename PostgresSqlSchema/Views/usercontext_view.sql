CREATE VIEW usercontext_view AS  SELECT constants_user_contexts.user_context_id,
    constants_user_contexts.user_context_name,
        CASE
            WHEN (a.itemidentifier IS NULL) THEN (constants_user_contexts.user_context_name)::text
            WHEN ((constants_user_contexts.user_context_name)::text ~~ ('%_1}'::text COLLATE "C")) THEN a.singularform
            ELSE a.pluralform
        END AS user_context_terminology_name
   FROM (constants_user_contexts
     LEFT JOIN ( SELECT (en_terminology_1.data ->> 'itemIdentifier'::text) AS itemidentifier,
            (en_terminology_1.data ->> 'singularForm'::text) AS singularform,
            (en_terminology_1.data ->> 'pluralForm'::text) AS pluralform
           FROM ( SELECT jsonb_array_elements((organization_information.terminology_information -> 'en'::text)) AS data
                   FROM organization_information) en_terminology_1) a ON ((replace(replace(replace(((constants_user_contexts.user_context_name)::text COLLATE "C"), '{'::text, ''::text), '_1}'::text, ''::text), '_*}'::text, ''::text) = a.itemidentifier)));