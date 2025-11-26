-- Updating Email template columns for DIS-3692
-- Start
IF NOT EXISTS(Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>Username%' AND Email_Type_Id = 6)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Dear {{firstName}} {{lastName}},<br /><br />You had given instructions to resend your credentials via email. Here they are:<br /><br /><b>Username - {{userName}}</b><br /><b>Password - {{password}}</b><br /><br />You may want to change your password after signing in by clicking on your profile picture on the top bar.' where Email_Type_Id = 6
END
GO

Update Constants_Email_Types set Email_Header_Text = 'Hi {{trainerFirstName}} {{trainerLastName}}<br /><br />{{learnerFirstName}} {{learnerLastName}} has self-enrolled for classroom module: {{classroomModuleName}} (under {{skillName}}).' Where Email_Type_Id = 15

IF NOT EXISTS(Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>Username%' AND Email_Type_Id = 18)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Dear {{firstName}} {{lastName}},<br /><br />You had given instructions to resend your credentials via email. Below is your username for login:<br /><br /><b>Username - {{userName}}</b><br /><br />' where Email_Type_Id = 18
END
GO


IF NOT EXISTS(Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}"%' AND Email_Type_Id = 36)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You had nominated yourself for the {{moduleTypeName}}: <b>"{{classroomModuleName}}"</b>. <br/>There are a few confirmed spots available for this classroom module.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SelfPacedModuleAssignmentNotification.html',Email_Footer_Text = ' Hurry!! Confirmations are on first-come-first-serve basis! <br /><br />Happy learning and collaboration with Learntron!<br /><br />The Learntron Team' where Email_Type_Id = 36
END
GO	

IF NOT EXISTS(Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}"%' AND Email_Type_Id = 35)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You have nominated yourself for the {{moduleTypeName}}: <b>"{{classroomModuleName}}"</b> under <b>"{{skillName}}"</b>. Once you nominate yourself, you will receive emails about the different batches created.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SelfPacedModuleAssignmentNotification.html',Email_Footer_Text = ' Please enroll yourself to the batch which is most convenient to you. <b>"The seats in batches will be available on a first come first serve basis."</b><br /><br />Happy learning and collaboration with Learntron!<br /><br />The Learntron Team' where Email_Type_Id = 35
END
GO
       

IF NOT EXISTS(Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{moduleName}}"%' AND Email_Type_Id = 47)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Dear {{learnerFirstName}} {{learnerLastName}}<br /><br />You have been unenrolled from <b>"{{moduleName}}"</b>. This course will no longer appear in your {{moduleTypeName}} list.<br /><br />If you have any questions, please reach out to your HR or learning & development team.' where Email_Type_Id = 47
END
GO	

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Subject like '%moduleTerminology%' AND Email_Type_Id = 20)
BEGIN
Update Constants_Email_Types set Email_Subject = 'You have been chosen to present a {{moduleTerminology}} :{{liveModuleName}}',Email_Placeholders = 'skillName,learnerName,courseTypeName,moduleTerminology,liveModuleName' where Email_Type_Id = 20
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Subject like '%moduleTerminology%' AND Email_Type_Id = 21)
BEGIN
Update Constants_Email_Types set Email_Subject = 'You have been chosen to moderate a {{moduleTerminology}} :{{liveModuleName}}',Email_Placeholders = 'skillName,learnerName,courseTypeName,moduleTerminology,liveModuleName' where Email_Type_Id = 21
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{moduleName}}%' AND Email_Type_Id = 48)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Dear {{learnerFirstName}} {{learnerLastName}}
	  <br /><br />This is a reminder to complete your {{moduleTypeName}} titled <b>"{{moduleName}}"</b> due on <b>"{{dueDate}}"</b>.<br/><br/>Please complete this {{moduleTypeName}} as fast as possible.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SelfPacedModuleAssignmentNotification.html' where Email_Type_Id = 48
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{moduleName}}%' AND Email_Type_Id = 46)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Dear {{learnerFirstName}} {{learnerLastName}}<br /><br />The progress on your {{moduleTypeName}} titled <b>"{{moduleName}}</b> has been reset. Your progress has been lost and you will need to reattempt the {{moduleTypeName}}.<br /><br />If you have any questions, please reach out to your HR or learning & development team.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SelfPacedModuleAssignmentNotification.html' where Email_Type_Id = 46
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{moduleName}}%' AND Email_Type_Id = 45)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Dear {{learnerFirstName}} {{learnerLastName}}<br /><br />The due date for the {{moduleTypeName}} titled <b>"{{moduleName}}"</b> has been reset to <b>"{{dueDate}}"</b>.<br /><br />We still recommend you complete this module in time. ',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SelfPacedModuleAssignmentNotification.html' where Email_Type_Id = 45
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 16)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You have been added as a {{status}} participant for the classroom module: <b>"{{classroomModuleName}}"</b> under <b>"{{skillName}}"</b>.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html',Email_Placeholders = 'classroomModuleName,learnerFirstName,learnerLastName,skillName,startDateAndTime,endDateAndTime,venue,status,clientTimeZone' where Email_Type_Id = 16
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 17)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Please note that your enrolment status for the classroom module: <b>"{{classroomModuleName}}"</b> under <b>"{{skillName}}"</b> has been changed from <b>{{fromStatus}}</b> to <b>{{toStatus}}</b>.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html',Email_Placeholders = 'classroomModuleName,learnerFirstName,learnerLastName,skillName,description,startDateAndTime,endDateAndTime,venue,fromStatus,toStatus,clientTimeZone' where Email_Type_Id = 17
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 22)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your participation has been confirmed in the classroom module: <b>"{{classroomModuleName}}"</b>.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html',Email_Placeholders = 'learnerFirstName,learnerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue,clientTimeZone' where Email_Type_Id = 22
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 23)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your participation has been waitlisted in the classroom module: <b>"{{classroomModuleName}}"</b>.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html',Email_Placeholders = 'learnerFirstName,learnerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue,clientTimeZone' where Email_Type_Id = 23
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND (Email_Type_Id = 24 OR Email_Type_Id = 25))
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You had enrolled as a waitlisted participant in the classroom module: <b>"{{classroomModuleName}}"</b>.<br/><br/> There are a few confirmed spots available for this classroom module.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html',Email_Footer_Text = ' Hurry!! Confirmations are on first-come-first-serve basis! <br /><br />Happy learning and collaboration with Learntron!<br /><br />The Learntron Team' where Email_Type_Id IN (24,25)
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 26)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: <b>"{{classroomModuleName}}"</b>. where you were enrolled as confirmed/waitlisted participant has been removed.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html',Email_Footer_Text = ' We apologise for the inconvenience. <br /><br />Happy learning and collaboration with Learntron!<br /><br />The Learntron Team' where Email_Type_Id = 26
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 27)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: <b>"{{classroomModuleName}}"</b>. in which you were enrolled as a confirmed/waitlisted participant has been updated.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html',Email_Footer_Text = ' We apologise for the inconvenience. <br /><br />Happy learning and collaboration with Learntron!<br /><br />The Learntron Team' where Email_Type_Id = 27
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 28)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />Your have been added as trainer in the classroom module: <b>"{{classroomModuleName}}"</b>.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html',
Email_Placeholders = 'trainerFirstName,trainerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue,learnerFirstName,learnerLastName' where Email_Type_Id = 28
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 29)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: <b>"{{classroomModuleName}}"</b> in which you were a trainer has been updated.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html', Email_Footer_Text = ' We apologise for the inconvenience. <br /><br />Happy learning and collaboration with Learntron!<br /><br />The Learntron Team',Email_Placeholders = 'trainerFirstName,trainerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue,learnerFirstName,learnerLastName' where Email_Type_Id = 29
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 30)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />The batch in classroom module: <b>"{{classroomModuleName}}"</b> where you were a trainer has been removed.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html', Email_Footer_Text = ' We apologise for the inconvenience. <br /><br />Happy learning and collaboration with Learntron!<br /><br />The Learntron Team',Email_Placeholders = 'trainerFirstName,trainerLastName,classroomModuleName,description,startDateAndTime,endDateAndTime,venue,learnerFirstName,learnerLastName' where Email_Type_Id = 30
END
GO

