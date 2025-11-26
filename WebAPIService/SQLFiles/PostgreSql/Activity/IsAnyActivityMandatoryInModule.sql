SELECT
    a.Is_Mandatory
FROM
    activities a
    JOIN module_activities_mapping mam ON mam.activity_Id = a.activity_Id
WHERE
    mam.module_Id = @moduleId
    AND Mapping_Meta_Data IS JSON
    AND a.is_valid = true
    AND Mapping_Meta_Data->> 'groupId' <> @groupId