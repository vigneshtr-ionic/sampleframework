SELECT
    a.Is_Mandatory
FROM
    activities a
    JOIN module_activities_mapping mam ON mam.activity_Id = a.activity_Id
WHERE
    mam.module_Id = @moduleId
    AND isJSON(Mapping_Meta_Data) = 1
    AND a.is_valid = 1
    AND JSON_VALUE(Mapping_Meta_Data, '$.groupId') <> @groupId