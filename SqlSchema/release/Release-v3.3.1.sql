

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetBatchDetailListForLearner]
(
    @userId INT = 0,
	@moduleId INT,
	@fetchCount INT = 10,
	@offset INT = 0,
	@filter INT  = 1, -- 1 - ALL 2 - Enrolled Modules
	@sortOrder NVARCHAR(10) = 'asc',
	@batchIds nvarchar(max),
	@sortColumn nvarchar(max) = 'batchStartDate'
)
AS

BEGIN
--declare @userId INT = 274249
--declare	@moduleId INT = 24481
--declare	@fetchCount INT = 10
--declare	@offset INT = 0
--declare	@filter INT  = 1 -- 1 - ALL 2 - Enrolled Modules
--declare	@sortOrder NVARCHAR(10) = 'asc'
--declare	@batchIds nvarchar(max) = null
--declare	@sortColumn nvarchar(max) = 'batchName'

--DROP TABLE IF EXISTS #userBatches
--DROP TABLE IF EXISTS #batchesList
--DROP TABLE IF EXISTS #tblfilterBatches

DECLARE @Query NVARCHAR(MAX);
DECLARE @totalCountQuery NVARCHAR(MAX);
DECLARE @audiencesQuery NVARCHAR(MAX);

SET @audiencesQuery = '';


CREATE TABLE #userBatches
(
	batchId INT
)

CREATE TABLE #batchesList
(
	batchId INT,
	batchName NVARCHAR(MAX),
	batchStartDate DATETIME,
	batchEndDate DATETIME,
	batchMetaData NVARCHAR(MAX),
	batchStatus INT,
	batchAuthorId INT,
	moduleId INT,
	batchSessionsJson NVARCHAR(MAX),
	batchAttachmentsJson NVARCHAR(MAX)
)
Declare @isBatchFilter bit = 0
IF @batchIds is not null
BEGIN
	CREATE TABLE #tblfilterBatches
	(
		batchId INT
	)
	INSERT INTO #tblfilterBatches
	Select value From string_split(@batchIds,',')

	IF EXISTS(Select batchId From #tblfilterBatches)
		SET @isBatchFilter = Cast(1 as bit)
END

IF(@filter = 2)
BEGIN
	INSERT INTO #userBatches
		SELECT batchId from Module_Audiences
		cross apply 
		(
			select Audience_Batch_Id as batchId

			UNION ALL

			SELECT batchId from openjson(Audience_metadata,'$.additionalBatches')
			with (
				batchId INT '$.batchId'
			)
		) mbt
		WHERE Module_ID = @moduleId AND User_Id = @userId
END

	
	SET @totalCountQuery = 'SELECT count(1)
	from Module_Batches mb
	'+ IIF((@filter = 2), ' JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ','') +'
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
	WHERE mb.Batch_Status <> 1 AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100))

	EXEC(@totalCountQuery);

	SET @Query = 'SELECT 
	mb.Batch_Id as batchId,
	mb.Batch_Name as batchName,
	mb.Batch_Start_Date as batchStartDate,
	mb.Batch_End_Date as batchEndDate,
	mb.Batch_MetaData as batchMetaData,
	mb.Batch_Status as batchStatus,
	u.User_Id as batchAuthorId,
	mb.Module_Id as moduleId,
	(
		SELECT Batch_Id as batchId, Module_Id as moduleId,Module_SessionRecord_Id as moduleSessionRecordId,Session_Start_Date as sessionStartDate, Session_End_Date as sessionEndDate,Session_Name as sessionName,Session_metadata as Session_metadata from Batch_Sessions WHERE Batch_Id = mb.Batch_Id FOR JSON path
	) as batchSessionsJson,
	(
		SELECT fa.Orginal_File_Url as fileUrl, fa.Attachment_Id as attachmentId
			FROM File_Attachments as fa
			WHERE ( fa.Attachment_Context_Id = mb.Module_Id AND fa.Attachment_Context_Type = 8 )
				OR ( fa.Attachment_Context_Id = mb.Batch_Id AND fa.Attachment_Context_Type = 7 )
			FOR JSON PATH
	) as batchAttachmentsJson
	from Module_Batches mb
	JOIN Users u on mb.Created_By = u.User_Id
	'+ IIF((@filter = 2), ' JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ','') +'
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
	WHERE mb.Batch_Status <> 1 AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100)) +
	' ORDER BY '+	
	  CASE
        WHEN  @sortColumn = 'batchName' THEN 'mb.Batch_Name' 
		WHEN  @sortColumn = 'batchStartDate' THEN 'mb.Batch_Start_Date'
        WHEN @sortColumn = 'batchEndDate' THEN 'mb.Batch_End_Date'
        ELSE 'mb.Batch_Id' 
		END+' 
	   '+ @sortOrder +
	' OFFSET '+CAST(@offset as NVARCHAR(100)) +' ROWS FETCH NEXT '+CAST(@fetchCount as NVARCHAR(100)) +' ROWS ONLY'

	INSERT INTO #batchesList
			EXEC(@Query);

	SET @audiencesQuery= 'select distinct ma.User_id as participantId,
	Audience_Metadata as metaInfo,
	Email as emailId,
	Display_Name as participantName,
	ma.Module_ID as moduleId,
	ma.Participation_Log as participationLog,
	u.User_Name as userName,
	ma.Published_On as enrolledDate,
	u.First_Name as FirstName,
	u.Last_Name as LastName,
	ma.User_Id as userId
	from Module_Audiences ma
	cross apply
	(
		select ma.Audience_Batch_Id as batchId
		union all
		select batchId from openjson(ma.Audience_Metadata,''$.additionalBatches'')
		with
		(
			batchId INT ''$.batchId''
		)
	) bat
	JOIN Users u on ma.User_Id = u.User_Id
	JOIN #batchesList on bat.batchId = #batchesList.batchId
	WHERE ma.Module_ID ='+ CAST(@moduleId as NVARCHAR(100))

select batchId,
	batchName,
	batchStartDate,
	batchEndDate,
	batchMetaData,
	batchStatus,
	Users.Display_Name as batchAuthorName,
	moduleId,
	batchSessionsJson,
	batchAttachmentsJson from #batchesList INNER JOIN Users ON #batchesList.batchAuthorId = Users.User_Id
EXEC(@audiencesQuery);

END
GO
---- End of Script 1


CREATE OR ALTER  PROCEDURE [dbo].[GetActivitityDetailsForModule]
	@moduleId INT,
	@adminUserId INT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblActivityProgress
--DROP TABLE IF EXISTS #tblActivityAnalytics
--DROP TABLE IF EXISTS #tblActivityGroups
--DROP TABLE IF exists #tblActivityUsers
--DROP TABLE IF exists #tblActivityUserCount
--DROP TABLE IF EXISTS #tblBaseActivities

DECLARE @allowedUserIdsForAdminAccessCount INT 
DECLARE @Query NVARCHAR(MAX)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

CREATE TABLE #tblActivityUsers
(
	Activity_Id int not null,
	User_Id int not null
)

CREATE TABLE #tblActivityUserCount
(
	Activity_Id int,
	UserCount int
)

CREATE TABLE #tblActivityProgress
(
	Group_Id VARCHAR(50),
	User_Id INT,
	IsCompleted INT,
	IsInProgress INT,
	IsNotStarted INT
)

CREATE TABLE #tblActivityGroups
(
	Activity_Id INT,
	Group_Id VARCHAR(50)
)

CREATE TABLE #tblBaseActivities
(
	Activity_Id INT,
	Group_Id VARCHAR(50)
)


CREATE TABLE #tblActivityAnalytics
(
	Group_Id VARCHAR(50),
	CompletionCount INT,
	InProgressCount INT
)

