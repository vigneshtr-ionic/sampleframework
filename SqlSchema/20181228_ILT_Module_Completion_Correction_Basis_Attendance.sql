
-- update Completion data for ILT audience based in Attendance
UPDATE Module_Audiences 
SET Is_Complete = 0, Completion_Percentage = 0, Completed_On = NULL
WHERE  module_Id IN (SELECT module_Id FROM Modules WHERE Module_Type = 4)
and Participation_LOg IS NOT NULL 
and Participation_LOg != '' AND LEN(Participation_Log) > 0
AND JSON_VALUE(Participation_LOg, '$.attendance') = 1
AND Is_Complete = 1

UPDATE Module_Audiences 
SET Is_Complete = 1, Completion_Percentage = 100, Completed_On = Updated_On
WHERE  module_Id IN (SELECT module_Id FROM Modules WHERE Module_Type = 4)
and Participation_LOg IS NOT NULL 
and Participation_LOg != '' AND LEN(Participation_Log) > 0
AND JSON_VALUE(Participation_LOg, '$.attendance') = 0 
AND Is_Complete = 0

GO