SELECT Activity_Id 
FROM Module_Activities_Mapping 
WHERE JSON_VALUE(Mapping_Meta_Data,'$.groupId') = @groupId
AND Activity_Id != @activityId AND Module_Id = @moduleId;