SET @allowedUserIdsForAdminAccessCount = (SELECT Count(User_Id) FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	insert into #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)

END

SET @Query = '
insert into #tblActivityUsers
select Activity_Id,Module_Audiences.User_Id from
Module_Audiences 
' + IIF(@allowedUserIdsForAdminAccessCount > 0,'inner join #tblAllowedUserIds on Module_Audiences.User_Id = #tblAllowedUserIds.User_Id','') + '
inner join Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
where Module_Audiences.Module_Id = @moduleId
'

EXECUTE sp_executesql @Query, N'@moduleId INT', @moduleId

insert into #tblActivityUserCount
select
Activity_Id,
COUNT(User_Id)
from #tblActivityUsers
group by Activity_Id

insert into #tblActivityGroups
select
Activity_Id,
JSON_VALUE(Mapping_Meta_Data,'$.groupId')
from
Module_Activities_Mapping
where Module_Id = @moduleId
and Mapping_Meta_Data is not null and Mapping_Meta_Data <> '' and ISJSON(Mapping_Meta_Data) > 0

insert into #tblBaseActivities
select
MIN(Activity_Id),
Group_Id
from #tblActivityGroups
group by Group_Id

insert into #tblActivityProgress
select
distinct
(select top 1 Group_Id from #tblActivityGroups where activity_Id = #tblActivityUsers.Activity_Id) as Group_Id,
#tblActivityUsers.User_Id,
1 as IsCompleted,
null as IsInProgress,
null as IsNotStarted
from
#tblActivityUsers 
inner join Learner_Activity_Completion on #tblActivityUsers.Activity_ID = Learner_Activity_Completion.Activity_Id and #tblActivityUsers.User_Id = Learner_Activity_Completion.User_Id

insert into #tblActivityProgress
select
distinct
#tblActivityGroups.Group_Id,
#tblActivityUsers.User_Id,
null as IsCompleted,
1 as IsInProgress,
null as IsNotStarted
from
#tblActivityUsers 
inner join #tblActivityGroups on #tblActivityUsers.Activity_Id = #tblActivityGroups.Activity_Id
inner join Learner_Activity_Analytics on #tblActivityUsers.Activity_ID = Learner_Activity_Analytics.Activity_Id and #tblActivityUsers.User_Id = Learner_Activity_Analytics.User_Id
left join #tblActivityProgress on #tblActivityGroups.Group_Id = #tblActivityProgress.Group_Id and #tblActivityUsers.User_Id = #tblActivityProgress.User_Id
where #tblActivityProgress.User_Id is null

insert into #tblActivityAnalytics
select 
Group_Id,
SUM(IsCompleted) as CompletionCount,
SUM(IsInProgress) as InProgressCount
from #tblActivityProgress
group by Group_Id

select
Activities.Activity_Id as ActivityId,
Activity_Name as ActivityName,
Activity_Type_Id as ActivityTypeId,
(
	select #tblBaseActivities.Group_Id as groupId
	FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
) as mappingMetadata,
Activity_Volume as volume,
#tblActivityUserCount.UserCount,
ISNULL(CompletionCount,0) as CompletionCount,
ISNULL(InProgressCount,0) as InProgressCount,
ISNULL(#tblActivityUserCount.UserCount,0) - (ISNULL(CompletionCount,0) +ISNULL(InProgressCount,0))  as NotStartedCount
from
#tblBaseActivities
inner join Activities on #tblBaseActivities.Activity_ID = Activities.Activity_ID
inner join #tblActivityUserCount on #tblBaseActivities.Activity_ID = #tblActivityUserCount.Activity_ID
left join #tblActivityAnalytics on #tblBaseActivities.Group_Id = #tblActivityAnalytics.Group_Id



END

GO
---- End of Script 2


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleDependencies]    
 @moduleId INT
AS  
	BEGIN      
      
	BEGIN TRY      
	 BEGIN TRANSACTION      

		DECLARE @moduleType INT

		--ModuleType
		DECLARE @moduleType_LIVE INT = 2
		DECLARE @moduleType_CLASSROOM INT = 4
	
		DECLARE @moduleBatchIds NVARCHAR(MAX) = ''

		DECLARE @str_moduleId NVARCHAR(20) 
		SET @str_moduleId = CAST(@moduleId AS NVARCHAR(20))

		DECLARE @whereConditionForModule_Id NVARCHAR(MAX)      
		SET @whereConditionForModule_Id = 'WHERE Module_Id = ' + @str_moduleId

		DECLARE @whereConditionForPrerequisitesModule_Id NVARCHAR(MAX)      
		SET @whereConditionForPrerequisitesModule_Id = 'WHERE Module_Id = ' + @str_moduleId  + ' OR Module_Prerequisites.Prerequesite_Module_Id = '+ @str_moduleId

		DECLARE @whereConditionForRemedialCoursesModule_Id NVARCHAR(MAX)      
		SET @whereConditionForRemedialCoursesModule_Id = 'WHERE Module_Id = ' + @str_moduleId  + ' OR Module_Remedial_Courses.Remedial_Module_Id = '+ @str_moduleId  

		DECLARE @whereConditionForLiveModule_Id NVARCHAR(MAX)      
		SET @whereConditionForLiveModule_Id = 'WHERE Live_Module_Id = ' + @str_moduleId  
				
		-- Remove module associations
		EXEC InsertToDeletedTable 'Module_Prerequisites',@whereConditionForPrerequisitesModule_Id;      
		DELETE FROM Module_Prerequisites WHERE Module_Id = @moduleId OR Module_Prerequisites.Prerequesite_Module_Id = @moduleId
	
		EXEC InsertToDeletedTable 'Module_Remedial_Courses',@whereConditionForRemedialCoursesModule_Id;      
		DELETE FROM Module_Remedial_Courses WHERE Module_Id = @moduleId OR Module_Remedial_Courses.Remedial_Module_Id = @moduleId
	
		EXEC InsertToDeletedTable 'Module_Attribute_Values',@whereConditionForModule_Id;      
		DELETE FROM Module_Attribute_Values WHERE Module_Id = @moduleId

		SELECT @moduleType = ISNULL(Module_Type, 0) FROM Modules WHERE Module_ID  = @moduleId

		IF(@moduleType_CLASSROOM = @moduleType)
		BEGIN
				DECLARE @File_Attachment_Ids NVARCHAR(MAX) = ''
				SET @File_Attachment_Ids =
				(
					SELECT DISTINCT STRING_AGG(fileAttachments.Attachment_Id ,',') FROM File_Attachments fileAttachments
					WHERE fileAttachments.Attachment_Context_Id =  @moduleId AND fileAttachments.Attachment_Context_Type = 8 
				)		

				DECLARE @whereConditionForFileAttachments NVARCHAR(MAX)      
				SET @whereConditionForFileAttachments = 'WHERE Attachment_Id in  (' + @File_Attachment_Ids +')'

				EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForFileAttachments;      
				DELETE fileAttachmentPages FROM File_Attachment_Pages fileAttachmentPages WHERE fileAttachmentPages.Attachment_Id	IN (Select Value from STRING_SPLIT(@File_Attachment_Ids,','))
			
				EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForFileAttachments;      
				DELETE fileAttachments FROM File_Attachments fileAttachments WHERE fileAttachments.Attachment_Id IN (Select Value from STRING_SPLIT(@File_Attachment_Ids,','))
			
				SET @moduleBatchIds =
					(
						SELECT DISTINCT STRING_AGG(Batch_ID,',') FROM Module_Batches WHERE Module_Id = @moduleId
					)
				
				IF(@moduleBatchIds IS NOT NULL AND @moduleBatchIds <> '')
					EXEC DeleteModuleBatches @moduleBatchIds
		END

		IF(@moduleType_LIVE = @moduleType)
		BEGIN
			EXEC InsertToDeletedTable 'Live_Module_Configuration',@whereConditionForLiveModule_Id;      
			DELETE FROM Live_Module_Configuration WHERE Live_Module_Id = @moduleId
		END	

		EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForModule_Id;      
		DELETE FROM Learner_Module_Summary WHERE Module_Id = @moduleId
	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH            
END

GO

  
---- End of Script 3


/****** Object:  StoredProcedure [dbo].[GetUsersUnderRoleInSkill]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE IF EXISTS [dbo].[GetUsersUnderRoleInSkill]
GO
/****** Object:  StoredProcedure [dbo].[GetUsersUnderRoleInSkill]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


--Included userStatus whicle fetching data
CREATE OR ALTER   PROCEDURE [dbo].[GetUsersUnderRoleInSkill]
(
	@skillId int,
	@details bit,
	@adminUserId int, 
	@roleName NVARCHAR(MAX) = null,

	--pagination Parameters
	@limit INT = 50,
	@offset INT = 0,

		--User Filter Parameters
	@firstname NVARCHAR(200) = null,
	@lastname NVARCHAR(200) = null,
	@userId NVARCHAR(200) = null,
	@email NVARCHAR(200) = null,
	@searchString NVARCHAR(MAX) = null,
	@udfFilters NVARCHAR(MAX) = null,
	@userStatus int = -1,
	@totalCount INT = 0 OUTPUT,
	@searchCount INT = 0 OUTPUT,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
)
AS
BEGIN

--drop table if exists #tblUserIds
--drop table if exists #tblFilteredUserIds
--drop table if exists #tmpFilteredUsers

DECLARE @Query AS NVARCHAR(MAX);
DECLARE @whereQuery AS NVARCHAR(MAX);
DECLARE @udfFilterQuery AS NVARCHAR(MAX);
DECLARE @TableCreateColumns AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @FilterApplied BIT
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblUserIds
(
	UserId INT
)



	INSERT INTO #tblUserIds
	SELECT Distinct(User_Id) FROM Skill_Users_Mapping WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)) and  Skill_ID = @skillId

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		SELECT DISTINCT(User_Id) 
		FROM Skill_Users_Mapping
		WHERE Skill_ID = @skillId
	END
	ELSE
	BEGIN
		IF NOT EXISTS (SELECT UserId FROM #tblUserIds where UserId = @adminUserId) 
		BEGIN
			INSERT INTO #tblUserIds (UserId) values (@adminUserId)
		END
	END
	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)

	DECLARE @userStatusInfo  INT
	SET @userStatusInfo = IIF(@userStatus <> -1, @userStatus, null)

	if (@udfFilters is not null and ISJSON(@udfFilters) = 1)
	OR @searchString IS NOT NULL OR @userId IS NOT NULL OR @email IS NOT NULL
	OR @searchStringForEncryption IS NOT NULL OR @userNameForEncryption IS NOT NULL OR @emailForEncryption IS NOT NULL	
	OR @userStatusInfo IS NOT NULL
	BEGIN
		SET @FilterApplied = 1
		DECLARE @udfFilterJson NVARCHAR(MAX)
		SET @udfFilterJson = 
		(
			select fieldId,fieldValue from OPENJSON(@udfFilters)
			with
			(
				fieldId int '$.fieldId',
				fieldValue nvarchar(max) '$.listVal'
			)
			FOR JSON PATH
		)		
		IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			insert into #tblFilteredUserIds
			exec FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,@userId,null,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,@userStatusInfo ,null,1,@searchStringForEncryption,null,null,null
		END
		ELSE
		BEGIN
			insert into #tblFilteredUserIds
			exec FilterUserIds @udfFilterJson,null,null,null,@userId,null,@firstName,@lastName,@userId,@email,null,@userStatusInfo,null,1,@searchString,null,null,null
		END
	END

	SET @whereQuery = ' '
	SET @udfFilterQuery = ' '

	if @roleName != null or @roleName != ''
	BEGIN
	SET @whereQuery += ' and Skill_User_Role_Name = '''+ @roleName + ''''
	END 

	SET @Query = N'SET @totalCount = (select COUNT(DISTINCT User_Id) from Skill_Users_Mapping inner join  #tblUserIds tui on Skill_Users_Mapping.User_Id = tui.UserId where skill_id = '+cast(@skillId as varchar(20))+' '+@whereQuery+' )'

	EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;

			
Create Table #tmpFilteredUsers
(
UserId int,
Skill_User_Role_Name NVARCHAR(400),
searchScore int
)



SET @Query = 
N'
insert into #tmpFilteredUsers
select
Skill_Users_Mapping.User_Id as UserId,
ISNULL(STRING_AGG(Skill_User_Role_Name,'',''),''''),
0 as searchScore
from
Skill_Users_Mapping
inner join Users on Skill_Users_Mapping.User_Id = Users.User_Id
' + IIF(ISNULL(@FilterApplied,0) = 1, ' inner join #tblFilteredUserIds on #tblFilteredUserIds.User_Id = Users.User_Id ','') + '
where Skill_Id = '+cast(@skillId as varchar(20))+' '+@whereQuery
+ ' group by Skill_Users_Mapping.User_Id
 order by Skill_Users_Mapping.User_Id
 OFFSET '+cast(@offset as varchar(20))+' ROWS 
 FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'
	
	EXEC (@Query)

	SET @Query = 
	N'
	select
	@searchCount = COUNT(1)
	from
	(
	select
	Skill_Users_Mapping.User_Id
	from
	Skill_Users_Mapping
	inner join Users on Skill_Users_Mapping.User_Id = Users.User_Id
	' + IIF(ISNULL(@FilterApplied,0) = 1, ' inner join #tblFilteredUserIds on #tblFilteredUserIds.User_Id = Users.User_Id ','') + '
	where Skill_Id = '+cast(@skillId as varchar(20))+' '+@whereQuery
	+ ' group by Skill_Users_Mapping.User_Id
	)a'

	EXECUTE sp_executesql @Query,N'@searchCount INT OUT',@searchCount OUT

	SET @Query =
	N'
	select 
	UserId,
	Users.First_Name as FirstName,
	Users.Last_Name as LastName,
	Users.Profile_Pic as ProfilePic,
	Users.Email ,
	Users.User_Name as UserName,
	Users.Display_Name as userFullName,
	Users.User_Profile_Links as userProfileLinks,
	Users.User_Status as userStatus,
	searchScore,
	Skill_User_Role_Name as RoleName
	from 
	#tmpFilteredUsers
	INNER JOIN Users On Users.User_Id = #tmpFilteredUsers.UserId
	'

	if @details = 0
	SET @Query = N'select UserId as userId,Users.Display_Name as userFullName,Users.User_Profile_Links as ProfilePic,ISNULL(Skill_User_Role_Name,'''') as RoleName from #tmpFilteredUsers INNER JOIN Users On Users.User_Id = #tmpFilteredUsers.UserId'
	
	
	EXEC (@Query)
	
END

GO
---- End of Script 4


CREATE OR ALTER     PROCEDURE [dbo].[FilterUserIds]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@journeyId INT,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null,
	@additionalFilterQuery NVARCHAR(MAX) = null,
	@userIds NVARCHAR(MAX) = null,
	@journeyLaunchDateFilter NVARCHAR(Max) = null
AS
BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblJourneyLaunchDateFilter

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @UdfFilterQuery AS NVARCHAR(MAX)
DECLARE @isLaunchedDateFilterAvailable AS INT
SET @isLaunchedDateFilterAvailable = 0


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

CREATE TABLE #tblJourneyLaunchDateFilter
(
	learnerLaunchedDate DATE,
)

IF @journeyLaunchDateFilter is not null and ISJSON(@journeyLaunchDateFilter) > 0
BEGIN
	INSERT INTO #tblJourneyLaunchDateFilter
		select value as learnerLaunchedDate from OPENJSON(@journeyLaunchDateFilter) 
	SET @isLaunchedDateFilterAvailable = (select count(1) from #tblJourneyLaunchDateFilter)
END

SET @Query = ''
DECLARE @managerUserStatus INT
IF @managerId is not null and @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) 
		+ ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' + cast(@managerTypeId as varchar(10))  + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END



IF @udfFilterJson is NOT NULL
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SELECT @UdfFilterQuery= ISNULL(@UdfFilterQuery + ' UNION ALL ','') 
			+ filterQuery
	FROM (
		select 
		'select 
		distinct User_Id 
		from UDF_Summary 
		where '
		+
		case when fieldValue is null
		then
			'Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
		else
			'Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')' 
		end
		as filterQuery from OPENJSON(@udfFilterJson)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(300)  '$.fieldValue'
		)as udfFilter
		inner join Organisation_Meta_Data_Definitions on udfFilter.fieldId = Organisation_Meta_Data_Definitions.Field_ID
	) AS filters

	IF ISNULL(@UdfFilterQuery,'') <> ''
	BEGIN
		DECLARE @udfFilterCount INT = (select count(1) from OPENJSON(@udfFilterJson))
		SET @UdfFilterQuery = 'select User_Id from
								(
								' + @UdfFilterQuery + '
								)a group by User_Id having count(1) = ' + cast(@udfFilterCount as varchar(5)) 
		SET @Query = @Query + @UdfFilterQuery
	END
END

IF @userId is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'select ' + cast(@userId as varchar(10)) + ' as User_Id'
END

IF @adminUserId is not null AND (@userId IS NULL OR @adminUserId <> @userId) AND (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0 
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@adminUserId as varchar(10)) + ')'
END

IF @firstName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where First_Name like ''%' + @firstName + '%'''
END

IF @lastName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Last_Name like ''%' + @lastName + '%'''
END

IF @userName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Name like ''%' + @userName + '%'''
END

IF (@userIds <> '' AND @userIds IS NOT NULL)
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT value as User_Id from string_split('''+@userIds+''','','')'
END

IF @searchText is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where ( first_name like ''%' + @searchText + '%'' 
			or last_name like ''%' + @searchText + '%'' 
			or user_name like ''%' + @searchText + '%'' 
			or email like ''%' + @searchText + '%'' ) '
END

IF @email is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Email like ''%' + @email + '%'''
END

IF @userContexts is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + 
	N'SELECT User_Id from Users where ISJSON(User_Contexts) = 1 
	and  
	exists
	(
		select
		1
		from
		OPENJSON(User_Contexts,''$'') as userContext INNER JOIN OPENJSON(''' + @userContexts + ''',''$'') as filterUserContext  on userContext.value = filterUserContext.value
	)
	'
END


IF @userStatus is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Status = ' + cast(@userStatus as varchar(1))
END

IF @additionalFilterQuery is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + @additionalFilterQuery
END


IF @Query <> ''
BEGIN
	SET @Query = REPLACE(@Query, '{insertQuery}', 'insert into #tblFilteredUserIds ');
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	select User_Id from Users
END

IF @journeyId IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id = @journeyId
	left join #tblJourneyLaunchDateFilter on  #tblJourneyLaunchDateFilter.learnerLaunchedDate = cast(journey_users.Launched_Date as Date) and journey_id = @journeyId
	WHERE  journey_users.User_Id is null or (@isLaunchedDateFilterAvailable <> 0 and learnerLaunchedDate is null)
END

IF @journeyIds IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
	WHERE  journey_users.User_Id is null
END

select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where (User_Status != 2 or ISNULL(@includeInActiveUsers,0) = 1) and (Users.Is_Archived is null or Users.Is_Archived <> 1)

END

GO

---- End of Script 5


/****** Object:  StoredProcedure [dbo].[FilterUserIdsForEncryptedDB]    Script Date: 22-08-2022 2.05.26 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[FilterUserIdsForEncryptedDB]
@udfFilterJson NVARCHAR (MAX), @managerId INT, @managerTypeId INT, @fetchNestedReportees BIT, @userId INT, @adminUserId INT, @firstName NVARCHAR (100), @lastName NVARCHAR (100), @userName NVARCHAR (150), @email NVARCHAR (150), @userContexts NVARCHAR (50), @userStatus INT, @journeyId INT, @includeInActiveUsers BIT, @searchText NVARCHAR (150), @journeyIds VARCHAR (MAX)=NULL, @additionalFilterQuery NVARCHAR (MAX)=NULL, @userIds NVARCHAR (MAX)=NULL, @journeyLaunchDateFilter NVARCHAR (MAX)=NULL
AS
BEGIN
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @UdfFilterQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @isLaunchedDateFilterAvailable AS INT = NULL;
    DECLARE @userFilterApplied AS BIT = NULL;
    SET @isLaunchedDateFilterAvailable = 0;
    CREATE TABLE #tblFilteredUserIds (
        User_Id INT
    );
    CREATE TABLE #tblJourneyLaunchDateFilter (
        learnerLaunchedDate DATE
    );
    IF @journeyLaunchDateFilter IS NOT NULL
       AND ISJSON(@journeyLaunchDateFilter) > 0
        BEGIN
            INSERT INTO #tblJourneyLaunchDateFilter
            SELECT value AS learnerLaunchedDate
            FROM   OPENJSON (@journeyLaunchDateFilter);
            SET @isLaunchedDateFilterAvailable = (SELECT count(1)
                                                  FROM   #tblJourneyLaunchDateFilter);
        END
    DECLARE @filteredUserId AS INT = NULL;
    IF @userName IS NOT NULL
       OR @email IS NOT NULL
        BEGIN
            SET @filteredUserId = (SELECT TOP 1 User_Id
                                   FROM   Users
                                   WHERE  User_Name = @userName
                                          OR Email = @email);
            SET @userFilterApplied = 1;
        END
    IF @filteredUserId IS NULL
       AND @searchText IS NOT NULL
        BEGIN
            SET @filteredUserId = (SELECT TOP 1 User_Id
                                   FROM   Users
                                   WHERE  User_Name = @searchText);
            SET @userFilterApplied = 1;
        END
    SET @Query = '';
    DECLARE @managerUserStatus AS INT = NULL;
    IF @managerId IS NOT NULL
       AND @managerTypeId IS NOT NULL
        BEGIN
            SET @managerUserStatus = (SELECT User_Status
                                      FROM   Users
                                      WHERE  User_Id = @managerId);
            IF ISNULL(@fetchNestedReportees, 0) = 0
                BEGIN
                    SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)';
                END
            ELSE
                BEGIN
                    SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + CAST (@managerId AS VARCHAR (10)) + ' and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + '
			and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                END
        END
    ELSE
        IF @managerId IS NOT NULL
            BEGIN
                SET @managerUserStatus = (SELECT User_Status
                                          FROM   Users
                                          WHERE  User_Id = @managerId);
                IF ISNULL(@fetchNestedReportees, 0) = 0
                    BEGIN
                        SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)';
                    END
                ELSE
                    BEGIN
                        SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + CAST (@managerId AS VARCHAR (10)) + '
			and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                    END
            END
        ELSE
            IF @managerTypeId IS NOT NULL
                BEGIN
                    SET @managerUserStatus = (SELECT User_Status
                                              FROM   Users
                                              WHERE  User_Id = @managerId);
                    IF ISNULL(@fetchNestedReportees, 0) = 0
                        BEGIN
                            SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)';
                        END
                    ELSE
                        BEGIN
                            SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + '
			and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                        END
                END
    IF @udfFilterJson IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SELECT @UdfFilterQuery = ISNULL(@UdfFilterQuery + ' UNION ALL ', '') + filterQuery
            FROM   (SELECT 'select 
		distinct User_Id 
		from UDF_Summary 
		where ' + CASE WHEN fieldValue IS NULL THEN 'Field_Value_' + CAST (fieldId AS VARCHAR (10)) + ' is null ' ELSE 'Field_Value_' + CAST (fieldId AS VARCHAR (10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue, 'null') + ''','','') ' + ')' END AS filterQuery
                    FROM   OPENJSON (@udfFilterJson) WITH (fieldId NVARCHAR (20) '$.fieldId', fieldValue NVARCHAR (300) '$.fieldValue') AS udfFilter
                           INNER JOIN
                           Organisation_Meta_Data_Definitions
                           ON udfFilter.fieldId = Organisation_Meta_Data_Definitions.Field_ID) AS filters;
            IF ISNULL(@UdfFilterQuery, '') <> ''
                BEGIN
                    DECLARE @udfFilterCount AS INT = (SELECT count(1)
                                                      FROM   OPENJSON (@udfFilterJson));
                    SET @UdfFilterQuery = 'select User_Id from
								(
								' + @UdfFilterQuery + '
								)a group by User_Id having count(1) = ' + CAST (@udfFilterCount AS VARCHAR (5));
                    SET @Query = @Query + @UdfFilterQuery;
                END
        END
    IF @userId IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'select ' + CAST (@userId AS VARCHAR (10)) + ' as User_Id';
        END
    IF @adminUserId IS NOT NULL  AND (@userId IS NULL OR @adminUserId <> @userId)
       AND (SELECT COUNT(User_Id)
            FROM   GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + CAST (@adminUserId AS VARCHAR (10)) + ')';
        END
    IF (@userIds <> ''
        AND @userIds IS NOT NULL)
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT value as User_Id from string_split(''' + @userIds + ''','','')';
        END
    IF @userContexts IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT User_Id from Users where ISJSON(User_Contexts) = 1 
	and  
	exists
	(
		select
		1
		from
		OPENJSON(User_Contexts,''$'') as userContext INNER JOIN OPENJSON(''' + @userContexts + ''',''$'') as filterUserContext  on userContext.value = filterUserContext.value
	)
	';
        END
    IF @userStatus IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT User_Id from Users where User_Status = ' + CAST (@userStatus AS VARCHAR (1));
        END
    IF @additionalFilterQuery IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + @additionalFilterQuery;
        END
    IF @Query <> ''
        BEGIN
            SET @Query = REPLACE(@Query, '{insertQuery}', 'insert into #tblFilteredUserIds ');
            EXECUTE (@Query);
        END
    ELSE
        BEGIN
            INSERT INTO #tblFilteredUserIds
            SELECT User_Id
            FROM   Users;
        END
    IF @journeyId IS NOT NULL
        BEGIN
            DELETE #tblFilteredUserIds
            FROM   #tblFilteredUserIds
                   LEFT OUTER JOIN
                   journey_users
                   ON #tblFilteredUserIds.User_Id = journey_users.User_Id
                      AND journey_id = @journeyId
                   LEFT OUTER JOIN
                   #tblJourneyLaunchDateFilter
                   ON #tblJourneyLaunchDateFilter.learnerLaunchedDate = CAST (journey_users.Launched_Date AS DATE)
                      AND journey_id = @journeyId
            WHERE  journey_users.User_Id IS NULL
                   OR (@isLaunchedDateFilterAvailable <> 0
                       AND learnerLaunchedDate IS NULL);
        END
    IF @journeyIds IS NOT NULL
        BEGIN
            DELETE #tblFilteredUserIds
            FROM   #tblFilteredUserIds
                   LEFT OUTER JOIN
                   journey_users
                   ON #tblFilteredUserIds.User_Id = journey_users.User_Id
                      AND journey_id IN (SELECT value
                                         FROM   STRING_SPLIT (@journeyIds, ','))
            WHERE  journey_users.User_Id IS NULL;
        END
    SELECT #tblFilteredUserIds.User_Id
    FROM   #tblFilteredUserIds
           INNER JOIN
           Users
           ON #tblFilteredUserIds.User_Id = Users.User_Id
    WHERE  (User_Status != 2
            OR ISNULL(@includeInActiveUsers, 0) = 1)
           AND (Users.Is_Archived IS NULL
                OR Users.Is_Archived <> 1)
           AND (@userFilterApplied IS NULL
                OR #tblFilteredUserIds.User_Id = @filteredUserId);
END

---- End of Script 6


CREATE OR ALTER  PROCEDURE GetLoginAnalyticsOfAllUser
@startTime DATETIME,
@endTime DATETIME,
@offset INT,
@fetchCount INT,
@isReport BIT,
@fetchTotalCount BIT,
@orderBy NVARCHAR(300),
@orderByType NVARCHAR(300),
@timezoneOffsetInMins INT,
@adminUserId int,
@managerId int,
@managerTypeId int,
@searchText NVARCHAR(150)
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserSessionDetails
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblTempSessionsTable

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCount INT

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserSessionDetails
(
	User_Id INT,
	TimeSpent INT,
	Webcount INT,
	Appcount INT,
	LastLoginTime DATETIME
)

CREATE TABLE #tblTempSessionsTable
(
	userId INT,
	Login_Time DATETIME,
	UserStatus NVARCHAR(100)
)

CREATE TABLE #tblUserIds
(
	User_Id INT
)
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
insert into #tblFilteredUserIds
	SELECT User_Id FROM dbo.GetAllAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(user_Id) FROM #tblFilteredUserIds);

IF(@allowedUserCount = 0)
BEGIN
insert into #tblFilteredUserIds
  SELECT DISTINCT User_ID from User_Sessions_View where Login_Time >= @startTime and Login_Time <= @endTime
  UNION ALL
  SELECT DISTINCT User_ID from User_Sessions_DELETED where Login_Time >= @startTime and Login_Time <= @endTime
END
IF @orderBy is null
	SET @orderBy = 'UserFullName'

IF @orderByType is null
	SET @orderByType = 'asc'

IF @isReport = 1
BEGIN
	SET @fetchCount = null
	SET @orderBy = 'User Name'
	SET @orderByType = 'asc'
	SET @fetchTotalCount = 0
END
IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	IF @orderBy in ('UserName','UserFullName','Email')
	BEGIN
		SET @orderBy = 'UserId'
	END
END
IF @fetchTotalCount = 1 and @offset = 0
BEGIN
	SET @totalCount =
	(
		select COUNT(DISTINCT User_Sessions_View.User_Id) from Users
		inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
		inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	) 
	+ 
	(
		select COUNT(DISTINCT User_Sessions_DELETED.User_Id) from Users_DELETED
		inner join User_Sessions_DELETED on Users_DELETED.User_Id = User_Sessions_DELETED.User_Id
		inner join #tblFilteredUserIds on User_Sessions_DELETED.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	)
END
SET @Query = N'

INSERT INTO #tblTempSessionsTable
select
DISTINCT Users.User_Id as userId,
'+IIF(@orderBy = 'LastLoginTime','User_Sessions_View.Login_Time,',''''',')+'
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as UserStatus
from
Users
inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
where Login_Time >= '''+ cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''

UNION ALL

select
DISTINCT Users_DELETED.User_Id as userId,
'+IIF(@orderBy = 'LastLoginTime','User_Sessions_DELETED.Login_Time,',''''',')+'
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as UserStatus
from
Users_DELETED
inner join User_Sessions_DELETED on Users_DELETED.User_Id = User_Sessions_DELETED.User_Id
inner join #tblFilteredUserIds on User_Sessions_DELETED.User_Id = #tblFilteredUserIds.User_Id
where Login_Time >= '''+ cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + ''''

EXEC(@Query)

IF @orderBy not in ('TimeSpent','Webcount','Appcount','LastLoginTime') and  ISNULL(@isReport,0) = 0
BEGIN
	IF @orderBy in ('UserName','UserFullName','UserStatus')
	BEGIN
		DECLARE @columnName NVARCHAR(MAX) = null
		IF @orderBy = 'UserName'
			SET @columnName = 'User_Name'
		ELSE IF @orderBy = 'UserFullName'
			SET @columnName = 'Display_Name'
		ELSE IF @orderBy = 'UserStatus'
			SET @columnName = 'User_Status'
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select DISTINCT userId,
			'+ @columnName + '[' + ISNULL(@orderBy,'userFullName') + '] 
			from 
			Users
			inner join #tblTempSessionsTable on #tblTempSessionsTable.userId = Users.User_Id
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'

		EXEC(@Query)
	END
	ELSE IF @orderBy = 'UserId'
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select DISTINCT userId from #tblTempSessionsTable
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'

		EXEC(@Query)
	END
	ELSE
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select User_Id from
		(
			select * from #tblTempSessionsTable
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + ',UserFullName
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'
		EXEC(@Query)
	END
END
ELSE IF @orderBy = 'LastLoginTime'
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select userId from #tblTempSessionsTable
	ORDER BY Login_Time '  + ISNULL(@orderByType,'Asc')  + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	'
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblUserIds
	select Users.User_Id from Users
	inner join #tblFilteredUserIds on Users.User_Id = #tblFilteredUserIds.User_Id
	UNION ALL
	select Users_DELETED.User_Id from Users_DELETED
	inner join #tblFilteredUserIds on Users_DELETED.User_Id = #tblFilteredUserIds.User_Id
END

insert into #tblUserSessionDetails
select
User_Sessions_View.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
MAX(Login_Time) as LastLoginTime
from
User_Sessions_View
inner join #tblUserIds on User_Sessions_View.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions_View.User_Id

UNION ALL

select
User_Sessions_DELETED.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
MAX(Login_Time) as LastLoginTime
from
User_Sessions_DELETED
inner join Users_DELETED on User_Sessions_DELETED.User_Id = Users_DELETED.User_Id
inner join #tblUserIds on User_Sessions_DELETED.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions_DELETED.User_Id


SET @Query = N'
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as userId,','') + '
Display_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users
inner join #tblUserSessionDetails on Users.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id ' +
' UNION ALL 
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users_DELETED.User_Id as userId,','') + '
Display_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
''Deleted'' as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users_DELETED
inner join #tblUserSessionDetails on Users_DELETED.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users_DELETED.User_Id = UDF_Summary.User_Id
' + IIF(ISNULL(@isReport, 0) = 0 , 'ORDER BY [' + ISNULL(@orderBy, 'userFullName') + '] ' + ISNULL(@orderByType, 'Asc')   + IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1,'',IIF(@orderBy not in ('userFullName','User Name'), ',userFullName ','')) + '', '')


EXEC(@Query)

END

GO
---- End of Script 7


-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Create Date: 10/Nov/2022
-- Description: Stored procedure to take the participants of a Classroom batch based on the enrollment mode and other filters
-- =============================================
CREATE OR ALTER PROCEDURE GetClassroomParticipants
(    
	@moduleId INT ,
	@batchId INT,
	@participantMode INT,
	@searchString NVARCHAR(MAX) = NULL,
	@searchStringEncrypted NVARCHAR(MAX) = NULL,
	@firstName NVARCHAR(150) = NULL,
	@lastName NVARCHAR(150) = NULL,
	@email NVARCHAR(150) = NULL,
	@userName NVARCHAR(150) = NULL,
	@userNameForEncryption NVARCHAR(150) = NULL,
	@emailForEncryption  NVARCHAR(150) = NULL,
	@udfFilterJson NVARCHAR(MAX) = NULL, --'[{"fieldId":40,"fieldValue":"421,1296,2558"}]'
	@sortByField NVARCHAR(150) = NULL,
	@sortOrder NVARCHAR(10) = NULL,
	@fetchAllUsers BIT = 0,
	@offSet INT = 0,
	@fetchCount INT = 0,
	@adminUserId INT = 1,
	@isReport BIT = 0,
	@isInstructorList BIT = 0,
	@inviteList BIT = 0,
	@timezoneOffsetInMins INT,
	@totalUserCount INT = 0 OUTPUT
)
AS
BEGIN
   DECLARE @ColumnEncrytpionEnabled BIT
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)


DECLARE @displayTime BIT 
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);

SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') FROM Application_Settings WHERE Setting_Id = 41)

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

DROP TABLE IF EXISTS #tblFilteredUserIds
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);

DROP TABLE IF EXISTS #moduleAudienceIds
CREATE TABLE #moduleAudienceIds
(
	User_Id INT
)	


DECLARE @isUserFilterAvailable BIT = 0;

IF(@udfFilterJson IS NOT NULL OR @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userNameForEncryption IS NOT NULL  OR @emailForEncryption IS NOT NULL OR @searchStringEncrypted IS NOT NULL)
BEGIN
	SET @isUserFilterAvailable = 1;
END


-- Skill score is not part of this list
IF(@sortByField = 'skillScore')
BEGIN
	SET @sortByField = 'U.Updated_On'
END

IF((@sortByField IS NULL OR (@sortByField = 'userName' OR @sortByField = 'email')) AND ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	SET @sortByField = 'U.Updated_On'
END
ELSE
BEGIN
	IF(@sortByField = 'userDisplayName')
		SET @sortByField = 'U.Display_Name'
	ELSE IF(@sortByField = 'userName')
		SET @sortByField = 'U.User_Name'
END


IF(@inviteList = 1)
BEGIN
	INSERT INTO #moduleAudienceIds
		SELECT ModuleAudience.userId
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		WHERE moduleId = @moduleId AND batchId = @batchId;
END


IF(@isUserFilterAvailable = 1)
BEGIN
	IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIdsForEncryptedDB @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,NULL,NULL,NULL,NULL,@searchStringEncrypted,NULL,null,NULL
		END
	ELSE
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIds @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userName,@email,NULL,NULL,NULL,NULL,@searchString,NULL,null,NULL
		END
END
ELSE
BEGIN
	IF(@isInstructorList = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
			SELECT Instructor_User_Id from Module_Batch_Instructors WHERE Module_ID = @moduleId AND Batch_Id = @batchId
	END
	ELSE
	BEGIN
	IF(@inviteList = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
					SELECT Module_Nomination_Invitees.User_Id from Module_Nomination_Invitees 
					WHERE Module_ID = @moduleId AND Batch_Id = @batchId
					AND (@participantMode = 1 OR not exists (select * From #moduleAudienceIds where User_Id = Module_Nomination_Invitees.User_Id))
		END
		ELSE
			BEGIN
				INSERT INTO #tblFilteredUserIds
					SELECT User_Id from Module_Audiences WHERE Module_ID = @moduleId
			END
	END
END


IF(@isInstructorList = 1)
BEGIN
	SET @totalUserCount = (SELECT COUNT(1) FROM Module_Batch_Instructors WHERE Module_Id = @moduleId AND Batch_Id = @batchId)
END
ELSE
BEGIN
	IF(@inviteList = 1)
	BEGIN
		SET @totalUserCount = (SELECT COUNT(1) FROM Module_Nomination_Invitees 
		JOIN #tblFilteredUserIds on #tblFilteredUserIds.User_Id = Module_Nomination_Invitees.User_Id
		WHERE Module_Nomination_Invitees.Module_Id = @moduleId AND Batch_Id = @batchId AND User_Status = @participantMode)
	END 
	ELSE
	BEGIN

		SET @totalUserCount = (SELECT COUNT(ModuleAudience.userId)
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		JOIN #tblFilteredUserIds ON ModuleAudience.userId = #tblFilteredUserIds.User_Id
		WHERE moduleId = @moduleId AND batchId = @batchId);
	END
END


DECLARE @Query NVARCHAR(MAX) = '';


IF(@fetchAllUsers = 1)
BEGIN
	IF(@isInstructorList =1)
	BEGIN
		SELECT Instructor_User_Id FROM Module_Batch_Instructors MBI
		JOIN #tblFilteredUserIds on MBI.Instructor_User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId
	END
	IF(@inviteList = 1)
	BEGIN
		SELECT MNI.User_Id FROM Module_Nomination_Invitees MNI
		JOIN #tblFilteredUserIds on MNI.User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId AND User_Status = @participantMode
	END
	ELSE
	BEGIN
		SELECT ModuleAudience.userId
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		JOIN #tblFilteredUserIds ON ModuleAudience.userId = #tblFilteredUserIds.User_Id
		WHERE moduleId = @moduleId AND batchId = @batchId;
	END
	return
END


DECLARE @dateType NVARCHAR(30)
IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'


IF(@isInstructorList = 1)
	BEGIN
		SET @Query = 'SELECT 
			Module_Id AS moduleId,
			Instructor_User_Id AS participantId,
			Email AS emailId,
			Display_Name AS participantName,
			First_Name AS userFirstName,
			CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
			Last_Name AS userLastName,
			User_Name AS userName,
			First_Name AS FirstName,
			Last_Name AS LastName,
			Profile_Pic AS ProfilePic,
			Email,
			U.User_Id AS UserId,
			U.User_Name AS UserName,
			'+ @UdfSummaryColumnName +'
		FROM Module_Batch_Instructors MBI
		JOIN #tblFilteredUserIds on MBI.Instructor_User_Id = #tblFilteredUserIds.User_Id
		JOIN Users U ON MBI.Instructor_User_Id = U.User_Id
		LEFT JOIN UDF_Summary on U.User_Id = UDF_Summary.User_Id
		WHERE Module_Id = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND Batch_Id = '+CAST(@batchId AS NVARCHAR(10)) +'
		ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
		+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
	END 
ELSE
	BEGIN
		IF(@inviteList = 1)
			BEGIN
			   SET @Query = 'SELECT U.Email as emailId,
			    U.User_Id AS UserId,
				Profile_Pic as userProfileImage,
				Display_Name participantName,
				First_Name userFirstName,
				Last_Name userLastName,
				User_Name userName,
				First_Name FirstName,
				First_Name LastName,
				Profile_Pic ProfilePic,
				Email,
				User_Name UserName,
				User_Profile_Links userProfileLinks,
				CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
				'+ @UdfSummaryColumnName +' FROM Module_Nomination_Invitees MNI
				JOIN #tblFilteredUserIds ON MNI.User_Id = #tblFilteredUserIds.User_Id
				JOIN Users U on MNI.User_Id = U.User_Id
				LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id 
				WHERE MNI.User_Status = '+ CAST(@participantMode AS NVARCHAR(10)) +' AND MNI.Module_Id = '+CAST(@moduleId AS NVARCHAR(10)) +' AND MNI.Batch_Id = '+CAST(@batchId AS NVARCHAR(10))+'
				ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
				+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY';
			END
		ELSE
			BEGIN
				SET @Query = '
				SELECT ModuleAudience.*,
				U.Email as emailId,
				Profile_Pic as userProfileImage,
				Display_Name participantName,
				First_Name userFirstName,
				Last_Name userLastName,
				User_Name userName,
				First_Name FirstName,
				First_Name LastName,
				Profile_Pic ProfilePic,
				Email,
				User_Name UserName,
				User_Profile_Links userProfileLinks,
				CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
				'+ @UdfSummaryColumnName +'
				FROM
				(
					SELECT Module_Id as moduleId,
					User_Id as participantId,
					User_Id as UserId,
					participantMode,
					Audience_Metadata  as metaInfo,
					batchId,
					Participation_Log as participationLog,
					CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as enrolledDate
					FROM Module_Audiences
					cross apply 
					( 
						select 
						JSON_VALUE(Audience_Metadata,''$.participantMode'') as participantMode,
						JSON_VALUE(Audience_Metadata,''$.batchId'') as batchId
						union  
						select  
						participantMode,batchId
						from OPENJSON(Audience_Metadata,''$.additionalBatches'') 
						with 
						( 
							participantMode int ''$.participantMode'', 
							batchId int ''$.batchId''
						) 
					)as audMeta
				) AS ModuleAudience
				JOIN #tblFilteredUserIds on ModuleAudience.userId = #tblFilteredUserIds.User_Id
				JOIN Users U on ModuleAudience.userId = U.User_Id
				LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id
				WHERE moduleId = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND batchId = '+CAST(@batchId AS NVARCHAR(10)) + ' AND participantMode = '+ CAST(@participantMode AS NVARCHAR(10)) +'
				ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
				+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
			END
	END

EXEC(@Query)
END
GO
---- End of Script 8


-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:      <Author, , Name>
-- Create Date: <Create Date, , >
-- Description: <Description, , >
-- =============================================


CREATE OR ALTER PROCEDURE [dbo].[GetDetailedFeedback]
(
	@AssignmentId INT,
	@EvaluatorId INT,
	@byUser BIT,
    @searchText NVARCHAR (150),
    @searchTextEncrypted NVARCHAR(150),
	@offset INT, 
	@limit INT, 
	@orderBy NVARCHAR (50), 
	@orderByType NVARCHAR (4)
)
AS
BEGIN
    --  DROP TABLE 
	--  IF EXISTS 
	-- 	#tblAllowedUserIds,
	-- 	#assignmentBuddyMapping,
	-- 	#userAssignmentGradedByMapping,
    --  #userAssignmentGradedByEvaluator,
	-- 	#userAssignmentUngradedByManagerMapping,
	-- 	#assignmentUngradedByManager,
	-- 	#byUserMapping,
	--  #questionUser_Mapping,
	-- 	#questionDefinitions,
	-- 	#questionName,
	-- 	#byQuestionMapping
    DECLARE @ColumnEncryptionEnabled AS BIT = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                            FROM   Application_Settings
                                            WHERE  Setting_Id = 41);
    CREATE TABLE #tblAllowedUserIds
    (
		User_Id INT
    )
    INSERT INTO #tblAllowedUserIds
    SELECT 
		User_Id 
	FROM dbo.GetAllowedUserIdsForAdminAccess(@EvaluatorId)

    DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds)
    DECLARE @assigmentBuddyMappingQuery NVARCHAR(MAX) =N'
		SELECT 
			a.Assignment_Id, a.Participant_User_Id 
		FROM Assignment_Participants a
		JOIN Activities act ON act.Activity_ID=a.Assignment_Id
		JOIN Module_Activities_Mapping mam ON mam.Activity_ID = act.Activity_ID
        JOIN Modules mo ON mo.Module_ID = mam.Module_ID'
		+ IIF(@allowedUserIdsForAdminAccessCount > 0,N' 
		JOIN #tblAllowedUserIds aui ON a.Participant_User_Id = aui.User_Id ',' ') +'
		LEFT JOIN User_Managers m ON a.Participant_User_Id=m.User_Id
		OUTER APPLY OPENJSON 
		(
			IIF (
				ISNULL(Activity_Meta_Information, '''') = '''', 
				''{}'', 
				IIF (
					ISJSON(Activity_Meta_Information) = 1, 
					Activity_Meta_Information, 
					''{}''
					)
				),
			N''$.evaluators''
		) e
		WHERE 
			a.Participant_Status in (2,3,4,5,6,7) 
			AND ISNULL(Activity_Meta_Information, '''') <> ''''
			AND (
					((
						Manager_Id= '+CAST(@EvaluatorId as VARCHAR(10))+' 
						AND ISNULL(JSON_VALUE(Activity_Meta_Information,''$.evaluatorType''),0)>0
					) 
					OR e.value='+CAST(@EvaluatorId as VARCHAR(10))+')
					OR
					mo.Module_Author = '+CAST(@EvaluatorId as VARCHAR(10))+'
				)'
    create table #assignmentBuddyMapping(AssignmentId INT, ParticipantId INT)
    INSERT INTO #assignmentBuddyMapping
    EXEC (@assigmentBuddyMappingQuery)

    DECLARE @userAssignmentGradedByQuery NVARCHAR(MAX)= N'
		SELECT 
			q.Question_Id,a.AssignmentId, q.User_Id,STRING_AGG(additionalEvaluations.gradedByUserId, '','') AS GradedBy, MAX(q.Updated_On) 
		FROM Question_User_Responses q
		JOIN Question_Collection qc ON qc.Question_Id=q.Question_Id
		JOIN #assignmentBuddyMapping a ON a.ParticipantId=q.User_Id'
		+ IIF(@allowedUserIdsForAdminAccessCount > 0,N' 
		JOIN #tblAllowedUserIds aui ON q.User_Id = aui.User_Id ',' ') +'
		OUTER APPLY   
		(
			SELECT gradedByUserId FROM OPENJSON
			(
				IIF(
					ISNULL(q.User_Response_MetaData, '''') = '''',
					''{}'',
					IIF(
						ISJSON(q.User_Response_MetaData) = 1,
						q.User_Response_MetaData
						, ''{}''
						)
					), 
				N''$.additionalEvaluations''
			)
			WITH 
			(
				gradedByUserId INT
			)
			UNION
			SELECT JSON_VALUE(
								IIF(ISJSON(q.User_Response_MetaData) = 1,
									q.User_Response_MetaData,
									''{}''
									)
								,''$.gradedByUserId''
							)
		) AS additionalEvaluations
		WHERE qc.Question_Context_Id = '+CAST(@AssignmentId AS VARCHAR(10))+'
		GROUP BY q.User_Id, q.Question_Id, a.AssignmentId'
    CREATE TABLE #userAssignmentGradedByMapping(QuestionId INT, AssignmentId INT, UserId INT, GradedBy NVARCHAR(MAX), UpdatedOn DATETIME)
    INSERT INTO #userAssignmentGradedByMapping
    Exec (@userAssignmentGradedByQuery)

    CREATE TABLE #userAssignmentGradedByEvaluator(UserId INT,GradedBy NVARCHAR(MAX))
	INSERT INTO #userAssignmentGradedByEvaluator
	SELECT 
		UserId,
		'['+STRING_AGG(GradedBy,',')+']'
	FROM #userAssignmentGradedByMapping
	GROUP BY UserId


    create table #userAssignmentUngradedByManagerMapping(QuestionId INT, AssignmentId INT, UserId INT)
    INSERT INTO #userAssignmentUngradedByManagerMapping
    SELECT 
		QuestionId, AssignmentId, UserId 
	FROM #userAssignmentGradedByMapping
    where convert(NVARCHAR,@EvaluatorId) NOT IN ( SELECT value FROM STRING_SPLIT(GradedBy,','))
    CREATE TABLE #assignmentUngradedByManager(AssignmentId INT, UserId INT)
    INSERT INTO #assignmentUngradedByManager
    SELECT
		DISTINCT AssignmentId,UserId 
	FROM #userAssignmentUngradedByManagerMapping
	
    DECLARE @userMappingQuery NVARCHAR(MAX) = N'
	SELECT 
		u.User_Id, u.Display_Name as UserName,u.Profile_Pic as ProfilePic, COUNT(Attempt_Number) as ReattemptCount,ma.Published_On as ''Enrolled_On'', '+ 'IIF(ISNULL(uagm.GradedBy,'''')='''' OR (NOT EXISTS(SELECT VALUE FROM OPENJSON(uagm.GradedBy)WHERE VALUE='+cast(@EvaluatorId as VARCHAR(10))+')),''2'',''4'')'+' as ParticipantStatus
	FROM #assignmentUngradedByManager aum
    JOIN Users u ON u.User_Id=aum.UserId
    JOIN #userAssignmentGradedByEvaluator uagm ON uagm.UserId = u.User_Id'
    + IIF(@allowedUserIdsForAdminAccessCount > 0,N' JOIN #tblAllowedUserIds aui ON u.User_Id = aui.User_Id ',' ') +
    'LEFT JOIN Assignment_Participants ap ON (ap.Assignment_Id = aum.AssignmentId and ap.Participant_User_Id = aum.UserId)
    LEFT JOIN Assignment_Participants_Past_Attempts appa ON (appa.Assignment_Id = aum.AssignmentId and appa.Participant_User_Id = aum.UserId)
    LEFT JOIN Module_Audiences ma ON (ma.Module_ID=
		(SELECT Module_ID FROM Module_Activities_Mapping where Activity_ID=' +cast(@AssignmentId as VARCHAR(10))+ ') and ma.User_Id=u.User_Id)
    WHERE aum.AssignmentId=' +CAST(@AssignmentId as VARCHAR(10))+ ' 
    GROUP BY u.User_Id,u.Display_Name, u.Profile_Pic, uagm.GradedBy, ma.Published_On'
    CREATE TABLE #byUserMapping(UserId INT, UserName NVARCHAR(MAX), ProfilePic NVARCHAR(MAX), ReattemptCount INT, EnrolledOn DateTime, CompletionStatus INT)
    INSERT INTO #byUserMapping
    EXEC (@userMappingQuery)

	
    CREATE TABLE #questionUserMapping(questionId INT, learnerAttempted INT, reporteesEvaluated INT)
    INSERT INTO #questionUserMapping
    SELECT
        aa.QuestionId,
        COUNT(DISTINCT aa.UserId) AS Learner_Attempted,
        COUNT(DISTINCT aa.UserId) - COUNT(DISTINCT aum.UserId) AS Reportees_Evaluated
    FROM
    #userAssignmentGradedByMapping aa
        INNER JOIN Question_Collection a ON(a.Question_Id = aa.QuestionId)
        LEFT JOIN #userAssignmentUngradedByManagerMapping aum ON (aa.QuestionId = aum.QuestionId) 
    WHERE aa.AssignmentId = @AssignmentId
    GROUP BY aa.QuestionId

	CREATE TABLE #questionDefinitions(questionId INT, questionDefinition NVARCHAR(MAX))
	INSERT INTO #questionDefinitions
	SELECT
		DISTINCT qc.Question_Id ,qc.Question_Definition 
	FROM Question_User_Responses q 
	INNER JOIN Question_Collection qc ON q.Question_Id=qc.Question_Id
	where qc.Question_Context_Id=@AssignmentId

	CREATE TABLE #questionName(questionId INT, questionName NVARCHAR(MAX))
    INSERT INTO #questionName
	SELECT 
		DISTINCT qc.questionId ,STRING_AGG(blocks.text, ' <br/> ') as questionName 
	FROM #questionDefinitions qc 
	OUTER APPLY  OPENJSON
	(
		IIF
			(
				ISNULL(qc.questionDefinition, '') = '', 
				'{}', 
				IIF(ISJSON(qc.questionDefinition) = 1,
				qc.questionDefinition,
				'{}')
			), 
			N'$.blocks'
	)
	WITH
	(
		text NVARCHAR(MAX)
	)
	AS blocks
	GROUP BY qc.questionId

	CREATE TABLE #byQuestionMapping(questionId INT, questionName NVARCHAR(MAX), learnerAttempted INT, reporteesEvaluated INT)
    INSERT INTO #byQuestionMapping
	SELECT 
		qum.questionId,qc.questionName, qum.learnerAttempted, qum.reporteesEvaluated
	FROM #questionUserMapping qum
	INNER JOIN #questionName qc ON qc.questionId= qum.questionId

	DECLARE @searchQuery NVARCHAR(200)=''
	DECLARE @sortQuery NVARCHAR(200)=' order by '+ @orderBy + ' ' + @orderByType 
	DECLARE @offsetQuery NVARCHAR(200)=	' OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY ';

	IF @byUser=1 
	BEGIN
		IF(@searchText!='')
		BEGIN
            IF (1 = ISNULL(@ColumnEncryptionEnabled,0))
			    SET @searchQuery=' where userName = '+@searchTextEncrypted+''
            ELSE
			    SET @searchQuery=' where userName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT COUNT(userId) 
			FROM #byUserMapping 
			'+@searchQuery+'
			SELECT 
				userId, UserName, ProfilePic, ReattemptCount, EnrolledOn as enrolledOn, CompletionStatus 
			FROM #byUserMapping'
			+ @searchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
	ELSE 
	BEGIN
		IF(@searchText!='')
		BEGIN
			SET @searchQuery=' where questionName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT 
				COUNT(questionId) 
			FROM #byQuestionMapping '
			+@searchQuery+'
			SELECT
				questionId, questionName, learnerAttempted, reporteesEvaluated
			FROM #byQuestionMapping'
			+ @searchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
	
END
GO
---- End of Script 9


/****** Object:  StoredProcedure [dbo].[InsertUserDefinedFieldsFromJsonInput]    Script Date: 25-02-2023 11:03:30 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

--------


CREATE OR ALTER PROCEDURE [dbo].[InsertUserDefinedFieldsFromJsonInput]
	@userId INT,
	@inputJson NVARCHAR(MAX)
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
		--	DROP TABLE #tblUdfDetails

		--IF OBJECT_ID('tempdb..#insertedListItemIds') IS NOT NULL
		--	DROP TABLE #insertedListItemIds


	
		CREATE TABLE #tblUdfDetails
		(
		fieldId INT,
		fieldName NVARCHAR(300),
		fieldType NVARCHAR(100),
		fieldValue NVARCHAR(300),
		listItemId NVARCHAR(300),
		fieldText NVARCHAR(300)
		)

		CREATE TABLE #insertedListItemIds
		(
		fieldId INT,
		listItemId INT,
		listItemValue NVARCHAR(1000)
		)

		INSERT INTO #tblUdfDetails
		SELECT 
		(
			select Field_Id from Organisation_Meta_Data_Definitions where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))
		) as fieldId,
		fieldName,
		(
			select Field_Type from Organisation_Meta_Data_Definitions where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))
		) as fieldType,
		fieldValue,
		(
			case when ISNULL(fieldValue,'') = '' then ''
			when (select Field_Type from Organisation_Meta_Data_Definitions where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))) = 'List'
			then
				(
					select TOP 1 cast(List_Item_Id as NVARCHAR(300)) from User_Defined_Fields_List_Master where Field_Id =
					(
						select Field_Id from Organisation_Meta_Data_Definitions where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))
					) 
					and List_Item_Value =  RTRIM(LTRIM(fieldValue))
				)
			else
			null
			end
		) as listItemId,
		''
		FROM OPENJSON(@inputJson) 
		WITH
		(
		fieldId INT '$.fieldId',
		fieldName NVARCHAR(300) '$.fieldName',
		fieldValue NVARCHAR(300) '$.fieldValue'
		)
		IF EXISTS 
		(
			select 1 from #tblUdfDetails where fieldId is null
		)
		BEGIN
			RAISERROR ('User defined field dosen''t exist',11,-1);  
		END


		INSERT INTO User_Defined_Fields_List_Master(Field_ID,List_Item_Value,Updated_On)
		OUTPUT INSERTED.Field_Id,INSERTED.List_Item_Id,INSERTED.List_Item_Value Into #insertedListItemIds(fieldId,listItemId,listItemValue)
		select fieldId,RTRIM(LTRIM(fieldValue)),GETUTCDATE() from #tblUdfDetails where fieldType = 'List' and listItemId is null

		update #tblUdfDetails 
		set listItemId = #insertedListItemIds.listItemId, fieldText = #insertedListItemIds.listItemValue 
		from #insertedListItemIds
		where #tblUdfDetails.fieldId = #insertedListItemIds.fieldId 
		and fieldValue = #insertedListItemIds.listItemValue

		IF @userId is null
		BEGIN
			select 
			Field_ID as fieldId,
			Field_Name as fieldName,
			Field_Type as fieldType,
			ISNULL(
			(
			case when Field_Type = 'String' then fieldValue
			else listItemId
			end
			)
			,'') as fieldValue,
			ISNULL(fieldText,'') as fieldText,
			Is_Mandatory as isMandatory
			from Organisation_Meta_Data_Definitions 
			left join #tblUdfDetails on Organisation_Meta_Data_Definitions.Field_ID = #tblUdfDetails.fieldId
		END
		ELSE
		BEGIN
			select 
			Organisation_Meta_Data_Definitions.Field_Id as fieldId,
			Field_Name as fieldName,
			Field_Type as fieldType,
			ISNULL(
			(
				case when Field_Type = 'String' then 
				(
					ISNULL
					(
						(
							select fieldValue from #tblUdfDetails where fieldId = Organisation_Meta_Data_Definitions.Field_Id 
						),
						(
							select Field_Value from User_Meta_Data where Field_Id = Organisation_Meta_Data_Definitions.Field_Id and User_Id = @userId
						)
					)
				)
				else 
				(
					ISNULL
					(
						(
							select listItemId from #tblUdfDetails where fieldId = Organisation_Meta_Data_Definitions.Field_Id 
						),
						(
							select Field_Value from User_Meta_Data where Field_Id = Organisation_Meta_Data_Definitions.Field_Id and User_Id = @userId
						)
					)
				)
				end
			)
			,'') as fieldValue,
			ISNULL(
            (
                case when Field_Type = 'String' then 
                (
                    select Field_Value from User_Meta_Data where Field_Id = Organisation_Meta_Data_Definitions.Field_Id and User_Id = @userId
                         
                )
                else 
                (
                    ISNULL
                    (
                        (
                            select NULLIF(fieldText,'') from #tblUdfDetails where fieldId = Organisation_Meta_Data_Definitions.Field_Id 
                        ),
                        (
                            select List_Item_Value from User_Meta_Data
                            inner join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value =cast( User_Defined_Fields_List_Master.List_Item_Id as varchar(10))
                            where User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id and User_Id = @userId
                        )
                    )
                )
                end
            )
            ,'') as fieldText, -- this will return the existing list item text for the user and not the new list item ID
			Is_Mandatory as isMandatory
			from Organisation_Meta_Data_Definitions
			left join #tblUdfDetails on Organisation_Meta_Data_Definitions.Field_ID = #tblUdfDetails.fieldId  
		END
	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO
---- End of Script 10


CREATE OR ALTER PROCEDURE Evaluations_GetQuestionsForEvaluationCategory
	@evaluationId INT,
	@evaluationCategory INT,
	@evaluationRunId INT
AS

BEGIN

	SELECT
		Evaluation_Questions.Evaluation_Id AS EvaluationId,
		Evaluation_Questions.Evaluation_Question_Id AS QuestionId,
		Evaluation_Question_Type AS QuestionType,
		Evaluation_Question_Sub_Type AS QuestionSubType,
		Evaluation_Questions.Evaluation_Category AS EvaluationCategory,
		Evaluation_Question AS Question,
		Evaluation_Questions.Is_Mandatory AS IsMandatory,
		Points,
		Evaluation_Questions.Choices,
		Evaluation_Skill_Id AS SkillId
	FROM
		Evaluations
	INNER JOIN Evaluation_Questions ON Evaluations.Evaluation_Id = Evaluation_Questions.Evaluation_Id
	INNER JOIN Evaluation_Aggregations ON Evaluation_Aggregations.Evaluation_Id = Evaluation_Aggregations.Evaluation_Id 
		AND Evaluation_Questions.Evaluation_Question_Id = Evaluation_Aggregations.Evaluation_Question_Id
	WHERE 
		Evaluations.Evaluation_Id = @evaluationId 
		AND Evaluation_Type = 2
		AND Evaluation_Questions.Evaluation_Category = @evaluationCategory
		AND Evaluation_Run_Id = @evaluationRunId
		AND Aggregation_Type = 1

END

GO
---- End of Script 11


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModule]
 @moduleId INT
AS  
BEGIN 
	BEGIN TRY      
	 BEGIN TRANSACTION      
	 	--ModuleState
		DECLARE @moduleState_DRAFT INT = 1

		--ModuleType
		DECLARE @moduleType_LIVE INT = 2
		DECLARE @moduleType_CLASSROOM INT = 4

		--UserCertificateTypes
		DECLARE @UserCertificateTypes_INTERNAL_MODULE INT = 1

		DECLARE @moduleActivityIds NVARCHAR(MAX) = ''
		DECLARE @canDeleteLearnerAnalytics BIT = 0
		DECLARE @moduleReopened BIT
		DECLARE @moduleType INT
		DECLARE @moduleState INT

		SELECT @moduleType = Module_Type,
			   @moduleState = Module_State, 
			   @moduleReopened = CASE WHEN Module_Metadata IS NOT NULL AND ISJSON(Module_Metadata) > 0 THEN CAST(ISNULL(JSON_VALUE(Module_Metadata,'$.isReopened'),0) AS BIT) 
									  ELSE 0  END 
		FROM Modules WHERE Module_ID  = @moduleId

		DECLARE @str_moduleId NVARCHAR(20) 
		SET @str_moduleId = CAST(@moduleId AS NVARCHAR(20))

		DECLARE @whereConditionForModule_Id NVARCHAR(MAX)      
		SET @whereConditionForModule_Id = 'WHERE Module_Id = ' + @str_moduleId
				
		DECLARE @whereConditionForCertificate_Id NVARCHAR(MAX)      
		SET @whereConditionForCertificate_Id ='WHERE Certificate_Type = '+ CAST(@UserCertificateTypes_INTERNAL_MODULE AS NVARCHAR(20)) +' AND Certificate_Entity_Id = ' + @str_moduleId

		EXEC InsertToDeletedTable 'Module_Tag_Mapping',@whereConditionForModule_Id;      
		DELETE FROM Module_Tag_Mapping WHERE Module_Id = @moduleId

		EXEC InsertToDeletedTable 'Module_User_Defined_Field_Associations',@whereConditionForModule_Id;      
		DELETE FROM Module_User_Defined_Field_Associations WHERE Module_Id = @moduleId	

		EXEC [DeleteModuleDependencies] @moduleId
		IF(@moduleState <> @moduleState_DRAFT OR @moduleReopened = 1 OR @moduleType IN (@moduleType_LIVE, @moduleType_CLASSROOM))
		BEGIN 
			EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForModule_Id;      
			DELETE FROM Module_Audiences WHERE Module_Id = @moduleId
		END

		-- Related Activities for the Module
		SET @moduleActivityIds =
				(
					SELECT DISTINCT STRING_AGG( Activities.Activity_ID,',') FROM Activities INNER JOIN Module_Activities_Mapping 
					ON Activities.Activity_ID = Module_Activities_Mapping.Activity_ID AND Module_Activities_Mapping.Module_ID = @moduleId
				)	 
	
		IF(@moduleActivityIds IS NOT NULL AND @moduleActivityIds <> '')
		BEGIN
			EXEC [DeleteModuleActivities] @moduleActivityIds
		END

		EXEC [DeleteModuleBuzzPosts] @moduleId

		EXEC [DeleteModuleJourneys] @moduleId

		EXEC [DeleteModuleEvaluations] @moduleId

		EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForCertificate_Id;
		DELETE from User_Certificates WHERE Certificate_Type = @UserCertificateTypes_INTERNAL_MODULE AND Certificate_Entity_Id = @moduleId

		EXEC [UpdateCoachingProgress] null,@moduleId, null, 1/*For deleteModule - only ModuleId is required*/

		--Reduce the module count in skills table
		UPDATE SKILLS SET Skill_Modules_Count = Skill_Modules_Count - 1 FROM SKILLS INNER JOIN Modules 
		ON SKILLS.Skill_ID = Modules.Skill_ID WHERE Modules.Module_ID = @moduleId

		EXEC InsertToDeletedTable 'Modules',@whereConditionForModule_Id;
		DELETE from Modules Where Module_Id= @moduleId

	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH
END

GO
---- End of Script 12


DECLARE @default NVARCHAR(max) = N'{
    "timerConfig": "* * * * *",
    "toCopyManager": false,
    "category": "{term_module_1} Reminders",
    "categoryOrder": 5,
    "moduleTypes": [],    
    "enrollmentTypes": [],
    "managerTypesToCc": [],
    "toIncludeMandatoryModules": false,
    "specificSelfpacedModules": [],
    "specificILTModules": [],
    "specificLiveModules": [],
    "isSpecificSelfpacedModule": false,
    "isSpecificILTModule": false,
    "isSpecificLiveModule": false
}'

DECLARE @metaData NVARCHAR(max) = (SELECT Configuration_MetaData FROM Constants_Email_Types WHERE Email_Type_Id = 33)

IF @metaData IS NULL OR @metaData = ''
BEGIN
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = @default
    WHERE Email_Type_Id = 33
END
ELSE
BEGIN
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.moduleTypes')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.moduleTypes',JSON_QUERY(Configuration_MetaData,'$.moduleTypes')) ELSE JSON_MODIFY(Configuration_MetaData,'$.moduleTypes',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.managerTypesToCc')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.managerTypesToCc',JSON_QUERY(Configuration_MetaData,'$.managerTypesToCc')) ELSE JSON_MODIFY(Configuration_MetaData,'$.managerTypesToCc',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.enrollmentTypes')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.enrollmentTypes',JSON_QUERY(Configuration_MetaData,'$.enrollmentTypes')) ELSE JSON_MODIFY(Configuration_MetaData,'$.enrollmentTypes',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.toIncludeMandatoryModules',ISNULL(JSON_VALUE(Configuration_MetaData, '$.toIncludeMandatoryModules'), JSON_VALUE(@default, '$.toIncludeMandatoryModules')))
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.specificSelfpacedModules')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.specificSelfpacedModules',JSON_QUERY(Configuration_MetaData,'$.specificSelfpacedModules')) ELSE JSON_MODIFY(Configuration_MetaData,'$.specificSelfpacedModules',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.specificILTModules')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.specificILTModules',JSON_QUERY(Configuration_MetaData,'$.specificILTModules')) ELSE JSON_MODIFY(Configuration_MetaData,'$.specificILTModules',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.specificLiveModules')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.specificLiveModules',JSON_QUERY(Configuration_MetaData,'$.specificLiveModules')) ELSE JSON_MODIFY(Configuration_MetaData,'$.specificLiveModules',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.isSpecificSelfpacedModule',ISNULL(JSON_VALUE(Configuration_MetaData, '$.isSpecificSelfpacedModule'), JSON_VALUE(@default, '$.isSpecificSelfpacedModule')))
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.isSpecificILTModule',ISNULL(JSON_VALUE(Configuration_MetaData, '$.isSpecificILTModule'), JSON_VALUE(@default, '$.isSpecificILTModule')))
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.isSpecificLiveModule',ISNULL(JSON_VALUE(Configuration_MetaData, '$.isSpecificLiveModule'), JSON_VALUE(@default, '$.isSpecificLiveModule')))
    WHERE Email_Type_Id = 33
END
GO
---- End of Script 13


IF NOT EXISTS (
    SELECT 1
FROM application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.webEntitlements'))
WHERE setting_id = 33 AND [key] = 'isTrainerSkillsViewV2Enabled')
BEGIN
    UPDATE application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isTrainerSkillsViewV2Enabled', CAST(0 AS BIT))
    WHERE setting_id = 33
END 
GO
---- End of Script 14


UPDATE Constants_Email_Types 
SET Email_Header_Text = REPLACE(Email_Header_Text, 'clientWebUrl', 'clientAndroidAppUrl')
WHERE Email_Type_Id = 56
GO
---- End of Script 15
