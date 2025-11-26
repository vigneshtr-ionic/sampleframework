SELECT CASE
         WHEN (
               SELECT ma.Started_On
               FROM Module_Audiences ma
               JOIN Module_Activities_Mapping mam ON mam.Module_ID = ma.Module_ID
               WHERE ma.User_Id = @userId AND mam.Activity_ID = @activityId
             ) IS NOT NULL
         THEN CAST(1 AS BIT)
         ELSE CAST(0 AS BIT)
       END