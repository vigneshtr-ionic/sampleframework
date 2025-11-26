SELECT Activity_Id 
FROM Module_Activities_Mapping 
WHERE Mapping_Meta_Data->>'groupId' = :groupId  
AND Activity_Id != :activityId AND Module_Id = :moduleId;