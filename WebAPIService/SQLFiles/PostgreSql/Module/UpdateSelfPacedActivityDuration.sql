WITH tblVariables AS (
   SELECT 1 AS selfpaced 
)
UPDATE Modules
SET 
    Module_Est_Time = COALESCE((
        SELECT SUM(estimatedDuration) / 60.0 FROM (
            SELECT MAX(a.estimated_Duration) AS estimatedDuration 
            FROM Module_Activities_Mapping mam
            JOIN Activities a ON mam.Activity_ID = a.Activity_ID
            WHERE mam.Module_ID = @moduleId 
            AND (Mapping_meta_data IS NOT NULL AND Mapping_meta_data::jsonb ? 'groupId')
            GROUP BY (Mapping_meta_data::jsonb ->> '$.groupId')
        ) a
    ), 0),
    Updated_On = CURRENT_TIMESTAMP
WHERE Module_ID = @moduleId AND Module_Type = (SELECT selfpaced FROM tblVariables);