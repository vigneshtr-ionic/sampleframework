SELECT Activity_ID 
FROM Module_Activities_Mapping 
WHERE Mapping_Meta_Data->>'groupId' = @groupId;