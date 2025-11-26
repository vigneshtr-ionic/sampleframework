INSERT INTO Module_Activities_Mapping_Deleted (Module_ID, Activity_ID, Activity_Order, Updated_On, Mapping_Type, Mapping_Meta_Data)
SELECT 
    Module_ID,
    Activity_ID,
    Activity_Order,
    Updated_On,
    Mapping_Type,
    Mapping_Meta_Data
FROM Module_Activities_Mapping 
WHERE Activity_Id = ANY(string_to_array(:activityIdsString, ',')::int[])