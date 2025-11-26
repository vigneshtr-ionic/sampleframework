SELECT CASE
         WHEN (
               SELECT ma.Started_On
               FROM Module_Audiences ma
               JOIN Module_Activities_Mapping mam ON mam.Module_ID = ma.Module_ID
               WHERE ma.User_Id = @userId AND mam.Activity_ID = @activityId
               LIMIT 1
             ) IS NOT NULL
         THEN TRUE
         ELSE FALSE
       END;