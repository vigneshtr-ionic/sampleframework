DELETE FROM Module_Activities_Mapping 
WHERE Activity_Id = ANY(string_to_array(:activityIdsString, ',')::int[])