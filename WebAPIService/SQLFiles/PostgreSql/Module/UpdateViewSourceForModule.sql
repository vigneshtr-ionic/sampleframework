UPDATE
    Module_Audiences
SET
    Audience_Metadata = CASE
        WHEN Audience_Metadata IS NULL OR Audience_Metadata = ''
        THEN jsonb_build_object('viewSource', @viewSource, 'category', @category)
        ELSE jsonb_set(
                 jsonb_set(
                     Audience_Metadata::jsonb,
                     '{viewSource}',
                     to_jsonb(@viewSource)
                 ),
                 '{category}',
                 to_jsonb(@category)
             )
    END
WHERE
    module_id = @moduleId
    AND user_id = @userId;
