Delete 
Module_Activities_Mapping 
WHERE Activity_Id IN (SELECT value FROM string_split(@activityIdsString, ','))