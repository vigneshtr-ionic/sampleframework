DELETE FROM Module_Activities_Mapping
WHERE
    Activity_ID IN (SELECT value FROM string_split(@activityIdString, ','))
    AND Module_Id = @moduleId