Update Constants_Email_Types set Email_Header_Text = 'Dear {{learnerFirstName}} {{learnerLastName}}<br/><br/>A new {{moduleTypeName}} titled <b>"{{classroomModuleName}}"</b> has been published under - <b>"{{skillName}}"</b>.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html' where Email_Type_Id = 31

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 34)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Dear {{learnerFirstName}} {{learnerLastName}}<br/><br/>You have been asked to nominate yourself to the {{moduleTypeName}} - <b>"{{classroomModuleName}}".</b>',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html', Email_Footer_Text = 'Once you nominate yourself, you will receive emails about the different batches created. Please enroll yourself to the batch which is most convenient to you. <b>"The seats in batches will be available on a first come first serve basis."</b> <br /><br />Happy learning and collaboration with Learntron!<br /><br />The Learntron Team' where Email_Type_Id = 34
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 43)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You have been removed from the classroom module : <b>"{{classroomModuleName}}"</b> under <b>"{{skillName}}"</b>.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html' where Email_Type_Id = 43
END
GO

IF NOT EXISTS (Select top 1 * from Constants_Email_Types where Email_Header_Text like '%<b>"{{classroomModuleName}}%' AND Email_Type_Id = 44)
BEGIN
Update Constants_Email_Types set Email_Header_Text = 'Hi {{learnerFirstName}} {{learnerLastName}}<br /><br />You have been removed from the classroom module : <b>"{{classroomModuleName}}"</b> under <b>"{{skillName}}"</b>.',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html' where Email_Type_Id = 44
END
GO



-- Updating Email template columns for DIS-3692
-- END


/****** Object:  StoredProcedure [dbo].[GetUserDetails]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetUserDetails]
GO
/****** Object:  StoredProcedure [dbo].[GetUserDetails]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT
AS
BEGIN




--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds


CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)


insert into #tblUserContext
select	
User_Id,
STUFF((SELECT ', ' + ISNULL(User_Context_Terminology_Name,'') + ' View'
from OPENJSON(User_Contexts,'$') 
inner join UserContext_View on value = User_Context_Id

FOR XML PATH('')), 1, 1, '')
FROM Users
where ISJSON(User_Contexts) = 1 



DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)



SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	insert into #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)
	IF NOT EXISTS (SELECT User_Id FROM #tblAllowedUserIds where User_Id = @adminUserId) 
	BEGIN
		INSERT INTO #tblAllowedUserIds (User_Id) values (@adminUserId)
	END

END


SET @Query = N'
select 
(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Name],
Users.User_Name as [User Id],
Email as [User Email],
Mobile_Number as [Mobile Number],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
Created_On as [Created On],
User_Context_Names as [Allowed Views],
' + @ColumnName + '
from Users
inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and 
(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
)
order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'

EXEC(@Query)


END

GO



