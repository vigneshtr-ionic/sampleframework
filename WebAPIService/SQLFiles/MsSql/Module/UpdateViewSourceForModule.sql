UPDATE
    Module_Audiences
SET
    Audience_Metadata = IIF(
        Audience_Metadata IS NULL
        OR Audience_Metadata = '',
        JSON_QUERY(
            '{"viewSource":"' + @viewSource + '","category":"' + @category + '"}'
        ),
        JSON_MODIFY(
            JSON_MODIFY(Audience_Metadata, '$.viewSource', @viewSource),
            '$.category',
            @category
        )
    )
WHERE
    module_id = @moduleId
    AND user_id = @userId;