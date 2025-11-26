-- Add new placeholder for DIS-4447
-- START

Update Constants_Email_Types set Email_Placeholders = 'skillName,learnerName,liveModuleName,courseTypeName,moduleTerminology', Email_Header_Text = 'Dear {{learnerName}},<br/><br/>The {{moduleTerminology}} "{{liveModuleName}}" has just begun under your {{courseTypeName}}:' Where Email_Type_Id = 4
GO
-- Add new placeholder for DIS-4447
-- END