

 CREATE OR ALTER PROCEDURE [dbo].[Evaluations_InsertEvaluationRun]

	@evaluationId INT,

	@evaluationRunType INT,

	@evaluationRunEntityId INT,

	@evaluationRunDescription NVARCHAR(200),

	@evaluationRunLaunchDate DATETIME,

	@audienceCount INT,

	@audienceCompleted INT,

	@userAttributes NVARCHAR(MAX),

	@localeText NVARCHAR(MAX),
 
	@evaluationEndDate DATETIME

AS

BEGIN



DECLARE @evaluationRunId INT

IF EXISTS (

	SELECT 1

	FROM Evaluation_Runs

	WHERE Evaluation_Id = @evaluationId

		AND Evaluation_Run_Type = @evaluationRunType

		AND Evaluation_Run_Entity_Id = @evaluationRunEntityId

		AND Evaluation_Run_Entity_Id IS NOT NULL
)
    BEGIN

        UPDATE Evaluation_Runs
		
		SET 
		
		Evaluation_Run_Description = @evaluationRunDescription,

        Evaluation_Run_Launch_Date = @evaluationRunLaunchDate,

		Audience_Count = @audienceCount,

		Audience_Completed = @audienceCompleted,

		User_Attributes = @userAttributes,

		Locale_Text = @localeText,

		Evaluation_End_Date = @evaluationEndDate,

		Updated_On = GETUTCDATE()

        WHERE Evaluation_Id = @evaluationId

          AND Evaluation_Run_Type = @evaluationRunType

          AND Evaluation_Run_Entity_Id = @evaluationRunEntityId;
    END

ELSE

BEGIN

INSERT INTO Evaluation_Runs

(

	Evaluation_Id,

	Evaluation_Run_Type,

	Evaluation_Run_Entity_Id,

	Evaluation_Run_Description,

	Evaluation_Run_Launch_Date,

    Audience_Count,

    Audience_Completed,

	User_Attributes,

    Updated_On,

	Locale_Text,

	Evaluation_End_Date

)

VALUES

(

	@evaluationId,

	@evaluationRunType,

	@evaluationRunEntityId,

	@evaluationRunDescription,

	@evaluationRunLaunchDate,

    @audienceCount,

    @audienceCompleted,

	@userAttributes,

    GETUTCDATE(),

	@localeText,

	@evaluationEndDate

)

END

SET @evaluationRunId = (SELECT CAST(SCOPE_IDENTITY() AS INT));

DECLARE @loopCounter INT = 1

WHILE @loopCounter <= 3

BEGIN

    INSERT INTO Evaluation_Aggregations

    (

	    Evaluation_Id,

	    Evaluation_Run_Id,

	    Evaluation_Question_Id,

        External_Question_Id,

        Aggregation_Type,

        Aggregation_Value,

        Choices,

        Updated_On

    )

    select

	Evaluation_Id,

	@evaluationRunId,

	Evaluation_Question_Id,

	External_Question_Id,

	@loopCounter,

	0,

	case 

	when Evaluation_Question_Type = 1 and @loopCounter in (1,3) then 

    (

        (

		    select cast(n as varchar(3)) as label,0 as aggregateValue 

			from (values(1),(2),(3),(4),(5),(6),(7),(8),(9),(10))a(n) where n < = Points

			FOR JSON PATH

	    )

    ) 

	when Evaluation_Question_Type = 2 and @loopCounter in (1,3) then 

    (

        (

		    select * from

		    (

			    select 'yes' as label,0 as aggregateValue

			    UNION

			    select 'no' as label,0 as aggregateValue

		    )a

		    FOR JSON PATH

	    )

    )

    when Evaluation_Question_Type = 3 and @loopCounter in (1,3) then

    (

        select label, 0 as aggregateValue



        from OPENJSON(Choices)

        WITH

        (

            label NVARCHAR(500) '$.label'

        )



        FOR JSON PATH

    )



    end,

	GETUTCDATE()

    from Evaluation_Questions

    WHERE Evaluation_Id =  @evaluationId



    SET @loopCounter = @loopCounter + 1

END



DECLARE @entityId INT

DECLARE @evaluationType INT



select @entityId = Evaluation_Entity_Id,@evaluationType = Evaluation_Type from Evaluations where Evaluation_Id = @evaluationId



IF @evaluationType = 1

BEGIN

	INSERT INTO Evaluation_Audiences

	(

		Evaluation_Id,

		Evaluation_Run_Id,

		Evaluator_User_Id,

		Evaluatee_User_Id,

		Evaluation_Category,

		Evaluation_Status,

		Updated_On

	)

	select

	@evaluationId,

	@evaluationRunId,

	User_Id,

	User_Id,

	1,

	0,

	GETUTCDATE()

	from

	Module_Audiences 

	where 

	Module_ID = @entityId AND

	(

		@evaluationRunEntityId is null 

		or 

		(

			Audience_Metadata is not null and 

			Audience_Metadata <> '' and 

			ISJSON(Audience_Metadata) > 0 and 

			CAST(JSON_VALUE(Audience_Metadata,'$.batchId') as int) = @evaluationRunEntityId

		)

	)

END

IF NULLIF(@userAttributes,'') is null

BEGIN

	 UPDATE Evaluation_Runs SET User_Attributes = 

	 (

		select Target_Criteria from Evaluations where Evaluation_Id = @evaluationId

	 ) 

	 where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId

END





IF @evaluationType = 4

BEGIN 

INSERT INTO Evaluation_Audiences

	(

		Evaluation_Id,

		Evaluation_Run_Id,

		Evaluator_User_Id,

		Evaluatee_User_Id,

		Evaluation_Category,

		Evaluation_Status,

		Updated_On

	)

	select

	@evaluationId,

	@evaluationRunId,

	User_Id,

	User_Id,

	1,

	0,

	GETUTCDATE()

	from

	Journey_Users 

	where 

	Journey_Id = @entityId AND

	@evaluationRunEntityId is null 

END



select  @evaluationRunId;



END
GO
---- End of Script 1


CREATE OR ALTER  PROCEDURE [dbo].[GetDocumentAnalyticsByUser] 
  @activityIds NVARCHAR(MAX),
  @adminUserId INT,
  @offset INT = 0,
  @rowCount INT = 0,
 @totalUserCount INT = 0 OUTPUT
AS
BEGIN

DECLARE @UdfColumnName AS NVARCHAR(MAX);
DECLARE @Query AS NVARCHAR(MAX)

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

CREATE TABLE #analyticDetails
(
  userId INT,
  userStatus INT,
  viewedPageCount INT,
  endDate DATETIME,
  completedOn DATETIME,
  mappingMetaData NVARCHAR(MAX),
  activityId INT
);

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@activityIds,',');

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT 
SET @allowedUserCount = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_ID from Learner_Activity_Analytics
	JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
END


CREATE TABLE #tblUserIds 
( 
	UserId INT 
);

CREATE TABLE #tblActivityUsers
(
  Activity_ID INT,
  User_Id INT
);


INSERT INTO #tblActivityUsers
Select Distinct #tblActivityIds.Activity_ID,User_ID from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
JOIN #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId

INSERT INTO #tblUserIds
Select Distinct User_ID from #tblActivityUsers


DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
		+ QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
		+ columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
User_Status INT
)
SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns
EXEC(@Query)

SET @Query =
N'
insert into #tblUserDetails
select * from
(
select 
Users.User_Id,
User_Status,
Organisation_Meta_Data_Definitions.Field_Name as fieldName,
case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
from Users
left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
) as sourcetable
PIVOT 
(
MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
'
EXEC(@Query)

INSERT INTO #analyticDetails
Select u.user_Id as userId,
u.User_Status as userStatus,
(
	select COUNT(distinct [key]) from
	(
		select [key]
		from Learner_Activity_Analytics 
		inner join #tblActivityIds
		on #tblActivityIds.Activity_ID = Learner_Activity_Analytics.Activity_Id
		CROSS APPLY 
		(
			select
			[key]
			from
			OPENJSON(Meta_data)
			where CAST(value AS BIGINT) > 0
		)
		as pageViews
		where Learner_Activity_Analytics.Activity_Id = actUsers.Activity_Id and Learner_Activity_Analytics.User_Id = u.User_Id and Meta_data is not null and Meta_data <> '' and ISJSON(Meta_data) > 0
	)a
) as viewedPageCount,
(
	select max(End_Time)
	from Learner_Activity_Analytics 
	where Activity_Id = actUsers.Activity_Id and User_Id = u.User_Id 
) as endDate,
lac.Completed_On as completedOn,
mam.Mapping_Meta_Data as mappingMetaData,
actUsers.Activity_Id as activityId
from #tblActivityUsers actUsers
JOIN Module_Activities_Mapping mam on actUsers.Activity_Id = mam.Activity_ID
LEFT JOIN Learner_Activity_Completion lac on actUsers.Activity_Id = lac.Activity_Id AND actUsers.User_Id = lac.User_Id
JOIN #tblUserDetails u on actUsers.User_Id = u.User_Id
JOIN #tblActivityIds on actUsers.Activity_Id = #tblActivityIds.Activity_ID		
group by u.User_Id,u.User_Status,mam.Mapping_Meta_Data,actUsers.Activity_Id,lac.Completed_On



SET @totalUserCount = (Select count(*) from #analyticDetails)

IF(@rowCount > 0)
BEGIN
SET @Query =
N'
Select 
userId,
users.User_Name as userName,
users.First_Name as firstName,
users.Display_Name as userFullName,
users.Last_Name as lastName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
inner join users on u.user_Id = users.User_Id
'+
IIF('true' = @ColumnEncrytpionEnabled,' ORDER BY users.UPDATED_ON',' ORDER BY Display_Name')
+'
OFFSET '+ (cast(@offset as varchar(10))) +
' Rows FETCH NEXT '+ (cast(@rowCount as varchar(10))) +' ROWS ONLY'

EXEC(@Query)

END
ELSE
BEGIN
SET @Query =
N'
Select 
userId,
users.User_Name as userName,
users.First_Name as firstName,
users.Display_Name as userFullName,
users.Last_Name as lastName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
inner join users on u.user_Id = users.User_Id'

EXEC(@Query)
END
END
GO
---- End of Script 2


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:		Arun J
-- Create date: 27th April 2020
-- Description:	Returns all the upcoming live and classroom modules for a given user id
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GetUpcomingModuleIdsForUser] 
	-- Add the parameters for the stored procedure here
	@userId int
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	--DROP TABLE IF EXISTS #tblPresentedBatchIds
	CREATE TABLE #tblPresentedBatchIds
	(
		BatchId INT	
	);
	with cteJsonValues as
	(
		SELECT User_id, CAST(JSON_VALUE(Audience_Metadata, '$.batchId') AS INT) AS BatchId
		FROM Module_Audiences
		WHERE ISJSON(Audience_Metadata) = 1
		Union 
		SELECT User_Id, CAST(JSON_VALUE(value, '$.batchId') AS INT) AS BatchId from Module_Audiences
		CROSS APPLY OPENJSON(Audience_Metadata, '$.additionalBatches')
		WHERE ISJSON(Audience_Metadata) = 1 AND ISJSON(value) = 1

	)
	INSERT INTO #tblPresentedBatchIds(BatchId)
	 select BatchId from cteJsonValues
     where BatchId IS NOT NULL and User_id = @userId;

	select m.Module_ID 
	from Modules m
	where 
	m.Allow_Self_Enrollment = 1
	and m.Module_Author != @userId
	and (
		(
			m.Module_Type = 4 --classroom
			and m.Module_State in (2, 4)
			and exists (
				select 1 from
				Module_Batches mb
				where mb.Module_Id = m.Module_ID
				and mb.Batch_Status in (2, 4) --exclude completed
				and mb.Batch_Status != 1 --exclude draft
				and ISJSON(ISNULL(mb.Batch_MetaData, '')) = 1
				and (
					(
						CAST(JSON_VALUE(mb.Batch_MetaData,'$.isNominationBatch') AS BIT) = 1
						and mb.Batch_Start_Date > GETUTCDATE()
					)
					or
					(
						CAST(JSON_VALUE(mb.Batch_MetaData,'$.isNominationBatch') AS BIT) = 0
						and JSON_VALUE(mb.Batch_MetaData, '$.registrationClosingDate') > GETUTCDATE()
					)
				)
				and NOT EXISTS (
					select 1 
					from #tblPresentedBatchIds t 
					where t.BatchId = mb.batch_id
				)

			)
		)
		or
		(
			m.Module_Type = 2 -- live module
			and m.Module_Metadata is not null
			and ISJSON(m.Module_Metadata) = 1
			and ISDATE(JSON_VALUE(m.Module_Metadata, '$.scheduledDate')) = 1
			and JSON_VALUE(m.Module_Metadata, '$.scheduledDate') > GETUTCDATE()
			and NOT EXISTS (
				select 1 from
				Module_Audiences
				where m.Module_ID = Module_ID 
				and User_Id = @userId
			)
		)
	) 
 
END
GO


---- End of Script 3


CREATE OR ALTER FUNCTION [dbo].[GetTimeSpentQuery](@inputJson NVARCHAR(MAX))  
RETURNS NVARCHAR(MAX)  
AS  
BEGIN  
  

-- @fetchType 1 = Pagination Details, 2 = Results  
DECLARE @fetchType INT   
DECLARE @moduleType INT 
DECLARE @activityType INT   
DECLARE @provider INT   
DECLARE @offset INT   
DECLARE @fetchCount INT 
DECLARE @orderBy NVARCHAR(50)   
DECLARE @orderByType NVARCHAR(50)  
DECLARE @fromTimePeriod DATETIME  
DECLARE @toTimePeriod DATETIME   
DECLARE @whereQuery nvarchar(max)  
DECLARE @isReport bit 
DECLARE @includeTotalCount bit 
DECLARE @timezoneOffsetInMins int  
DECLARE @isudFilter int   
DECLARE @hasUserFilter int  

SET @fetchType = JSON_VALUE(@inputJson, '$.fetchType')
SET @moduleType = JSON_VALUE(@inputJson, '$.moduleType')
SET @activityType = JSON_VALUE(@inputJson, '$.activityType')
SET @provider = JSON_VALUE(@inputJson, '$.provider')
SET @offset = JSON_VALUE(@inputJson, '$.offset')
SET @fetchCount = JSON_VALUE(@inputJson, '$.fetchCount')
SET @orderBy = JSON_VALUE(@inputJson, '$.orderBy')
SET @orderByType = JSON_VALUE(@inputJson, '$.orderByType')
SET @fromTimePeriod = JSON_VALUE(@inputJson, '$.fromTimePeriod')
SET @toTimePeriod = JSON_VALUE(@inputJson, '$.toTimePeriod')
SET @whereQuery = JSON_VALUE(@inputJson, '$.whereQuery')
SET @isReport = JSON_VALUE(@inputJson, '$.isReport')
SET @includeTotalCount = JSON_VALUE(@inputJson, '$.includeTotalCount')
SET @timezoneOffsetInMins = JSON_VALUE(@inputJson, '$.timezoneOffsetInMins')
SET @isudFilter = JSON_VALUE(@inputJson, '$.isudfFilter')
SET @hasUserFilter = JSON_VALUE(@inputJson, '$.hasUserFilter')

DECLARE @spSelectColumns NVARCHAR(MAX)  
DECLARE @spQuery NVARCHAR(MAX) 
DECLARE @iltQuery NVARCHAR(MAX)   
DECLARE @iltPrePostQuery NVARCHAR(MAX)   
DECLARE @moocQuery NVARCHAR(MAX)   
DECLARE @artifactQuery  NVARCHAR(MAX)  
DECLARE @liveQuery NVARCHAR(MAX)
DECLARE @userIdsFilterQuery nvarchar(max) 
declare @ManagerHeaderColumnName AS nvarchar(max);
declare @ManagerHeaderColumnUserName AS nvarchar(max);

SET @userIdsFilterQuery  = '';
SET @spQuery = ''  
SET @iltQuery = ''
SET @iltPrePostQuery = ''
SET @moocQuery = '' 
SET @artifactQuery = ''
SET @liveQuery = ''

DECLARE @Query NVARCHAR(MAX)  
DECLARE @udfSummaryColumnName NVARCHAR(MAX)  
DECLARE @udfSummaryFields NVARCHAR(MAX)  
DECLARE @isUdfOrderBy BIT   
DECLARE @managerColumnName nvarchar(max)  
DECLARE @managerColumnUserName nvarchar(max)  
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','')   
    + columnName  
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'MAX(Field_Value_' + cast(Field_ID as varchar(10)) else 'MAX(List_Item_Value_' + cast(Field_ID as varchar(10)) end + ') as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name
) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  


SELECT @udfSummaryFields = ISNULL(@udfSummaryFields + ',','')   
    + columnName  
FROM (SELECT Field_Id, IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF EXISTS(select value from string_split(@udfSummaryFields,',') where value = @orderBy)  
SET @isUdfOrderBy = 1  

IF @isReport = 1  
BEGIN  
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
			FROM   (SELECT '(select Display_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
					FROM   Manager_Type_Definitions) AS columnNames;
SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
			FROM   (SELECT '(select User_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
					FROM   Manager_Type_Definitions) AS columnNames;
END  
  
declare @moduleTerminology VARCHAR(300) 
declare @artifactTerminology VARCHAR(300)
declare @spTerminology VARCHAR(300)
declare @iltTerminology VARCHAR(300)    
declare @moocTerminology VARCHAR(300) 
declare @liveTerminology VARCHAR(300)
declare @batchTerminology VARCHAR(300) 

SET @moduleTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')  
SET @artifactTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')  
SET @spTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')  
SET @iltTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')    
SET @moocTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
SET @liveTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_live_module' and Language = 'en')  
SET @batchTerminology = 'Batch' 

  
declare @activityTypeHeaderAlias VARCHAR(300) 
declare @activityNameHeaderAlias VARCHAR(300)
declare @providerHeaderAlias VARCHAR(300) 
declare @moduleTypeHeaderAlias VARCHAR(300) 
declare @moduleNameHeaderAlias VARCHAR(300)
declare @activityStatusHeaderAlias VARCHAR(300) 
declare @durationHeaderAlias VARCHAR(300) 
declare @enrolledOnHeaderAlias VARCHAR(300) 
declare @completedOnHeaderAlias VARCHAR(300) 
declare @languageHeaderAlias VARCHAR(300)
declare @userIdAlias VARCHAR(300)
declare @userNameAlias VARCHAR(300) 
declare @emailAlias VARCHAR(300) 
declare @userStatusAlias VARCHAR(300) 
declare @versionNumberAlias VARCHAR(300)

SET @activityTypeHeaderAlias = iif(@isReport = 1, '[Activity Type]', 'activityType')  
SET @activityNameHeaderAlias = iif(@isReport = 1, '[Activity Name]', 'activityName')  
SET @providerHeaderAlias = iif(@isReport = 1, '[Provider]', 'provider')  
SET @moduleTypeHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')  
SET @moduleNameHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')  
SET @activityStatusHeaderAlias = iif(@isReport = 1, '[Activity Status]', 'activityStatus')  
SET @durationHeaderAlias = iif(@isReport = 1, '[Duration (mins)]', 'duration')  
SET @enrolledOnHeaderAlias = iif(@isReport = 1, '[Enrolled On]', 'enrolledOn')  
SET @completedOnHeaderAlias = iif(@isReport = 1, '[Completed On]', 'completedOn')  
SET @languageHeaderAlias = iif(@isReport = 1, '[Language]', 'language')  
SET @userIdAlias = iif(@isReport = 1, '[User ID]', 'userId')  
SET @userNameAlias = iif(@isReport = 1, '[User Name]', 'userName')  
SET @emailAlias = iif(@isReport = 1, '[Email]', 'email')  
SET @userStatusAlias = iif(@isReport = 1, '[User Status]', 'userStatus')  
SET @versionNumberAlias = iif(@isReport = 1, '[Version]', 'versionNumber')


DECLARE @isArtifactAvailable bit 
SET @isArtifactAvailable  = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);  

DECLARE @isVersionEnabled BIT = (SELECT 
                                    CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.versionConfig.isVersionEnabled'),0) AS BIT) 
                                FROM Application_Settings 
                                where Setting_Id= 44)

DECLARE @versionNumberColumnClause NVARCHAR(MAX);
SET @versionNumberColumnClause = N'
									CASE 
										WHEN ISJSON(Modules.Module_Metadata) > 0 AND CAST(JSON_VALUE(Modules.Module_Metadata, ''$.versionSetting.isVersionEnabled'') AS BIT) = 1 
											THEN CONCAT(ISNULL(Modules.Version_Number, ''1''), ''.0'')
										ELSE  ''-'' 
									END
								'

declare @userDetailsColumns nvarchar(max)
declare @dummySelectQuery nvarchar(max) 
SET @userDetailsColumns = '' ;
SET @dummySelectQuery = '' ;


set @userDetailsColumns = N'
		null ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		null  ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		null ' + iif(@isReport = 1, '[Email]', 'email') + ',
		null  ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
'

set @dummySelectQuery = N' 
	select top 0 
		' + @userDetailsColumns + '
		' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
		' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
		null ' + @languageHeaderAlias + ',
		null ' + @moduleNameHeaderAlias 
        + IIF(@isVersionEnabled = 1,', null ' + @versionNumberAlias,'') + ',
		null ' + @moduleTypeHeaderAlias + ',
		null ' + @providerHeaderAlias +',
		null ' + @activityTypeHeaderAlias + ',
		null ' + @activityNameHeaderAlias + ',
		null ' + @activityStatusHeaderAlias + ',
		null ' + @durationHeaderAlias + ',
		null timeSpent,
		null ' + @enrolledOnHeaderAlias + ',
		null ' + @completedOnHeaderAlias + '
		' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
	from Users
	LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
'

IF isnull(@moduleType, 1) = 1  
BEGIN  
    SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'cast(Activities.Activity_Id as nvarchar(100)) as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'1 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,','+ @versionNumberColumnClause + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @spTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',case   
        when Document_Activity_Details.Activity_Id is not null then  
            ''Go1 Activity''  
        else Constants_Activity_Types.Type_Name   
        end as ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1   
    then ''Completed''  
    else ''In Progress''  
    end as ' + @activityStatusHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
            2 * MAX(Activities.Estimated_Duration)
        )
    ) / 60.0 as decimal(18,2)) timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        2 * MAX(Activities.Estimated_Duration)  
    ) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
            2 * MAX(Activities.Estimated_Duration)
        )
    ) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @spQuery = N'               
    select  
        ' + @spSelectColumns + '  
    from   
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 1') + '  
    inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
    inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
    inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
    ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
    ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
        on Constants_Language.Disprz_Language_Code in (  
            iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
            iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
        )','') + '  
    ' + IIF(@orderBy = 'activityType' or @activityType is not null or @fetchType = 2,'left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id  
        and Document_Activity_Details.file_extn=''zip''  
        and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1','') + '  
    ' + IIF(@orderBy = 'provider' or @provider is not null or @fetchType = 2,'left join MOOC_PARTNERS on IIF(Modules.Module_Metadata = '''',0,cast(JSON_VALUE(Modules.Module_Metadata,''$.moduleCourseType'') as int)) = Partner_Id','') + '  
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
            select min(start_time) start_time, activity_id, user_id   
            from Learner_Activity_Analytics innerActAnalytics  
            where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
            group by activity_id, user_id   
        ) Activity_Audiences ','') + '  
  
    where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
    and (Activities.Activity_Type_ID in (11, 6) OR Learner_Activity_Analytics.Meta_Data <> '''')
    and Modules.Module_Type=1  
    ' + iif(  
            @activityType is not null,   
            iif(  
                @activityType = 100,   
                ' and Document_Activity_Details.Activity_Id is not null '  
                , ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)))   
        , '') + '  
    ' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '  
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Learner_Activity_Analytics.User_Id,  
        Activities.Activity_ID  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
        ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Document_Activity_Details.Activity_Id','') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name','') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number, Modules.Module_Metadata','') + '            
    ' 
END  

IF isnull(@moduleType, 2) = 2 and @activityType is null and @provider is null
BEGIN
SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'null as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'null as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-''  ' + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @liveTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null as ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',null as ' + @activityStatusHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Module_Est_Time as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',Cumulative_Time_Spent timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(Cumulative_Time_Spent as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',
		cast(cast(Cumulative_Time_Spent as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
	'

	SET @liveQuery = N'
	select  
        ' + @spSelectColumns + '  
    from  
	' + IIF(@fetchType = 1,'Module_Audiences', '#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id ') + '
	INNER JOIN Modules ON Modules.Module_Id = Module_Audiences.Module_Id AND Modules.Module_Type = 2
	' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
	WHERE Module_Audiences.Is_Complete = 1
	AND Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '
	GROUP BY
	Module_Audiences.User_Id
	' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
	' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '
	' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
	' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Module_Name','') + '
	' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',Module_Type','') + '
	' + IIF(@orderBy = 'duration' or @fetchType = 2,',Module_Est_Time','') + '
	' + IIF(@orderBy = 'timeSpent' or @fetchType = 2,',Cumulative_Time_Spent','') + '
	' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Module_Audiences.Published_On','') + '
	' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Module_Audiences.Completed_On','') + '
    ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '
	'
END
 
IF isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null  
BEGIN  
set @iltQuery = N'  
select 
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Modules.Module_Id  as nvarchar(100))as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'4 as Entity_Type','') + '  
  
		' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  + '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
		' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-''  ' + @versionNumberAlias,'') + '
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',''' + @batchTerminology + ''' ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Module_Batches.Batch_Name ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when ((Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0) OR Attendance_Status = ''present'')  
            then ''Completed''  
            when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)  
            then ''In Progress''  
            else  
            ''Not Started''  
            end as ' + @activityStatusHeaderAlias,'') + '  
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',
				#tblBatchesDurationAndTimeSpent.Duration as ' + @durationHeaderAlias,'') + '  
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',
                CAST(#tblBatchesDurationAndTimeSpent.Time_Spent AS decimal(18, 2)) AS timeSpent', '') + '
        ' + IIF((@orderBy = 'timeSpent' OR @fetchType = 2) AND ISNULL(@isReport, 0) = 1, ',
                CAST(#tblBatchesDurationAndTimeSpent.Time_Spent AS NVARCHAR(150)) AS [Time Spent (mins)]','') + '
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(#tblClassroomBatches.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(#tblClassroomBatches.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '    
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    FROM   
    ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 4') + '  
          
    INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID  
    INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID   
    INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id  
	' + IIF(@fetchType = 2, 'INNER JOIN #tblBatchesDurationAndTimeSpent ON #tblBatchesDurationAndTimeSpent.Module_Id = Module_Audiences.Module_Id AND #tblBatchesDurationAndTimeSpent.User_Id = Module_Audiences.User_Id AND #tblBatchesDurationAndTimeSpent.Batch_Id = Module_Batches.Batch_Id', '') + '
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    WHERE Modules.Module_Type = 4  AND (Batch_Status = 3)
    AND Module_Audiences.Audience_Metadata IS NOT NULL and Module_Audiences.Audience_Metadata <> ''''
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
		Module_Batches.Batch_Id,
        Modules.Module_Id,   
        Modules.Module_Name,   
        Module_Audiences.User_Id,   
        Module_Batches.Batch_Name,  
        Modules.Module_Est_Time,  
        Module_Audiences.Is_Complete,  
		#tblClassroomBatches.Attendance_status,
        Module_Audiences.Completion_Percentage,  
        #tblClassroomBatches.Enrolled_On, 
        #tblClassroomBatches.Completed_On, 
        Module_Audiences.Completed_On,
		Module_Audiences.Updated_On,
		Batch_Start_Date, Batch_End_Date
		' + IIF(@fetchType=2, ',#tblBatchesDurationAndTimeSpent.Duration, #tblBatchesDurationAndTimeSpent.Time_Spent', '') + '
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '
'  
END 

if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
BEGIN  
    SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'cast(Learner_Activity_Analytics.Activity_Id  as nvarchar(100)) as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'40 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-''  ' + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1 
				then ''Completed''
				else ''In Progress''
				end as ' + @activityStatusHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(
					sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
					IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                        JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                        2 * MAX(Activities.Estimated_Duration)
                    )
				) / 60.0 as decimal(18,2)) timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
				sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
				2 * MAX(Activities.Estimated_Duration)  
			) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
				sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
				IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                    JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                    2 * MAX(Activities.Estimated_Duration)
                )
			) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @iltPrePostQuery = N'  
              
    select  
        ' + @spSelectColumns + '  
    from   
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 40') + '  
    inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
    inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
    inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
    ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
    ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
        on Constants_Language.Disprz_Language_Code in (  
            iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
            iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
        )','') + '
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
            select min(start_time) start_time, activity_id, user_id   
            from Learner_Activity_Analytics innerActAnalytics  
            where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
            group by activity_id, user_id   
        ) Activity_Audiences ','') + '  
  
    where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
    and Modules.Module_Type=4  
    ' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)), '') + '   
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Learner_Activity_Analytics.User_Id,  
        Learner_Activity_Analytics.Activity_Id 
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
        ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
        '  + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '
'  
END   

if isnull(@moduleType, 3) = 3 and @activityType is null
BEGIN  
    SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'cast(Modules.Module_Id as nvarchar(100)) as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'3 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '		
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-'' ' + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @moocTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
				then ''Completed''
				when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
				then ''In Progress''
				else
				''Not Started''
				end as ' + @activityStatusHeaderAlias,'') + '   
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Modules.Module_Est_Time as decimal(18,2)) ' + @durationHeaderAlias,'') + '  
		' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end as decimal(18,2)) as timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @moocQuery = N'               
    select  
        ' + @spSelectColumns + '  
    from   
        ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 3') + ' 
		INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID 
		inner join MOOC_Course_Catalog on MOOC_Course_Catalog.MOOC_Course_ID = Modules.Module_LessonId
		inner join MOOC_PARTNERS on MOOC_PARTNERS.Partner_Id = MOOC_Course_Catalog.Partner_Id        
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
	' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
        on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    WHERE Modules.Module_Type = 3
    AND COALESCE(Module_Audiences.Completed_On, Module_Audiences.Updated_On) >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
    AND COALESCE(Module_Audiences.Completed_On, Module_Audiences.Updated_On) <= ''' + cast(@toTimePeriod as varchar(100)) + ''' 
	' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Modules.Module_Id,   
        Modules.Module_Name,   
        Module_Audiences.User_Id,   
		Module_Audiences.Cumulative_Time_Spent,
        Modules.Module_Est_Time,  
        Module_Audiences.Is_Complete,  
        Module_Audiences.Completion_Percentage,  
        Module_Audiences.Published_On,  
        Module_Audiences.Completed_On,
		MOOC_PARTNERS.Partner_Name
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  			 
		' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  			
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '                    
    ' 
END  

if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1 and isnull(@provider, 60000) between 60000 and 69999
BEGIN 
SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'Artifacts.Artifact_Id as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'5 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') + '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English''' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Artifacts.Artifact_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-'' ' + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @artifactTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',concat(Constants_Artifact_Providers.Provider_Name, '' - '', Constants_Artifact_Providers.Provider_Type)  ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Artifact_Audiences.Is_Complete = 1
				then ''Completed''
				else ''In Progress'' end as ' + @activityStatusHeaderAlias,'') + '   
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Artifacts.Estimated_Duration_Seconds/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
		' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(
					dbo.MinOfTwo(
						sum(Learner_Artifact_Analytics.Time_Spent), 
						1.5 * max(Artifacts.Estimated_Duration_Seconds)
					) / 60.0 
				as decimal(18,2)) as timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(
					dbo.MinOfTwo(
						sum(Learner_Artifact_Analytics.Time_Spent), 
						1.5 * max(Artifacts.Estimated_Duration_Seconds)
					) / 60.0 
				as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(
					dbo.MinOfTwo(
						sum(Learner_Artifact_Analytics.Time_Spent), 
						1.5 * max(Artifacts.Estimated_Duration_Seconds)
					) / 60.0 
				as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + ' 
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '   
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @artifactQuery = N'               
        select  
        ' + @spSelectColumns + '  
    from   
        ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics','#tblEntities INNER JOIN Learner_Artifact_Analytics
		on  #tblEntities.User_Id = Learner_Artifact_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Artifact_Analytics.Artifact_Id and Entity_Type = 5') + ' 
			INNER JOIN Artifacts ON Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
			INNER JOIN Artifact_Audiences on Artifact_Audiences.User_Id = Learner_Artifact_Analytics.User_Id and Artifact_Audiences.Artifact_Id = Learner_Artifact_Analytics.Artifact_Id
			LEFT JOIN Constants_Artifact_Providers 
				on Artifacts.Artifact_Provider = Constants_Artifact_Providers.Provider_Code
				and Artifacts.Artifact_Provider_Type = Constants_Artifact_Providers.Provider_Type   
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Artifact_Analytics.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + ' 		
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  		
    WHERE  Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
	' + iif(@provider is not null, ' and Constants_Artifact_Providers.Provider_Id = ' + cast(@provider as varchar(100)), '') + '
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Artifacts.Artifact_Id, 
		Artifacts.Artifact_Name, 
		Learner_Artifact_Analytics.User_Id, 
		Artifacts.Estimated_Duration_Seconds,
		Artifact_Audiences.Is_Complete,
		Artifact_Audiences.Enrolled_On,
		Artifact_Audiences.Completed_On,
		Constants_Artifact_Providers.Provider_Type,
		Constants_Artifact_Providers.Provider_Name
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
    ' 
END  

DECLARE @subQuery NVARCHAR(MAX)
SET @subQuery = ''  
IF @spQuery <> ''  
SET @subQuery = @spQuery  

IF @liveQuery <> ''
BEGIN
IF @subQuery <> ''
	SET @subQuery = @subQuery + ' UNION ALL ' + @liveQuery
ELSE
	SET @subQuery = @liveQuery
END
  
IF @iltQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' + @iltQuery  
ELSE  
    SET @subQuery = @iltQuery  
END  

IF @iltPrePostQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' +  @iltPrePostQuery 
ELSE  
    SET @subQuery = @iltPrePostQuery  
END

IF @moocQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' +  @moocQuery 
ELSE  
    SET @subQuery = @moocQuery  
END

IF @artifactQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' +  @artifactQuery 
ELSE  
    SET @subQuery = @artifactQuery  
END

IF(@subQuery <> '')
BEGIN
IF @fetchType = 1  
BEGIN     
	SET @Query = N'  
	insert into #tblEntities  
	select DISTINCT TotalCount,User_Id,Entity_Id,Entity_Type from  
	(  
		select ' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount', 'null as TotalCount') + ',User_Id,Entity_Id,Entity_Type from  
		(  
		' + @subQuery + '  
		)a ' 
		+
		iif(@isReport = 1,
			' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias)+',Entity_Type,Entity_Id ','order by [' + @orderBy + '],Entity_Type,Entity_Id ') + ISNULL(@orderByType,'asc ') + '  
		' + IIF(@fetchType = 1,'OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS ','') + '  
		' + IIF(@fetchType = 1,'FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY','') + '  
	)a 	
	'  
END  
ELSE
BEGIN
	SET @Query = @subQuery + iif(@isReport = 1,
			' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias),'order by [' + @orderBy + '] ') + ISNULL(@orderByType,'asc ')   
END  
END
ELSE IF(@fetchType = 2)
BEGIN  
SET @Query = @dummySelectQuery
END
  
RETURN @Query  
  
END
GO
---- End of Script 4


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
(
   @udfFilterJson NVARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userStatus INT,
	@moduleType INT,
	@activityType INT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@searchText NVARCHAR(150),
	@timezoneOffsetInMins INT,
	@provider INT,
	@isReport BIT,
	@includeTotalCount BIT,     
	@userNameForEncryption NVARCHAR(150)=null,
    @emailForEncryption NVARCHAR(150)=null,
	@searchStringForEncryption NVARCHAR(150)=null,
	@userIds NVARCHAR(MAX) = NULL
)
AS

BEGIN
IF @isReport = 1
BEGIN
    SET @offset = null
    SET @fetchCount = null
    SET @includeTotalCount = null
	SET @orderBy = null
END

SET @searchText =  REPLACE(@searchText,'''','''''')
SET @firstName =  REPLACE(@firstName,'''','''''')
SET @lastName =  REPLACE(@lastName,'''','''''')
SET @userName =  REPLACE(@userName,'''','''''')
SET @email =  REPLACE(@email,'''','''''')



set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

declare @subAdminFilter nvarchar(max)
declare @whereQuery nvarchar(max) 
declare @query nvarchar(max)

DECLARE @Gmeet INT = 50005

SET @subAdminFilter = '';
SET @whereQuery = '';
SET @query = '';

declare @managerColumnName AS nvarchar(max);
declare @managerColumnUserName AS nvarchar(max);
declare @managerTableColumns AS nvarchar(max);
DECLARE @userIdsFilter nvarchar(max) 
SET @userIdsFilter  = '';
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)


SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1


drop table if exists #tblFilterUserIds

CREATE TABLE #tblFilterUserIds
(
    User_Id int
)
-- default order by field

SET  @orderBy = ISNULL(@orderBy,'userName')

IF(1 = ISNULL(@ColumnEncrytpionEnabled,0))
BEGIN
	IF(@orderBy IN ('userId','userName','email','firstname','lastname'))
	BEGIN
	  SET @orderBy = 'enrolledon'
	END
END

DECLARE @includeUDFFilter INT
DECLARE @hasUserFilter INT 

SET @includeUDFFilter  = 0
SET @hasUserFilter  = 0

-- Sub Admin Filter
set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
(select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ') 
        from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
            from Admin_User_Data_Access_Restrictions 
            where Admin_user_id = @adminUserId
            group by admin_user_id, field_id
        ) as tmp)
, '');

--userId filter   
    IF (@userIds is not null and ISJSON(@userIds) = 1)
        begin
			set @userIds = REPLACE(REPLACE(@userIds,']',')'),'[','(')
			set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Id in ' + @userIds + ''
        end

-- udf filter
IF @udfFilterJson is not null
begin
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
    (
        select
            string_agg(
                case when fieldValue is null  
                then  
                    'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '  
                else  
                    'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'   
                end,
                ' and '
            )
        from OPENJSON(@udfFilterJson)  
        WITH   
        (     
            fieldId   NVARCHAR(20)   '$.fieldId',    
            fieldValue  NVARCHAR(300)  '$.fieldValue'  
        )as udfFilter 
    )
    , '')
end

if(CHARINDEX('udf_summary',@whereQuery) > 0)
	SET @includeUDFFilter = 1

IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	IF @userNameForEncryption IS NOT NULL OR @emailForEncryption IS NOT NULL OR @searchStringForEncryption IS NOT NULL
	BEGIN
		SET @hasUserFilter =  1
		insert into #tblFilterUserIds
			exec FilterUserIdsForEncryptedDB null,null,null,null,null,null,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,@userIds
		SELECT @userIdsFilter = STRING_AGG(User_Id,',') FROM #tblFilterUserIds		
		SET @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Id IN ('+@userIdsFilter+')'
	END
END
ELSE
BEGIN
    -- first name filter
    if ISNULL(@firstName, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
		    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''
	END

    -- last name filter
    if ISNULL(@lastName, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
	     set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''
	END
    -- user name filter
    if ISNULL(@userName, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
		   set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''
	END
    -- email filter
    if ISNULL(@email, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
		   set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''
	END
	if ISNULL(@searchText, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
			set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
			(
				Users.First_Name like ''%' + @searchText + '%''
				or Users.Last_Name like ''%' + @searchText + '%''
				or Users.User_Name like ''%' + @searchText + '%''
				or Users.Email like ''%' + @searchText + '%''
			)
			'
	END
END
 
-- user status filter
if ISNULL(@userStatus, '') <> ''
BEGIN
	SET @hasUserFilter =  1
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
END

-- fetching manager info when @isReport = 1 and is only enabled for report's export functionality

if @isReport = 1
BEGIN
SELECT @managerColumnName = ISNULL(@managerColumnName + ',','') 
        + QUOTENAME(Manager_Type_Name)
FROM (SELECT 
DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

SELECT @managerColumnUserName= ISNULL(@managerColumnUserName + ',','') 
        + QUOTENAME(Manager_Type_Name)
FROM (SELECT 
DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

SELECT @managerTableColumns= ISNULL(@managerTableColumns + ',','') 
        + columnName 
FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
Manager_Type_Id FROM Manager_Type_Definitions)
AS columnNames

SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
        + columnUserId 
FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
FROM Manager_Type_Definitions)
AS columnUserIds

    drop table if exists #tblUserManagerMapping

    Create TABLE #tblUserManagerMapping
    (
        User_Id INT
    )

    SET @Query = 'ALTER TABLE #tblUserManagerMapping ADD ' + @managerTableColumns
EXEC(@Query)

SET @Query =
N'
    insert into #tblUserManagerMapping
    Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
    (select * from
    (
        select 
        Users.User_Id,
        Manager_Type_Name as Manager_Type_Name,     
        User_Managers.Manager_Id as Manager_Id
        from Users
        left join User_Managers on Users.User_Id = User_Managers.User_Id
        left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
    ) as sourcetable
    PIVOT 
    (
        MAX(Manager_Id) FOR Manager_Type_Name in (' + @managerColumnName + ')
    ) as PivotTable) as p1
    JOIN
    (select * from
    (
        select 
        Users.User_Id,
        case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
        User_Managers.Manager_Id as Manager_User_Id
        from Users
        left join User_Managers on Users.User_Id = User_Managers.User_Id
        left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
    ) as sourcetable
    PIVOT 
    (
        MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
    ) as PivotTable) as p2
    ON p1.User_Id = p2.User_Id
'
EXEC(@Query)
END


DROP TABLE IF EXISTS #tblEntities
DROP TABLE IF EXISTS #tblBatchesDurationAndTimeSpent
DROP TABLE IF EXISTS #tblClassroomBatches
DROP TABLE IF EXISTS #tblRevelantBatches

CREATE TABLE #tblEntities
(
    TotalCount INT,
    User_Id INT,
    Entity_Id  NVARCHAR(MAX),
    Entity_Type INT
)

CREATE TABLE #tblBatchesDurationAndTimeSpent
(
    Module_Id NVARCHAR(MAX),
	Batch_Id INT,
    User_Id INT,
    Duration INT,
    Time_Spent  NVARCHAR(150)
)

CREATE TABLE #tblClassroomBatches
(
	Module_ID INT,
	User_Id INT,
	Batch_Id INT,
	Attendance_Status NVARCHAR(MAX),
	Enrolled_On DATETIME,
    Completed_On DATETIME
)

CREATE TABLE #tblRevelantBatches
(
	Module_ID INT,
	Batch_Id INT
)

IF ISNULL(@moduleType,4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
BEGIN
SET @Query = N'INSERT INTO #tblRevelantBatches
	Select
	Module_Id,
	Batch_Id
	FROM Module_Batches
	WHERE Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	AND Module_Batches.Batch_Start_Date <=  ''' + cast(@toTimePeriod as varchar(100)) + '''
'
EXEC(@Query)


INSERT INTO #tblClassroomBatches
select ma.Module_Id,
ma.User_Id,
mb.Batch_Id,
CASE  
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.attendance') = 0 then 'present'
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 0
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND
EXISTS
(
select  
attendance
from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog'))
with  
(
attendance int '$.attendance'
)
where attendance = 0
)

THEN 'present'
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 1  
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND
(
0
=
ALL
(
select  
attendance
from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog'))
with  
(
attendance int '$.attendance'
)
)
)
THEN 'present' ELSE 'absent' end as Attendance_status,
mb.Batch_Start_Date as EnrolledOn,
mb.Batch_End_Date as CompletedOn

from  
(

select  
module_audiences.Module_ID,
User_Id,
Completion_Due_Date,
Published_On,
Is_complete,
Completed_On,
Updated_On,
Is_Replay_Accessible,
Participant_Duration,
(
select attendance,comments,sessionParticipationLog,participation.batchId  for json path,WITHOUT_ARRAY_WRAPPER
) as Participation_Log,
(
select enrollmentType,participantMode,audMeta.batchId,webhookResponse  for json path,WITHOUT_ARRAY_WRAPPER
) as Audience_Metadata,
Completion_Percentage,
Cumulative_Time_Spent,
Enrollment_Type
from module_audiences
--INNER JOIN #tblRevelantBatches on module_audiences.Module_Id = #tblRevelantBatches.Module_Id
cross apply
(
select JSON_VALUE(Participation_Log,'$.attendance') as attendance,JSON_VALUE(Participation_Log,'$.comments') as comments,JSON_Query(Participation_Log,'$.sessionParticipationLog') as sessionParticipationLog,JSON_VALUE(Participation_Log,'$.batchId') as batchId
union  
select  
attendance,comments,sessionParticipationLog,batchId
from OPENJSON(Participation_Log,'$.additionalParticipationLogs')
with
(
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,  
batchId int '$.batchId'
)
)as participation
cross apply
(
select JSON_MODIFY(Audience_Metadata,'$.webhookResponse',SUBSTRING(JSON_VALUE(Audience_Metadata,'$.webhookResponse'),1,3))  as audienceMetaData
) audienceMeta
cross apply
(
select
JSON_VALUE(audienceMetaData,'$.enrollmentType') as enrollmentType,
JSON_VALUE(audienceMetaData,'$.participantMode') as participantMode,
JSON_VALUE(audienceMetaData,'$.batchId') as batchId,
(
select value from openjson(audienceMetaData) where [key] = 'webhookResponse'
)  as webhookResponse
union  
select  
enrollmentType,participantMode,batchId,SUBSTRING(webhookResponse,1,3)
from OPENJSON(audienceMetaData,'$.additionalBatches')
with
(
enrollmentType int '$.enrollmentType',
participantMode int '$.participantMode',
batchId int '$.batchId',
webhookResponse NVARCHAR(MAX) '$.webhookResponse'
)
)as audMeta
where
module_audiences.module_id in
(
select modules.Module_ID from modules
INNER JOIN #tblRevelantBatches on modules.Module_Id = #tblRevelantBatches.Module_Id
where Module_Type = 4
)
and audMeta.batchId in
(
select batch_id from #tblRevelantBatches
)
and audMeta.batchId = participation.batchId
) as ma  

left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.batchId') as int) = mb.batch_id  

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID
END

DECLARE @inputJson NVARCHAR(MAX)

SET @inputJson = 
(
    SELECT
    1 as fetchType,
    @moduleType as moduleType,
    @activityType as activityType,
    @provider as [provider],
    @offset as offset,
    @fetchCount as fetchCount,
    @orderBy as orderBy,
    @orderByType as orderByType,
    @fromTimePeriod as fromTimePeriod,
    @toTimePeriod as toTimePeriod,
    @whereQuery as whereQuery,
    @isReport as isReport,
    @includeTotalCount as includeTotalCount,
    @timezoneOffsetInMins as timezoneOffsetInMins,
    @includeUDFFilter as isudfFilter,
    @hasUserFilter as hasUserFilter
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
)

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)

SET @inputJson = JSON_MODIFY(@inputJson, '$.fetchType', 2)

IF isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null
BEGIN
	SET @Query = N'
	INSERT INTO #tblBatchesDurationAndTimeSpent
	Select Module_Id,
    Batch_Id,
    User_Id,
    SUM(Duration),
    SUM(TimeSpent)
    FROM
    (
        Select #tblEntities.User_Id,
        #tblEntities.Entity_Id as Module_Id,
        Module_Batches.Batch_Id,
        (CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
                THEN CAST(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
                    THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
                    THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                ELSE 0
        END) AS Duration,
        CAST(SUM(CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
                THEN CAST(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
                        THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null AND Session_Start_Date is not null AND Live_Session_Provider_Type = 50005 AND ISJson(MP.Meta_Data) = 1 AND CAST(JSON_VALUE(MP.Meta_Data,''$.isBasicGmeet'') as bit) = 1
                        THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
                THEN CAST(JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'') AS decimal(18, 2))
            ELSE 0
        END) AS decimal(18, 2)) AS TimeSpent
        FROM #tblEntities
        INNER JOIN Modules ON Modules.Module_ID = #tblEntities.Entity_Id AND Entity_Type = 4
        INNER JOIN Module_Audiences ON Module_Audiences.Module_ID = #tblEntities.Entity_Id AND Module_Audiences.User_Id = #tblEntities.User_Id
        INNER JOIN Module_Batches on Module_Batches.Module_Id = #tblEntities.Entity_Id
        INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = #tblEntities.Entity_Id AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = #tblEntities.User_Id  
        LEFT JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id    
        LEFT JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
        LEFT JOIN MOOC_Partners MP on MP.Partner_Id = Live_Session_To_Entity_Mappings.Live_Session_Provider_Type
        LEFT JOIN Live_Session_To_Entity_Module_Audiences ON Live_Session_To_Entity_Module_Audiences.Entity_Id = Batch_Sessions.Module_SessionRecord_Id AND #tblEntities.User_Id = Live_Session_To_Entity_Module_Audiences.User_Id
         WHERE (Batch_Status = 3 OR Live_Session_To_Entity_Mappings.Entity_Id is null)
        AND Module_Audiences.Audience_Metadata IS NOT NULL and Module_Audiences.Audience_Metadata <> '''' 
        and Attendance_Status = ''present''
        GROUP BY
        #tblEntities.User_Id,
        #tblEntities.Entity_Id,
        Module_Batches.Batch_Id,
        Live_Session_To_Entity_Mappings.Entity_Id,
        Batch_Start_Date, Batch_End_Date,
        Session_Start_Date, Session_End_Date,
        Live_Session_To_Entity_Module_Audiences.Audience_Metadata,
        MP.Meta_Data,
        Live_Session_To_Entity_Mappings.Live_Session_Provider_Type
    )a
    GROUP BY User_Id, Module_Id, Batch_Id
	'
	EXEC(@Query)
END

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)
 
END
GO


---- End of Script 5


CREATE OR ALTER FUNCTION dbo.GetEstimatedDurationOFLearnerPresentedBatches (
    @userId INT,
    @moduleId INT = 0
)
RETURNS INT
AS
BEGIN
    DECLARE @totalTimeSpentInMins INT = 0;
    DECLARE @allSessionAttendanceImportant BIT = (
        SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) 
        FROM Application_Settings 
        WHERE Setting_Id = 44
    );
    DECLARE @classroomModuleType INT = 4;
    DECLARE @batchCompletedStatus INT = 3;

    DECLARE @FilteredResults TABLE (
        sessionId INT NULL,
        batchId INT
    );

    DECLARE @batchIds TABLE (
        batchId INT
    );

    WITH FilteredBatches AS (
        SELECT mb.batch_Id
        FROM Module_batches mb
        JOIN Module_Audiences ma ON ma.module_id = mb.Module_Id AND ma.User_Id = @userId
        WHERE mb.batch_status = @batchCompletedStatus
        AND (@moduleId = 0 OR mb.Module_Id = @moduleId)
    ),
    ParsedLogs AS (
        SELECT ma.participation_log
        FROM Modules m
        JOIN Module_Audiences ma ON m.Module_ID = ma.Module_ID AND m.Module_Type = @classroomModuleType
        WHERE ma.user_id = @userId
        AND ISJSON(ma.participation_log) = 1
        AND (@moduleId = 0 OR ma.Module_ID = @moduleId)
    ),
    TopLevelSessions AS (
        SELECT 
            JSON_VALUE(session.value, '$.sessionId') AS sessionId,
            JSON_VALUE(pl.participation_log, '$.batchId') AS batchId
        FROM ParsedLogs pl
        CROSS APPLY OPENJSON(pl.participation_log, '$.sessionParticipationLog') AS session
        JOIN FilteredBatches fb ON fb.batch_Id = JSON_VALUE(pl.participation_log, '$.batchId')
        WHERE CAST(JSON_VALUE(session.value, '$.attendance') AS INT) = 0
    ),
    AdditionalSessions AS (
        SELECT 
            JSON_VALUE(subsession.value, '$.sessionId') AS sessionId,
            JSON_VALUE(additional.value, '$.batchId') AS batchId
        FROM ParsedLogs pl
        CROSS APPLY OPENJSON(pl.participation_log, '$.additionalParticipationLogs') AS additional
        CROSS APPLY OPENJSON(additional.value, '$.sessionParticipationLog') AS subsession
        JOIN FilteredBatches fb ON fb.batch_Id = JSON_VALUE(additional.value, '$.batchId')
        WHERE CAST(JSON_VALUE(subsession.value, '$.attendance') AS INT) = 0
    ),
    TopLevelEmptyAttendance AS (
        SELECT 
            NULL AS sessionId,
            JSON_VALUE(participation_log, '$.batchId') AS batchId
        FROM ParsedLogs
        JOIN FilteredBatches fb ON fb.batch_Id = JSON_VALUE(participation_log, '$.batchId')
        WHERE CAST(JSON_VALUE(participation_log, '$.attendance') AS INT) = 0
        AND JSON_QUERY(participation_log, '$.sessionParticipationLog') = '[]'
    ),
    AdditionalEmptyAttendance AS (
        SELECT 
            NULL AS sessionId,
            JSON_VALUE(additional.value, '$.batchId') AS batchId
        FROM ParsedLogs
        CROSS APPLY OPENJSON(participation_log, '$.additionalParticipationLogs') AS additional
        JOIN FilteredBatches fb ON fb.batch_Id = JSON_VALUE(additional.value, '$.batchId')
        WHERE ISJSON(additional.value) = 1
        AND CAST(JSON_VALUE(additional.value, '$.attendance') AS INT) = 0
        AND JSON_QUERY(additional.value, '$.sessionParticipationLog') = '[]'
    )

    INSERT INTO @FilteredResults (sessionId, batchId)
    SELECT * FROM TopLevelSessions
    UNION
    SELECT * FROM AdditionalSessions
    UNION
    SELECT * FROM TopLevelEmptyAttendance
    UNION
    SELECT * FROM AdditionalEmptyAttendance;

    IF @allSessionAttendanceImportant = 1
    BEGIN
        WITH SessionCounts AS (
            SELECT 
                batchId,
                COUNT(sessionId) AS sessionCount
            FROM @FilteredResults
            GROUP BY batchId
        )
        INSERT INTO @batchIds (batchId)
        SELECT sc.batchId
        FROM SessionCounts sc
        JOIN Batch_Sessions bs ON bs.Batch_Id = sc.batchId
        GROUP BY sc.batchId
        HAVING COUNT(bs.Module_SessionRecord_Id) = (
            SELECT sessionCount FROM SessionCounts WHERE batchId = sc.batchId
        )
        UNION ALL
		SELECT batchId
		FROM @FilteredResults
		GROUP BY batchId
		HAVING COUNT(sessionId) = 0;
    END

    IF @allSessionAttendanceImportant = 0 
    BEGIN
        INSERT INTO @batchIds (batchId)
        SELECT DISTINCT batchId
        FROM @FilteredResults
    END

    SELECT @totalTimeSpentInMins = COALESCE(SUM(timeSpent), 0)
    FROM (
        SELECT 
            mb.batch_Id,
            CASE 
                WHEN COUNT(bs.Module_SessionRecord_Id) = 0 THEN 
                    COALESCE(DATEDIFF(MINUTE, mb.Batch_Start_Date, mb.Batch_End_Date), 0)
                ELSE 0
            END AS timeSpent
        FROM @batchIds fr
        JOIN Module_batches mb ON fr.batchId = mb.Batch_Id
        LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id
        GROUP BY mb.batch_Id, mb.Batch_Start_Date, mb.Batch_End_Date
        
        UNION ALL
        
        SELECT 
            mb.batch_Id,
            CASE 
                WHEN COUNT(bs.Module_SessionRecord_Id) > 0 THEN 
                    SUM(DATEDIFF(MINUTE, bs.Session_Start_Date, bs.Session_End_Date))
                ELSE 0
            END AS timeSpent
        FROM @batchIds fr
        JOIN Module_batches mb ON fr.batchId = mb.Batch_Id
        LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id
        GROUP BY mb.batch_Id
    ) AS combined;

    RETURN @totalTimeSpentInMins;
END
GO
---- End of Script 6


CREATE OR ALTER PROCEDURE Evaluations_UpdateEvaluationAggregations
	@evaluationId INT,
	@evaluationRunId INT,
	@evaluatorUserId INT
AS
BEGIN

DROP TABLE IF EXISTS  #tbl_Responses;
DECLARE @EVALUATION_TYPE__MODULE INT = 1,
        @EVALUATION_TYPE__360 INT = 2,
        @EVALUATION_TYPE__STANDALONE INT = 3,
        @EVALUATION_TYPE__OJT INT = 5;
DECLARE @AGGREGATION_TYPE__COUNT INT = 1,
    @AGGREGATION_TYPE__SUM INT = 2,
    @AGGREGATION_TYPE__AVG INT = 3;


--Fetching responses for the audience record
CREATE TABLE #tbl_Responses 
(
	Evaluation_Id int null,
	Evaluation_Run_Id int null,
	Evaluator_User_Id int null,
	Evaluation_Question_Id int null, 
	Evaluation_Question_Type int null,
	External_Question_Id NVARCHAR(100) null,
	Points int null,
    Yes_Or_No int null, 
	Choice nvarchar(max)  
)

INSERT into #tbl_Responses
  SELECT
    ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, EQ.Evaluation_Question_Type, ER.External_Question_Id, ER.Points,
    ER.Yes_Or_No, ER.Choice
  FROM Evaluation_Responses ER
  INNER JOIN Evaluation_Audiences EA
    ON ER.Evaluation_Id = EA.Evaluation_Id 
    AND ER.Evaluation_Run_Id = EA.Evaluation_Run_Id
    AND ER.Evaluator_User_Id = EA.Evaluator_User_Id
	AND EA.Evaluation_Id = @evaluationId
	AND EA.Evaluation_Run_Id = @evaluationRunId
	AND EA.Evaluator_User_Id = @evaluatorUserId

  INNER JOIN Evaluations E
    ON E.Evaluation_Id = EA.Evaluation_Id
  INNER JOIN Evaluation_Questions EQ
	ON ER.Evaluation_Question_Id = EQ.Evaluation_Question_Id
  WHERE
    -- including OJT type also to support partial save
    -- including 360 feedback for lxp essentials(only for proficiency scale questions)
     (E.Evaluation_Type = @EVALUATION_TYPE__OJT
      AND EA.Evaluation_Status = 7)
    OR (E.Evaluation_Type IN (@EVALUATION_TYPE__MODULE, @EVALUATION_TYPE__STANDALONE)
      AND EA.Evaluation_Status = 1 )
    OR (E.Evaluation_Type = @EVALUATION_TYPE__360
      AND EA.Evaluation_Status = 1 
      AND EXISTS (SELECT 1 FROM [dbo].[Evaluation_Questions]
        WHERE Evaluation_Question_Type = 3 AND Evaluation_Question_Sub_Type = 10));



--Update Aggregate_Value for each question
with ResponsesCTE
as
(
SELECT
    ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, ER.External_Question_Id,
	Count(ER.Evaluation_Id) as NewEvaluationCount,  Sum(ISNULL(ER.Points,0)) as NewEvaluationSum
  FROM #tbl_Responses ER
  		group by ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, ER.External_Question_Id
),
ExistingAggregationValuesCTE
as
(
	SELECT 
		Evaluation_Id,
		Evaluation_Question_Id,
		External_Question_Id,
		Evaluation_Run_Id,
		isnull(sum([1]),0) as ExistingCount, 
		isnull(sum([2]),0) as ExistingSum
	FROM Evaluation_Aggregations 
	PIVOT (Sum(Aggregation_Value) 
		   FOR Aggregation_Type in ([1],[2])) AS pvt
    WHERE Evaluation_Id = @evaluationId
	group by Evaluation_Id, Evaluation_Question_Id,  External_Question_Id, Evaluation_Run_Id
),
FinalAggregationCTE
as
(
select 
	eavCTE.Evaluation_Id,
	eavCTE.Evaluation_Question_Id,
	eavCTE.External_Question_Id,
	eavCTE.Evaluation_Run_Id,
	eavCTE.ExistingCount + rCTE.NewEvaluationCount as FinalEvaluationCount,
	eavCTE.ExistingSum + rCTE.NewEvaluationSum as FinalEvaluationSum,
	(case 
	when (eavCTE.ExistingCount + rCTE.NewEvaluationCount) = 0 then 0
	else (eavCTE.ExistingSum + rCTE.NewEvaluationSum)/(eavCTE.ExistingCount + rCTE.NewEvaluationCount) 
	end) as FinalEvaluationAvg
FROM ExistingAggregationValuesCTE eavCTE
join ResponsesCTE rCTE on rCTE.Evaluation_Id  = eavCTE.Evaluation_Id
    AND (eavCTE.Evaluation_Run_Id = rCTE.Evaluation_Run_Id)
    AND (eavCTE.Evaluation_Question_Id = rCTE.Evaluation_Question_Id)
    AND (eavCTE.External_Question_Id = rCTE.External_Question_Id OR rCTE.External_Question_Id IS NULL)
)

UPDATE EA
    SET Updated_On = GETUTCDATE(),
    Aggregation_Value =  (case 
		when EA.Aggregation_Type = @AGGREGATION_TYPE__COUNT then aggCTE.FinalEvaluationCount
		when EA.Aggregation_Type = @AGGREGATION_TYPE__SUM then aggCTE.FinalEvaluationSum
		when EA.Aggregation_Type = @AGGREGATION_TYPE__AVG then aggCTE.FinalEvaluationAvg
		end) 
	from Evaluation_Aggregations EA
	join FinalAggregationCTE aggCTE on EA.Evaluation_Id  = aggCTE.Evaluation_Id
    AND ((EA.Evaluation_Run_Id = aggCTE.Evaluation_Run_Id)  OR aggCTE.Evaluation_Run_Id IS NULL)
    AND ((EA.Evaluation_Question_Id = aggCTE.Evaluation_Question_Id) OR aggCTE.Evaluation_Question_Id IS NULL)
    AND ((EA.External_Question_Id = aggCTE.External_Question_Id) OR aggCTE.External_Question_Id IS NULL)
	


--Update Choices column for analytics 
UPDATE EA
SET Choices = (
  SELECT [label],
    CASE 
      WHEN Evaluation_Question_Type = 1 AND [label] = CAST(tbr.Points AS VARCHAR(5)) THEN aggregateValue + 1
      WHEN Evaluation_Question_Type = 2 AND [label] = 'yes' AND tbr.Yes_Or_No = 1 THEN aggregateValue + 1
      WHEN Evaluation_Question_Type = 2 AND [label] = 'no' AND tbr.Yes_Or_No = 0 THEN aggregateValue + 1
      WHEN Evaluation_Question_Type = 3 AND (
            ([label] = tbr.Choice)
            OR (
                EXISTS
                ( SELECT [value]
                  FROM OPENJSON(IIF(LEN(tbr.Choice) > 0 AND ISJSON(tbr.Choice) = 1, tbr.Choice, '[]'))
                  WHERE [value] = [label]
                ) 
            )
          ) THEN aggregateValue + 1
      ELSE aggregateValue
    END AS aggregateValue
  FROM OPENJSON(ea.Choices)
  WITH
  (
    [label] NVARCHAR(300) '$.label',
    aggregateValue DECIMAL '$.aggregateValue'
  )
  FOR JSON PATH
)
FROM Evaluation_Aggregations EA
JOIN #tbl_Responses tbr ON 
	   (ea.Evaluation_Question_Id = tbr.Evaluation_Question_Id OR tbr.Evaluation_Question_Id IS NULL)
      AND (ea.External_Question_Id = tbr.External_Question_Id OR tbr.External_Question_Id IS NULL)
WHERE
  ea.Evaluation_Id = @evaluationId
  AND (ea.Evaluation_Run_Id = @evaluationRunId OR ea.Evaluation_Run_Id IS NULL)
  AND ea.Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)

END
---- End of Script 7


/****** Object:  StoredProcedure [dbo].[CreateUsers]    Script Date: 20-02-2025 00:27:21 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[CreateUsers]
    @usersJson NVARCHAR(MAX),
    @dbPointer NVARCHAR(255),
    @isPermissionsUpdate BIT,
	@canMapSkillsToUsers BIT,
    @canUpdateSkillMapping BIT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
	    DECLARE @currentTime DATETIME = GETUTCDATE();
        DECLARE @invalidPasswordCount INT = 0;
        DECLARE @roleName NVARCHAR(5) = '';
        DECLARE @userProfileLink NVARCHAR(5) = '';
        DECLARE @tags NVARCHAR(5) = '';
        DECLARE @activeUserStatus INT = 1;
		DECLARE @permissionIdToDeleteJourney INT = 37;
		DECLARE @permissionIdToConfigAndSequenceJourney INT = 34;

        -- Create a table variable to hold JSON data
        DECLARE @UserTemp TABLE (
            UserName NVARCHAR(300),
            FirstName NVARCHAR(255),
            LastName NVARCHAR(255),
            CreatedBy INT,
            CreationSource NVARCHAR(255),
            ProfileHeadline NVARCHAR(255),
            ProfileDescription NVARCHAR(MAX),
            Password NVARCHAR(1000),
            SaltString NVARCHAR(500),
            MobileNumber NVARCHAR(300),
            UserContexts NVARCHAR(100),
            Email NVARCHAR(300),
            OrganizationalMetaDataFields NVARCHAR(MAX),
            ProductPermissions NVARCHAR(MAX)
        );

        -- Insert JSON data into the table variable
        INSERT INTO @UserTemp (UserName, FirstName, LastName, CreatedBy, CreationSource, 
                               ProfileHeadline, ProfileDescription, Password, SaltString, 
                               MobileNumber, UserContexts, Email, 
                               OrganizationalMetaDataFields, ProductPermissions)
        SELECT 
            UserName, FirstName, LastName, CreatedBy, CreationSource, 
            ProfileHeadline, ProfileDescription, Password, SaltString, 
            MobileNumber, UserContexts, Email, 
            OrganizationalMetaDataFields, ProductPermissions
        FROM OPENJSON(@usersJson)
        WITH (
            UserName NVARCHAR(300) '$.UserName',
            FirstName NVARCHAR(255) '$.FirstName',
            LastName NVARCHAR(255) '$.LastName',
            CreatedBy INT '$.Created_By',
            CreationSource NVARCHAR(255) '$.Creation_Source',
            ProfileHeadline NVARCHAR(255) '$.ProfileHeadline',
            ProfileDescription NVARCHAR(MAX) '$.ProfileDescription',
            Password NVARCHAR(1000) '$.Password',
            SaltString NVARCHAR(500) '$.SaltString',
            MobileNumber NVARCHAR(300) '$.mobileNumber',
            UserContexts NVARCHAR(100) '$.contexts',
            Email NVARCHAR(300) '$.Email',
            OrganizationalMetaDataFields NVARCHAR(MAX) '$.organizationalMetaDataFields' AS JSON,
            ProductPermissions NVARCHAR(MAX) '$.productPermissions' AS JSON
        );

        -- Insert into Users using the table variable
        INSERT INTO Users (User_Name, Display_Name, First_Name, Last_Name, User_Status, Organization_Identifier, 
                           Created_On, Updated_On, Created_By, Creation_Source, 
                           Profile_Headline, Profile_Description, Password, Salt_String, Mobile_Number, Email, User_Contexts, 
                           Invalid_Password_Count, Role_Name, User_Profile_Links, Tags)
        SELECT 
            LTRIM(RTRIM(UserName)),
            FirstName + ' ' + LastName,
            FirstName,
            LastName,
            @activeUserStatus,
            @dbPointer,
            @currentTime,
            @currentTime,
            CreatedBy,
            CreationSource,
            ISNULL(ProfileHeadline, ''),
            ISNULL(ProfileDescription, ''),
            ISNULL(Password, ''), 
            ISNULL(SaltString, ''),
            ISNULL(MobileNumber, ''),
            ISNULL(Email, ''),
            ISNULL(UserContexts, ''),
            @invalidPasswordCount,
            @roleName,
            @userProfileLink,
        	@tags
        FROM @UserTemp;

        -- Create an entry in user password history
        INSERT INTO User_Password_History (User_Id, Attribute_Updated, Updated_On)
        SELECT 
            u.User_Id, 
            'Password', 
            @currentTime
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        WHERE u.Password IS NOT NULL 
          AND u.Password <> '';


        DROP TABLE IF EXISTS #userAttributeChangesForCache;
        CREATE TABLE #userAttributeChangesForCache (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            FieldType NVARCHAR(100),
            FieldText NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        -- Insert User UDF details into User_Meta_Data
        INSERT INTO User_Meta_Data (User_Id, Field_Id, Field_Value, Updated_On)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            COALESCE(userMeta.FieldValue, '') AS FieldValue, 
            @currentTime AS Updated_On
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue'
            ) AS userMeta;


        -- Insert results into the temporary table for userAttributeChangesForCache when fieldText exists and differs
        INSERT INTO #userAttributeChangesForCache (User_Id, FieldId, InitialFieldValue, NewFieldValue, FieldType, FieldText, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            userMeta.FieldType,
            userMeta.FieldText,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue',
                FieldText NVARCHAR(MAX) '$.fieldText',
                FieldType NVARCHAR(100) '$.fieldType'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE existingMeta.Field_Value != userMeta.FieldValue
            AND userMeta.FieldText IS NOT NULL 
            AND LEN(userMeta.FieldText) > 0;

        -- Update User Product Permissions
        IF @isPermissionsUpdate = 1
        BEGIN
            -- Insert new permissions
            INSERT INTO User_Product_Permissions (User_Id, User_Role_Permission_Id, Updated_On)
            SELECT 
                u.User_Id, 
                p.PermissionId, 
                @currentTime
            FROM Users u
            INNER JOIN @UserTemp t
                ON u.User_Name = t.UserName
            CROSS APPLY OPENJSON(t.ProductPermissions) 
                WITH (PermissionId INT '$.permissionId') AS p
            WHERE NOT EXISTS (
                SELECT 1 
                FROM Admin_User_Data_Access_Restrictions a 
                WHERE a.Admin_User_Id = u.User_Id
                AND (p.PermissionId = @permissionIdToDeleteJourney OR p.PermissionId = @permissionIdToConfigAndSequenceJourney)
            );
        END;

        -- Insert User Preferences
        INSERT INTO User_Preference (User_Id, User_Preference, Updated_On)
        SELECT 
            u.User_Id,
            '{"lastLoggedInMode": 0, "viewPreference": 0, "unEnrolledModulesCumulativeTimeSpent": 0, "autoAssignToNewSkills": ' 
            + CAST(@canMapSkillsToUsers AS NVARCHAR) + ' }',
            @currentTime
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName;


			SELECT 
                u.User_Id AS userId, 
                u.User_Name AS userName, 
                u.User_Contexts AS Contexts, 
                u.First_Name AS FirstName, 
                u.Last_Name AS LastName,
	            u.Salt_String AS SaltString,
                u.Password, 
                u.Display_Name AS UserFullName, 
                u.User_Status AS userStatus, 
                u.Mobile_Number AS mobileNumber,
	            u.Email AS email,
	            u.Organization_Identifier AS dbPointer,
	            u.Profile_Pic AS userImage,
	            ut.OrganizationalMetaDataFields,
                NULL AS UserAttributeChanges,
	            1 AS isUserCreationRequest,
	            1 AS notifyUser,
	            1 AS triggerWelcomeEmail,
                (
                    SELECT 
                        uac.*
                    FROM #userAttributeChangesForCache uac
                    WHERE uac.User_Id = u.User_Id
                    FOR JSON AUTO
                ) AS UserAttributeChangesForCache
            FROM Users u
            JOIN @UserTemp ut ON u.User_Name = ut.UserName
        COMMIT;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;

GO
---- End of Script 8


/****** Object:  StoredProcedure [dbo].[DeleteUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[DeleteUserDefinedField]
GO
/****** Object:  StoredProcedure [dbo].[DeleteUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO
CREATE   PROCEDURE [dbo].[DeleteUserDefinedField]
	@fieldId INT
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		DECLARE @whereCondition NVARCHAR(MAX)
		SET @whereCondition = 'Where Field_Id = ' + CAST(@fieldId AS VARCHAR(20))
		
		DELETE FROM Module_User_Defined_Field_Associations Where Field_Id = @fieldId

		DELETE FROM UDFS_Mapping_Field_Value_Associations Where Field_Id = @fieldId

		DELETE FROM Admin_User_Data_Access_Restrictions Where Field_Id = @fieldId

		DELETE FROM User_Defined_Fields_List_Master Where Field_Id = @fieldId

		IF EXISTS(SELECT top 1 * from User_Meta_Data where Field_Id = @fieldId)
		BEGIN
			DELETE FROM User_Meta_Data Where Field_Id = @fieldId
		END
		ELSE
		BEGIN
			DELETE FROM User_Sensitive_Meta_Data where Field_Id = @fieldId
		END

		DELETE FROM Organisation_Meta_Data_Definitions_Collection Where Field_Id = @fieldId

		EXEC UpdateUdfAssociationSettingOnUdfDeletion @fieldId
		
	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO
---- End of Script 9


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER  PROCEDURE [dbo].[DeleteUsers]    
 @userIds NVARCHAR(max),    
 @isK12 INT    
AS  
      
BEGIN      
      
BEGIN TRY      
 BEGIN TRANSACTION      
  DECLARE @adminUserId INT      
  DECLARE @tblUserIds TABLE (UserId INT)      
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')      
  SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%' OR User_Contexts LIKE '%7%'))      
      
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')
  DECLARE @tblUserWithPermission TABLE (UserId INT)

  /*
  1  - add a skill permission
  18 - add a programm permission
  33 - create a journey permission
  */
  INSERT INTO @tblUserWithPermission SELECT DISTINCT user_id AS UserId FROM User_Product_Permissions 
									 WHERE User_Role_Permission_id in (1,18,33) 
									 GROUP BY user_Id  
									 HAVING count(DISTINCT User_Role_Permission_id) >= 3
  SET @adminUserId = (
					 SELECT TOP 1 Users.User_Id FROM Users 
					 JOIN @tblUserWithPermission uwp on uwp.UserId = Users.user_Id 
					 INNER JOIN User_Preference on Users.User_Id = User_Preference.User_Id
					 WHERE 
						 Users.User_Id  NOT IN (SELECT UserId FROM @tblUserIds)
						 AND User_Contexts LIKE '%1%' 
						 AND User_Contexts LIKE '%3%' 
						 AND User_status = 1
						 AND ISJSON(User_Preference.User_Preference) > 0 
						 AND JSON_VALUE(User_Preference.User_Preference,'$.autoAssignToNewSkills') = 'true'
					 ORDER BY user_contexts, Users.User_Id)

 IF @adminUserId IS NULL
 BEGIN
	SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%'))      
  END
  
  DECLARE @whereConditionForUser_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_Id = 'WHERE User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_Id = 'WHERE Participant_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_Parent_Mapping NVARCHAR(MAX)      
  SET @whereConditionForStudent_Parent_Mapping = 'WHERE Student_User_Id IN (' + @userIds + ') OR Parent_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_User_Id NVARCHAR(MAX)      
  SET @whereConditionForStudent_User_Id = 'WHERE Student_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForJourney_Id NVARCHAR(MAX)      
  SET @whereConditionForJourney_Id = 'WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForCreated_By NVARCHAR(MAX)      
  SET @whereConditionForCreated_By = 'WHERE Created_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForMember_Id NVARCHAR(MAX)      
  SET @whereConditionForMember_Id = 'WHERE Member_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForAdmin_User_Id NVARCHAR(MAX)      
  SET @whereConditionForAdmin_User_Id = 'WHERE Admin_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForUser_IdOrManager_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_IdOrManager_Id = 'WHERE User_Id IN (' + @userIds + ') OR Manager_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_User_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_User_Id = 'WHERE Participant_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForDownloaded_By NVARCHAR(MAX)      
  SET @whereConditionForDownloaded_By = 'WHERE Downloaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForView_Id NVARCHAR(MAX)      
  SET @whereConditionForView_Id = 'WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForAttachment_Id NVARCHAR(MAX)      
  SET @whereConditionForAttachment_Id = 'WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForUploaded_By NVARCHAR(MAX)      
  SET @whereConditionForUploaded_By = 'WHERE Uploaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForModuleBatchInstructor NVARCHAR(MAX)    
  SET @whereConditionForModuleBatchInstructor = 'WHERE Instructor_User_Id IN (' + @userIds + ')'    
  
  DECLARE @whereConditionForEvaluatorUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluatorUserId = 'WHERE Evaluator_User_Id IN (' + @userIds + ')'

  DECLARE @whereConditionForEvaluateeUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluateeUserId = 'WHERE Evaluatee_User_Id IN (' + @userIds + ')'  
      
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)      
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)
  UPDATE Learner_Journeys SET Created_By = @adminUserId WHERE Created_By IN  (SELECT UserId FROM @tblUserIds)
  Update Question_User_Responses SET User_Response_MetaData = JSON_MODIFY(User_Response_MetaData,'$.gradedByUserId',@adminUserId)  Where 
	User_Response_MetaData IS NOT NULL 
	AND User_Response_MetaData <> '' 
	AND ISJSON(User_Response_MetaData) = 1
	AND JSON_VALUE(User_Response_MetaData,'$.gradedByUserId') IN (SELECT UserId FROM @tblUserIds)  
      
      UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)   
	      
      Update Document_Activity_Details SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds);  
      
      EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForUser_Id;      
      DELETE FROM Learner_Module_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);       
      
      EXEC InsertToDeletedTable 'Learner_Skill_Analytics',@whereConditionForUser_Id;      
      DELETE FROM Learner_Skill_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

     
   EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForUser_Id;      
      DELETE FROM Module_Nomination_Invitees WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
      EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForUser_Id;      
      DELETE FROM Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
    
      EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForUser_Id;      
      DELETE FROM User_Certificates WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
      
      EXEC InsertToDeletedTable 'Module_Batch_Instructors', @whereConditionForModuleBatchInstructor;    
      DELETE FROM Module_Batch_Instructors WHERE Instructor_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Participant_Activity_Engagement_Analytics',@whereConditionForParticipant_Id;      
      DELETE FROM Participant_Activity_Engagement_Analytics WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Skill_Users_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Skill_Users_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;      
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;      
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;     
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)      
    UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)      
      
    EXEC InsertToDeletedTable 'Feedback_Responses',@whereConditionForUser_Id;      
    DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard_Log',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);          
      
    EXEC InsertToDeletedTable 'Learner_Activity_Analytics',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Learner_Activity_Completion',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Completion WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForUser_Id;      
    DELETE FROM Activity_View_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participant_Answers WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Device_Notification_Register',@whereConditionForUser_Id;      
    DELETE FROM User_Device_Notification_Register WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Content_Download_Log',@whereConditionForDownloaded_By;      
    DELETE FROM User_Content_Download_Log WHERE Downloaded_By IN (SELECT UserId FROM @tblUserIds);      
      
    
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 
	
	DELETE FROM User_Sensitive_Meta_Data WHERE User_Id in (SELECT UserId from @tblUserIds);
      
    EXEC InsertToDeletedTable 'User_Preference',@whereConditionForUser_Id;      
    DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
 EXEC InsertToDeletedTable 'User_Password_History',@whereConditionForUser_Id;      
    DELETE FROM User_Password_History WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
  
 EXEC InsertToDeletedTable 'User_Password_Log',@whereConditionForUser_Id;      
    DELETE FROM User_Password_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    EXEC InsertToDeletedTable 'User_Sessions_Archived',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions_Archived WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
    EXEC InsertToDeletedTable 'User_Product_Permissions',@whereConditionForUser_Id;      
    DELETE FROM User_Product_Permissions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Notifications',@whereConditionForUser_Id;      
    DELETE FROM Notifications WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForView_Id;      
    DELETE FROM BuzzPost_Comments WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Audience WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Assignment_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForUser_Id;      
    DELETE FROM Question_User_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForAttachment_Id;      
    DELETE FROM File_Attachment_Pages WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForUploaded_By;      
    DELETE FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds);       
      
 EXEC InsertToDeletedTable 'Password_Reset_Link_Audit_Log',@whereConditionForUser_Id;   
 DELETE FROM Password_Reset_Link_Audit_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForUser_Id;      
    DELETE FROM Journey_Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 

    DELETE FROM Journey_User_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_Transactions',@whereConditionForUser_Id;      
    DELETE FROM Wallet_Transactions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_User_Allocations',@whereConditionForUser_Id;      
    DELETE FROM Wallet_User_Allocations WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'User_Restricted_Devices',@whereConditionForUser_Id;      
    DELETE FROM User_Restricted_Devices WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Learning_Context_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Learning_Context_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
     
    DELETE FROM Metrics_Value WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
   -- Will be removed once we migrated to Metrics 2.0
	IF OBJECT_ID ('Metrics_Summary', 'U') IS NOT NULL
	BEGIN
		DELETE FROM Metrics_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
	END

	DELETE FROM UDF_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

    DELETE FROM Live_Session_To_Entity_Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
     
  -- Coaching Tables --  
  CREATE TABLE #coachingSessions  
  (  
    coachingId INT  
  );  
  
  INSERT INTO #coachingSessions  
  Select Coaching_Id from Coaching_Sessions WHERE Coach_User_Id IN (Select userId from @tblUserIds) OR Coachee_User_Id IN (Select userId from @tblUserIds)  
  
  Delete Coaching_Skill_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Attachments where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Module_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Sessions where  Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  
  
  -- Coaching Tables --  
  
 -----OJT TABLES---  
DELETE FROM OJT_Attempts where Evaluatee_Id in (SELECT UserId FROM @tblUserIds);   
DELETE FROM OJT_Audience_Summary Where Audience_User_Id in (SELECT UserId FROM @tblUserIds);   
Delete from OJT_Durations where Evaluatee_Id in (SELECT UserId FROM @tblUserIds);   
  
-------------OJT Tables ends-------  
  
 --- Evaluations Delete Start    
    
 --- Deleting for Evalutaion Type 1 (Module evaluation), Type 2 (360 degree) ,Type 3 (Standalone) and Type 4 (Journey). We will delete the response since the user no longer available in the system.    
 --- We will delete the response and audience records.    
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluatorUserId;   
 DELETE Evaluation_Responses from    
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);      
    
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluateeUserId;    
 DELETE Evaluation_Responses from    
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (2,5) and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);  
    
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluatorUserId;  
 DELETE Evaluation_Audiences from    
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);      
  
 --Deleting Evaluation Type 2 (360 degree)  
 DELETE Evaluation_Audiences_Import from    
 Evaluation_Audiences_Import inner join Evaluations on Evaluation_Audiences_Import.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type = 2 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds) OR Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds)    
  
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluateeUserId;       
 DELETE Evaluation_Audiences from    
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (2,5) and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);    
  
  
 --- Evaluations Delete End    
 
    --- eSignature audit Delete

  DELETE FROM E_Signature_Audit_Logs WHERE Learner_Id IN (SELECT UserId FROM @tblUserIds);


    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    -- Proctored Tables
    DELETE FROM User_FacialImage WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

   -- Skill Assessment of users table
   DELETE FROM Skill_User_Assessments WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
	
	-- User Skill Proficiency Table
	DELETE FROM User_Skill_Progress WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	
	-- User Career Progression Table
	DELETE FROM User_career_progression WHERE User_Id IN (SELECT UserId FROM @tblUserIds);	


   -- Artifact_Audiences Table
   EXEC InsertToDeletedTable 'Artifact_Audiences',@whereConditionForUser_Id;      
	DELETE FROM Artifact_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);	
  
    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;      
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	select @adminUserId
    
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


/****** Object:  StoredProcedure [dbo].[GetUserDefinedFieldsSummary]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE OR ALTER PROCEDURE [dbo].[GetUserDefinedFieldsSummary]
	@fieldType NVARCHAR(50),
	@forUserIds NVARCHAR(MAX),
	@returnValues BIT,
	@returnAllowedValues BIT,
	@returnIsAssignedToUsers BIT,
	@forFieldIds NVARCHAR(MAX) = NULL
AS

BEGIN

	declare @tblUserIds table(User_Id int)
	insert into @tblUserIds SELECT Item FROM UTIL_SplitString(@forUserIds,',')

	declare @tblFieldIds table(Field_Id int)
	IF @forFieldIds IS NOT NULL
	BEGIN
		INSERT INTO @tblFieldIds SELECT Item FROM UTIL_SplitString(@forFieldIds, ',')
	END

	select 
		Field_Id as fieldId,
		Field_Name as fieldName,
		Field_Type as fieldType,
		Is_Mandatory as isMandatory,
		Is_System_Defined as isSystemDefined,
		Is_Sensitive as isSensitive,
		case when @returnValues = 1
		then
		(
			case when Field_Type = 'List' then
			CONCAT('[',
			STUFF
			(
				(
					select 
					',"' + STRING_ESCAPE(List_Item_Value,'json') + '"' 
					from User_Defined_Fields_List_Master 
					inner join User_Meta_Data on User_Defined_Fields_List_Master.Field_Id = User_Meta_Data.Field_Id and cast(User_Defined_Fields_List_Master.List_Item_Id as varchar(10)) = User_Meta_Data.Field_Value
					where
					User_Defined_Fields_List_Master.Field_Id = Organisation_Meta_Data_Definitions_Collection.Field_Id 
					and Field_Value != ''
					and 
					(
						@forUserIds is null
						or
						(
						User_Id in
							(
								SELECT User_Id FROM @tblUserIds
							)
						)
					)
					group by List_Item_Value
					order by 
					COUNT(1) desc
					FOR XML PATH ('')
				)
			, 1, 1, ''),
			']')
			else
			json_query(replace(replace(
			(
				select  Field_Value as fieldValue from User_Meta_Data
				where Field_Id = Organisation_Meta_Data_Definitions_Collection.Field_Id  and Field_Value is not null and Field_Value != '' 
				and 
				(
					@forUserIds is null
					or
					(
					User_Id in
						(
							SELECT User_Id FROM @tblUserIds
						)
					)
				)
				group by Field_Value
				order by COUNT(1) desc 
				FOR JSON PATH
			)
			, '{"fieldValue":', ''), '}',''))
			end
		) 
		else null
		end
		as valuesJson,
		case when  Field_Type = 'List' and @returnAllowedValues = 1 then
		(
			select 
			Field_Id as fieldId,
			List_Item_Id as listItemId,
			List_Item_Value as listItemValue,
			List_Item_Condition as listItemCondition,
			case when @returnIsAssignedToUsers =  1 then
			cast	
			(
				case when  Field_Type = 'List' and exists
				(
					select Field_Value 
					from (
						select Field_Value from User_Meta_Data where Field_Id = User_Defined_Fields_List_Master.Field_Id
						and Field_Value = CAST(List_Item_Id as NVARCHAR(300))
						union
						select Field_Value from User_Sensitive_Meta_Data where Field_Id = User_Defined_Fields_List_Master.Field_Id
						and Field_Value = CAST(List_Item_Id as NVARCHAR(300))
					) u
				)
				then 1
				else 0
				end

			as bit) 
			else null
			end
			as isAssignedToUsers,
            (
				select COUNT(1) 
				from (
					select User_Id from User_Meta_Data 
					where Field_Id = User_Defined_Fields_List_Master.Field_Id
					and Field_Value = CAST(List_Item_Id as NVARCHAR(300))
					union
					select User_Id from User_Sensitive_Meta_Data 
					where Field_Id = User_Defined_Fields_List_Master.Field_Id
					and Field_Value = CAST(List_Item_Id as NVARCHAR(300))
				) AS combinedUsers

            ) as assignedUsersCount
			from
			User_Defined_Fields_List_Master
			where Field_Id = Organisation_Meta_Data_Definitions_Collection.Field_Id
			FOR JSON PATH
		) end as allowedValuesJson
		from Organisation_Meta_Data_Definitions_Collection
		where Field_Type = ISNULL(@fieldType,Field_Type)
		AND (@forFieldIds IS NULL OR EXISTS (SELECT 1 FROM @tblFieldIds tfi WHERE tfi.Field_Id = Organisation_Meta_Data_Definitions_Collection.Field_Id));
END

GO
---- End of Script 11


/****** Object:  StoredProcedure [dbo].[GetUserDetails]    Script Date: 22-08-2022 5.37.54 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT,
	@fetchAllowedViews BIT = 0,
	@userStatus NVARCHAR(max) = '[1,2,3,4]',
	@includeDeletedUser BIT = 0,
	@includeManagerDetail BIT = 1,
	@includeDates BIT = 1,
	@includePreferredLanguage BIT = 1,
	@timezoneOffsetInMins INT = 0,
	@includeUserId BIT = 0,
	@includeUserProfilePic BIT = 0,
	@toIncludeSensitiveFields BIT = 0
AS
BEGIN

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblDeletedUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblUserStatusLog
--DROP TABLE IF EXISTS #tblUserManagerSummary
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblUserManagers
--DROP TABLE IF EXISTS #tblUserSessions

CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserStatusLog
(
User_Id INT,
Deactivation_on DATETIME
)

CREATE TABLE #tblUserManagerSummary
(
User_Id INT
)

CREATE TABLE #tblUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblUserIds ON #tblUserIds (User_Id);

CREATE TABLE #tblUserManagers
(
User_Id INT,
Manager_Id INT,
Manager_Type_Id INT,
Updated_On DateTime
)

CREATE TABLE #tblUserSessions
(
User_Id INT,
Login_Time NVARCHAR(50)
)
    DECLARE @UdfHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerTableColumns AS NVARCHAR (MAX) = NULL;
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @DeletedUsersQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @includeDeactivatedOn AS BIT = NULL;
    DECLARE @capturePreferredLanguage AS NVARCHAR (10) = NULL;
    DECLARE @columnEncryptionEnabled AS BIT = NULL;
	DECLARE @SensitiveUdfHeaderColumnName AS NVARCHAR (MAX) = NULL
    SET @columnEncryptionEnabled = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
IF @fetchAllowedViews = 1
BEGIN
	SET @Query = N'
	insert into #tblUserContext
	select	
	Users.User_Id,
	STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
	from OPENJSON(User_Contexts,''$'') 
	inner join UserContext_View on value = User_Context_Id
	FOR XML PATH('''')), 1, 1, '''')
	FROM Users
	where ISJSON(User_Contexts) = 1 '
	 + IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','')

	EXEC(@Query)	
END


IF @includeDeletedUser = 1
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id FROM Users_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserManagers
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id 
	UNION
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions_DELETED 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'

	EXEC(@Query)
END
ELSE
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'
	

	EXEC(@Query)
END
    SET @capturePreferredLanguage = (SELECT JSON_VALUE(Setting_Value, '$.clientDefaults.capturePreferredLanguage')
                                     FROM   Application_settings
                                     WHERE  Setting_Id = 42);
    SELECT @UdfHeaderColumnName = ISNULL(@UdfHeaderColumnName + ',', '') + udfHeaderColumnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS udfHeaderColumnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
	
	SELECT @SensitiveUdfHeaderColumnName = STRING_AGG(QUOTENAME(Field_Name), ', ')
	FROM Organisation_Meta_Data_Definitions_Collection where @toIncludeSensitiveFields = 1 and Is_Sensitive = 1;

    IF (@includeManagerDetail = 1)
        BEGIN
            SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' (Manager Type)]' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' User Id (Manager Type)]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnName = ISNULL(@ManagerColumnName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT Manager_Type_Name AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnUserName = ISNULL(@ManagerColumnUserName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT CONCAT(Manager_Type_Name, ' ', 'User Id') AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnUserIds;
            SELECT @ManagerTableColumns = ISNULL(@ManagerTableColumns + ', ', '') + columnName
            FROM   (SELECT DISTINCT QUOTENAME(Manager_Type_Name + ' User_Id') + ' VARCHAR(1000)' AS columnName,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SET @Query = 'ALTER TABLE #tblUserManagerSummary ADD ' + @ManagerTableColumns;
            EXECUTE (@Query);
            SET @Query = N'
		insert into #tblUserManagerSummary
		Select p1.User_Id, ' + @ManagerColumnName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 User_Id from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblUserIds
			inner join Users on #tblUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		';
EXEC(@Query)

IF @includeDeletedUser = 1
BEGIN
	SET @Query =
		N'
			insert into #tblUserManagerSummary
			Select p1.User_Id, ' + @ManagerColumnName + ' from
			(select * from
			(
				select 
				Users_Deleted.User_Id,
				Manager_Type_Name as Manager_Type_Name,		
				(
					select top 1 User_Id from Users
					where User_Id = #tblUserManagers.Manager_Id
				) as Manager_Name
				from #tblUserIds
				inner join Users_Deleted on #tblUserIds.User_Id = Users_Deleted.User_Id 
				left join #tblUserManagers on Users_Deleted.User_Id = #tblUserManagers.User_Id
				left join Manager_Type_Definitions on #tblUserManagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
			) as PivotTable) as p1
			';
                    EXECUTE (@Query);
                END
        END
    DECLARE @allowedUserIdsForAdminAccessCount AS INT = NULL;
    SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id)
                                              FROM   GetAllowedUserIdsForAdminAccess(@adminUserId));
    IF @allowedUserIdsForAdminAccessCount > 0
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT User_Id
            FROM   GetAllowedUserIdsForAdminAccess(@adminUserId);
            IF NOT EXISTS (SELECT User_Id
                           FROM   #tblAllowedUserIds
                           WHERE  User_Id = @adminUserId)
                BEGIN
                    INSERT  INTO #tblAllowedUserIds (User_Id)
                    VALUES                         (@adminUserId);
                END
        END
    IF EXISTS (SELECT value
               FROM   OPENJSON (@userStatus)
               WHERE  value IN (2, 3))
        BEGIN
            SET @Query = N'
	insert into #tblUserStatusLog 
	select User_Id,max(Changed_On) from users_status_log 
	where New_User_Status in (2,3) 
	' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '') + '
	group by User_Id
	';
            EXECUTE (@Query);
            SET @includeDeactivatedOn = 1;
        END
	DECLARE @nullSensitiveUdfColumns NVARCHAR(MAX)

	IF LEN(@SensitiveUdfHeaderColumnName) > 0
	BEGIN
	    -- Replace ', ' as delimiter and remove outer brackets
	    ;WITH SplitColumns AS (
	        SELECT TRIM(REPLACE(value, '[', '') ) AS ColumnName
	        FROM STRING_SPLIT(REPLACE(@SensitiveUdfHeaderColumnName, ']', ''), ',')
	    )
	    SELECT @nullSensitiveUdfColumns = STRING_AGG('NULL AS [' + ColumnName + ']', ', ')
	    FROM SplitColumns
	END
	ELSE
	BEGIN
	    SET @nullSensitiveUdfColumns = ''
	END

    IF @includeDeletedUser = 1
        BEGIN
            SET @includeDeactivatedOn = 1;
            CREATE TABLE #tblDeletedUserContext (
                User_Id            INT           ,
                User_Context_Names NVARCHAR (200)
            );
            IF @fetchAllowedViews = 1
                BEGIN
                    SET @DeletedUsersQuery = N'
			insert into #tblDeletedUserContext
			select	
			Users_Deleted.User_Id,
			STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
			from OPENJSON(User_Contexts,''$'') 
			inner join UserContext_View on value = User_Context_Id
			FOR XML PATH('''')), 1, 1, '''')
			FROM Users_Deleted
			where ISJSON(User_Contexts) = 1 ' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '');
                    EXECUTE (@DeletedUsersQuery);
                END
            SET @DeletedUsersQuery = N'select 
    '+ IIF(@includeUserId = 1, 'Users_Deleted.User_Id as [Id],', '') +'
	'+ IIF(@includeUserProfilePic = 1, 'Users_Deleted.Profile_Pic as [profilePic],', '') +'
	Display_Name as [User Name],
	First_Name as [First Name],
	Last_Name as [Last Name],
	Users_Deleted.User_Name as [User Id],
	Email as [User Email],
	Mobile_Number as [Mobile Number],
	''Deleted'' as Status,
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Created On],
	CAST(SWITCHOFFSET(Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Modified Date],
	CAST(SWITCHOFFSET(Login_Time,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
                                                                                                                                                                                                                                                                                                                                                                                       AND @includePreferredLanguage = 1, 'case when User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName +
	CASE 
        WHEN LEN(@SensitiveUdfHeaderColumnName) > 0 THEN ',' + @nullSensitiveUdfColumns 
        ELSE '' 
    END + '
	from Users_Deleted
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblDeletedUserContext on Users_Deleted.User_Id = #tblDeletedUserContext.User_Id', '') + '
	' + IIF (@includeManagerDetail = 1, ' left join #tblUserManagerSummary on Users_Deleted.User_Id = #tblUserManagerSummary.User_Id ', '') + 'left join UDF_Summary on Users_Deleted.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users_Deleted.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users_Deleted.User_Preferred_language = Constants_Language.Disprz_Language_code
	where Users_Deleted.User_Id in (' + ISNULL(@userIds, 'Users_Deleted.User_Id') + ') and 
	(
		' + CAST (@allowedUserIdsForAdminAccessCount AS VARCHAR (20)) + ' = 0
		OR
		Users_Deleted.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) ';
        END	

    IF @userStatus IS NOT NULL
        BEGIN
            SET @Query = N'
			DROP TABLE IF EXISTS #SensitiveUDFValues;

			' + CASE WHEN LEN(@SensitiveUdfHeaderColumnName) > 0 THEN 
		    N'
		    SELECT User_Id, ' + @SensitiveUdfHeaderColumnName + '
		    INTO #SensitiveUDFValues
		    FROM (
		        SELECT usm.User_Id, fmd.Field_Name, 
		               CASE 
		                   WHEN fmd.field_type = ''String'' THEN usm.Field_Value
		                   ELSE udlm.List_Item_Value
		               END AS Field_Value
		        FROM User_Sensitive_Meta_Data usm
		        JOIN Organisation_Meta_Data_Definitions_Sensitive fmd ON usm.Field_Id = fmd.Field_Id
		        LEFT JOIN User_Defined_Fields_List_Master udlm 
		            ON fmd.field_type = ''List'' 
		            AND usm.Field_Value = CAST(udlm.List_Item_Id AS VARCHAR)
		        INNER JOIN Users u on u.user_Id = usm.user_Id
		    ) AS SourceTable
		    PIVOT (
		        MAX(Field_Value)
		        FOR Field_Name IN (' + @SensitiveUdfHeaderColumnName + ')
		    ) AS PivotTable;' 
		ELSE 
		    N''
		END
		+
	'select
	'+ IIF(@includeUserId = 1, 'Users.User_Id as [Id],', '') +'
	'+ IIF(@includeUserProfilePic = 1, 'Users.Profile_Pic as [profilePic],', '') +'
	Users.Display_Name as [User Name],
	Users.First_Name as [First Name],
	Users.Last_Name as [Last Name],
	Users.User_Name as [User Id],
	Users.Email as [User Email],
	Users.Mobile_Number as [Mobile Number],
	case when Users.User_Status = 1 then ''Active'' when Users.User_Status = 2 then ''Inactive'' when Users.User_Status = 3 then ''Locked'' when Users.User_Status = 4 then ''Guest'' else ''Active'' end as Status,
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Users.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Created On],
	CAST(SWITCHOFFSET(Users.Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Modified Date],
	CAST(SWITCHOFFSET(Login_Time,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
			AND @includePreferredLanguage = 1, 'case when Users.User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDeactivatedOn = 1
            AND @includeDates = 1, 'case when Users.User_Status = 1 OR Users.User_Status = 4 then null when Users.User_Status = 2 OR Users.User_Status = 3 then Isnull(CAST(SWITCHOFFSET(Deactivation_on,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME), CAST(SWITCHOFFSET(Users.Updated_on,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)) else null end as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName +
	CASE WHEN @SensitiveUdfHeaderColumnName IS NOT NULL AND LEN(@SensitiveUdfHeaderColumnName) > 0 
     THEN ',' + @SensitiveUdfHeaderColumnName 
     ELSE '' END + '
	from Users
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id', '') + '
	left join #tblUserManagerSummary on Users.User_Id = #tblUserManagerSummary.User_Id
	left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users.User_Preferred_language = Constants_Language.Disprz_Language_code
	left join #tblUserStatusLog on  Users.User_Id = #tblUserStatusLog.User_Id ' +
	CASE WHEN @SensitiveUdfHeaderColumnName IS NOT NULL AND LEN(@SensitiveUdfHeaderColumnName) > 0 
     THEN ' left join #SensitiveUDFValues suv on Users.User_Id = suv.User_Id' 
     ELSE '' END + '
	where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and
	(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) AND Users.User_Status in ( select value from openjson(''' + @userStatus + '''))
	' + IIF (@includeDeletedUser = 1, 'union ' + @DeletedUsersQuery + '', '') + '
	order by ' + IIF (@columnEncryptionEnabled = 1, 'CAST(SWITCHOFFSET(Users.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)', 'Users.Display_Name ')
            EXECUTE (@Query);
        END
    ELSE
        BEGIN
            IF @includeDeletedUser = 1
                BEGIN
                    SET @DeletedUsersQuery = @DeletedUsersQuery + ' order by ' + IIF (@columnEncryptionEnabled = 1, 'CAST(SWITCHOFFSET(Users_DELETED.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)', 'Users_Deleted.Display_Name ');
		    EXEC(@DeletedUsersQuery)
                END
        END
END

GO
---- End of Script 12


CREATE OR ALTER PROCEDURE GetUserUdfDetails
@userIds VARCHAR(MAX),
@toIncludeSensitiveFields BIT = 0
AS  
  
BEGIN  

--DROP TABLE IF EXISTS #tblUserIds
  
CREATE TABLE #tblUserIds
(
	User_Id INT
)

INSERT INTO #tblUserIds
SELECT VALUE FROM OPENJSON(@userIds)

DECLARE @UdfSummaryColumnName NVARCHAR(MAX)
DECLARE @UdfSummaryColumnNameWithCast NVARCHAR(MAX)

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @UdfSummaryColumnNameWithCast = ISNULL(@UdfSummaryColumnNameWithCast + ', ','') 
		+ columnName
FROM (SELECT Field_Id,'CAST(COALESCE(' + case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ','''') AS NVARCHAR(250)) AS ' + case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

DECLARE @Query NVARCHAR(MAX)
SET @Query = 
'
SELECT
omdd.Field_Id as fieldId,
Field_Name as fieldName,
Field_Value as fieldValue,
Field_Type as fieldType,
User_Id as userId
FROM
Organisation_Meta_Data_Definitions_Collection omdd
INNER JOIN
(
	SELECT
	User_Id,
	CAST(REPLACE(REPLACE(Field_ID,''List_Item_Value_'',''''),''Field_Value_'','''') AS INT) AS Field_Id,
	Field_Value
	FROM
	(
		SELECT UDF_Summary.User_Id,' + @UdfSummaryColumnNameWithCast + ' from UDF_Summary 
		INNER JOIN #tblUserIds ON UDF_Summary.User_Id = #tblUserIds.User_Id
	)p
	UNPIVOT
	(
		Field_Value FOR Field_ID IN (' + @UdfSummaryColumnName + ')
	)unpvt
)udf
ON omdd.Field_Id = udf.Field_Id
union
select 
omdd.Field_Id as fieldId,
Field_Name as fieldName,
Field_Value as fieldValue,
Field_Type as fieldType,
u.User_Id as userId
from 
Organisation_Meta_Data_Definitions_Collection omdd
inner join User_Sensitive_Meta_Data usmd on usmd.Field_Id = omdd.Field_ID
inner join #tblUserIds u on u.User_Id = usmd.User_Id
where @toIncludeSensitiveFields = 1
'

EXEC sp_executesql @Query, N'@toIncludeSensitiveFields BIT', @toIncludeSensitiveFields

END    


GO
---- End of Script 13


/****** Object:  StoredProcedure [dbo].[InsertUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[InsertUserDefinedField]
GO
/****** Object:  StoredProcedure [dbo].[InsertUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE PROCEDURE [dbo].[InsertUserDefinedField]
	@fieldType NVARCHAR(100),
	@fieldName NVARCHAR(300),
	@isMandatory BIT,
	@allowedValues NVARCHAR(max),
	@isSaveAPI BIT = 0,
	@isSensitive BIT = 0
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		DECLARE @fieldId INT
		DECLARE @insertedListItemIds TABLE(listItemId INT,listItemValue NVARCHAR(1000));

		INSERT INTO Organisation_Meta_Data_Definitions_Collection(Field_Name,Field_Type,Updated_On,Is_Mandatory, Is_Sensitive)
			VALUES (@fieldName,@fieldType,GETUTCDATE(),@isMandatory, @isSensitive)

		SET @fieldId = @@IDENTITY

		IF @fieldType = 'List'
		BEGIN
			INSERT INTO User_Defined_Fields_List_Master(Field_ID,List_Item_Value,List_Item_Condition,Updated_On)
			OUTPUT INSERTED.List_Item_Id,INSERTED.List_Item_Value Into @insertedListItemIds(listItemId,listItemValue)
				SELECT @fieldId,listItemValue,listItemCondition,GETUTCDATE() FROM 
				OPENJSON(@allowedValues,'$') 
				WITH 
				(
					listItemValue nvarchar(1000) '$.listItemValue',listItemCondition nvarchar(MAX) '$.listItemCondition'
				)
		END;		
		IF @isSaveAPI <> 1
		BEGIN
			--The [User_Meta_Data] Trigger is not be triggered for the insertion of new User. So added the context_info to avoid performance issue of triggering for all users.
			DECLARE @cntx VARBINARY (50)
			SET @cntx = CAST('ExcludeTrigger' AS  VARBINARY(50))
			SET CONTEXT_INFO @cntx
			IF @isSensitive = 1
			BEGIN
				INSERT INTO User_Sensitive_Meta_Data(User_Id,Field_Id,Field_Value,Updated_On) SELECT User_Id,@fieldId,'',GETUTCDATE() FROM Users
			END
			ELSE
			BEGIN
				INSERT INTO User_Meta_Data(User_Id,Field_Id,Field_Value,Updated_On) SELECT User_Id,@fieldId,'',GETUTCDATE() FROM Users
			END
			SET CONTEXT_INFO 0x0; --RESET the Context
		END		
		IF @fieldType = 'List'
		BEGIN
			IF EXISTS(SELECT listItemId from @insertedListItemIds)
			BEGIN
				SELECT @fieldId as fieldID,listItemId,listItemValue FROM @insertedListItemIds   -- This is to return the newly generated Field_Id and List_Item_Id to the client
			END
			ELSE
			BEGIN
				SELECT @fieldId as fieldID
			END
		END
		ELSE
		BEGIN
			SELECT @fieldId as fieldID
		END;
	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	SET CONTEXT_INFO 0x0; --RESET the Context
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO
---- End of Script 14


/****** Object:  StoredProcedure [dbo].[InsertUserDefinedFieldsFromJsonInput]    Script Date: 25-02-2023 11:03:30 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

--------


CREATE OR ALTER PROCEDURE [dbo].[InsertUserDefinedFieldsFromJsonInput]
	@userId INT,
	@inputJson NVARCHAR(MAX),
	@toIncludeSensitiveFields BIT = 0
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		--DROP TABLE IF EXISTS #tblUdfDetails
		--DROP TABLE IF EXISTS #insertedListItemIds
		--DROP TABLE IF EXISTS #tblUserUdfs

	
		CREATE TABLE #tblUdfDetails
		(
		fieldId INT,
		fieldName NVARCHAR(300),
		fieldType NVARCHAR(100),
		fieldValue NVARCHAR(300),
		listItemId NVARCHAR(300),
		fieldText NVARCHAR(300),
		isSensitive BIT
		)

		CREATE TABLE #insertedListItemIds
		(
		fieldId INT,
		listItemId INT,
		listItemValue NVARCHAR(1000)
		)

		CREATE TABLE #tblUserUdfs
		(
		fieldId INT,
		fieldName NVARCHAR(300),
		fieldValue NVARCHAR(300),
		fieldType NVARCHAR(100),
		userId INT
		)

		DECLARE @userIds VARCHAR(MAX) = '[' + CAST(@userId AS VARCHAR(10)) + ']'
		INSERT INTO #tblUserUdfs
		exec GetUserUdfDetails @userIds, @toIncludeSensitiveFields

		INSERT INTO #tblUdfDetails
		SELECT 
		(
			select Field_Id from Organisation_Meta_Data_Definitions_Collection where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))
		) as fieldId,
		fieldName,
		(
			select Field_Type from Organisation_Meta_Data_Definitions_Collection where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))
		) as fieldType,
		fieldValue,
		(
			case when ISNULL(fieldValue,'') = '' then ''
			when (select Field_Type from Organisation_Meta_Data_Definitions_Collection where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))) = 'List'
			then
				(
					select TOP 1 cast(List_Item_Id as NVARCHAR(300)) from User_Defined_Fields_List_Master where Field_Id =
					(
						select Field_Id from Organisation_Meta_Data_Definitions_Collection where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))
					) 
					and List_Item_Value =  RTRIM(LTRIM(fieldValue))
				)
			else
			null
			end
		) as listItemId,
		'',
		isSensitive
		FROM OPENJSON(@inputJson) 
		WITH
		(
			fieldId INT '$.fieldId',
			fieldName NVARCHAR(300) '$.fieldName',
			fieldValue NVARCHAR(300) '$.fieldValue',
			isSensitive BIT '$.isSensitive'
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
			Is_Mandatory as isMandatory,
			omdd.Is_Sensitive as isSensitive
			from Organisation_Meta_Data_Definitions_Collection omdd
			left join #tblUdfDetails on omdd.Field_ID = #tblUdfDetails.fieldId
			where @toIncludeSensitiveFields = 1 or omdd.Is_Sensitive = 0
		END
		ELSE
		BEGIN
			select 
			omdd.Field_Id as fieldId,
			Field_Name as fieldName,
			Field_Type as fieldType,
			ISNULL(
			(
				case when Field_Type = 'String' then 
				(
					ISNULL
					(
						(
							select fieldValue from #tblUdfDetails where fieldId = omdd.Field_Id 
						),
						(
							select fieldValue from #tblUserUdfs where fieldId = omdd.Field_ID
						)
					)
				)
				else 
				(
					ISNULL
					(
						(
							select listItemId from #tblUdfDetails where fieldId = omdd.Field_Id 
						),
						(
							select TOP 1 List_Item_Id from User_Defined_Fields_List_Master 
							inner join #tblUserUdfs on User_Defined_Fields_List_Master.Field_Id = #tblUserUdfs.fieldId and User_Defined_Fields_List_Master.List_Item_Value = #tblUserUdfs.fieldValue
							where fieldId = omdd.Field_ID
						)
					)
				)
				end
			)
			,'') as fieldValue,
			ISNULL(
            (
                select fieldValue from #tblUserUdfs where fieldId = omdd.Field_ID
            )
            ,'') as fieldText, -- this will return the existing list item text for the user and not the new list item ID
			Is_Mandatory as isMandatory,
			omdd.Is_Sensitive as isSensitive
			from Organisation_Meta_Data_Definitions_Collection omdd
			left join #tblUdfDetails on omdd.Field_ID = #tblUdfDetails.fieldId  
			where @toIncludeSensitiveFields = 1 or omdd.Is_Sensitive = 0
		END

		select count(1) from #insertedListItemIds
	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO
---- End of Script 15


/****** Object:  StoredProcedure [dbo].[UpdateUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[UpdateUserDefinedField]
GO
/****** Object:  StoredProcedure [dbo].[UpdateUserDefinedField]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE   PROCEDURE [dbo].[UpdateUserDefinedField]
	@fieldId INT,
	@fieldType NVARCHAR(100),
	@fieldName NVARCHAR(300),
	@isMandatory BIT,
	@isSensitive BIT
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		DECLARE @currentFieldType NVARCHAR(100)
		DECLARE @insertedListItems TABLE(listItemId INT,listItemValue NVARCHAR(1000));
		SET @currentFieldType = (SELECT Field_Type FROM Organisation_Meta_Data_Definitions_Collection WHERE Field_Id = @fieldId)

		UPDATE Organisation_Meta_Data_Definitions_Collection SET 
		Field_Name = @fieldName,
		Field_Type = @fieldType,
		Is_Mandatory = @isMandatory,
		Updated_On = GETUTCDATE(),
		Is_Sensitive = @isSensitive
		WHERE Field_Id = @fieldId

		IF @currentFieldType != @fieldType
		BEGIN
			IF @fieldType = 'String'
			BEGIN
				If @isSensitive = 1
				BEGIN
					UPDATE User_Sensitive_Meta_Data set Field_Value = 
					(SELECT TOP 1 List_Item_Value FROM User_Defined_Fields_List_Master WHERE Field_Id = @fieldId and List_Item_Id = User_Sensitive_Meta_Data.Field_Value)
					WHERE Field_Id = @fieldId and Field_Value != ''
				END
				ELSE
				BEGIN
					UPDATE User_Meta_Data set Field_Value = 
					(SELECT TOP 1 List_Item_Value FROM User_Defined_Fields_List_Master WHERE Field_Id = @fieldId and List_Item_Id = User_Meta_Data.Field_Value)
					WHERE Field_Id = @fieldId and Field_Value != ''
				END

				DECLARE @whereCondition NVARCHAR(MAX)
				SET @whereCondition = 'Where Field_Id = ' + CAST(@fieldId AS VARCHAR(20))

				EXEC InsertToDeletedTable 'Module_User_Defined_Field_Associations',@whereCondition
				DELETE FROM Module_User_Defined_Field_Associations Where Field_Id = @fieldId

				EXEC InsertToDeletedTable 'UDFS_Mapping_Field_Value_Associations',@whereCondition
				DELETE FROM UDFS_Mapping_Field_Value_Associations Where Field_Id = @fieldId

				EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereCondition
				DELETE FROM Admin_User_Data_Access_Restrictions Where Field_Id = @fieldId

				EXEC InsertToDeletedTable 'User_Defined_Fields_List_Master',@whereCondition
				DELETE FROM User_Defined_Fields_List_Master where Field_Id = @fieldId 
			END
			ELSE IF @fieldType = 'List'
			BEGIN
				IF @isSensitive = 1
				BEGIN
					INSERT INTO User_Defined_Fields_List_Master(Field_ID,List_Item_Value,List_Item_Condition,Updated_On)
					OUTPUT INSERTED.List_Item_Id,INSERTED.List_Item_Value INTO @insertedListItems(listItemId,listItemValue)
					SELECT DISTINCT @fieldId,Field_Value,'',GETUTCDATE() FROM User_Sensitive_Meta_Data WHERE Field_Id = @fieldId and Field_Value != ''

					UPDATE User_Sensitive_Meta_Data SET Field_Value =
					(SELECT TOP 1 List_Item_Id FROM User_Defined_Fields_List_Master WHERE Field_Id = @fieldId and List_Item_Value = User_Sensitive_Meta_Data.Field_Value)
					where Field_Id = @fieldId and Field_Value != ''
				END
				ELSE
				BEGIN
					INSERT INTO User_Defined_Fields_List_Master(Field_ID,List_Item_Value,List_Item_Condition,Updated_On)
					OUTPUT INSERTED.List_Item_Id,INSERTED.List_Item_Value INTO @insertedListItems(listItemId,listItemValue)
					SELECT DISTINCT @fieldId,Field_Value,'',GETUTCDATE() FROM User_Meta_Data WHERE Field_Id = @fieldId and Field_Value != ''

					UPDATE User_Meta_Data SET Field_Value =
					(SELECT TOP 1 List_Item_Id FROM User_Defined_Fields_List_Master WHERE Field_Id = @fieldId and List_Item_Value = User_Meta_Data.Field_Value)
					where Field_Id = @fieldId and Field_Value != ''
				END
				SELECT listItemId,listItemValue FROM @insertedListItems 
			END
		END;

	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO
---- End of Script 16


/****** Object:  StoredProcedure [dbo].[UpdateUsers]    Script Date: 20-02-2025 11:32:48 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[UpdateUsers]
    @usersJson NVARCHAR(MAX),
    @isPermissionsUpdate BIT,
    @canMapSkillsToUsers BIT,
    @canUpdateSkillMapping BIT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
	    DECLARE @currentTime DATETIME = GETUTCDATE();
		DECLARE @userLicenseUdfId INT;
        DECLARE @invalidPasswordCount INT = 0;
        DECLARE @roleName NVARCHAR(50) = '';
        DECLARE @activeUserStatus INT = 1;
        DECLARE @isCreatorEconomyEnabled BIT;
		DECLARE @permissionIdToDeleteJourney INT = 37;
		DECLARE @permissionIdToConfigAndSequenceJourney INT = 34;

		SELECT @userLicenseUdfId = 
                ISNULL(
                    JSON_VALUE(
                        JSON_QUERY(Setting_Value, '$.clientDefaults'),
                        '$.userLicenseConfig.userLicenceUdfId'
                    ), 
                    -1
                )
        FROM 
            Application_Settings
        WHERE 
            Setting_Id = 42;

	    -- Create a temporary table to track user status changes
        DECLARE @UpdatedUserStatus TABLE (User_Id INT, IsUserStatusChanged BIT);

        -- Create a temporary table to store parsed user data
        DECLARE @UserTemp TABLE (
            UserId INT,
            UserName NVARCHAR(300),
            FirstName NVARCHAR(255),
            LastName NVARCHAR(255),
            ProfileHeadline NVARCHAR(255),
            ProfileDescription NVARCHAR(MAX),
            Password NVARCHAR(1000),
            SaltString NVARCHAR(500),
            MobileNumber NVARCHAR(300),
            UserContexts NVARCHAR(100),
            Email NVARCHAR(300),
            OrganizationalMetaDataFields NVARCHAR(MAX),
            ProductPermissions NVARCHAR(MAX),
            IsPasswordUpdated BIT
        );

        INSERT INTO @UserTemp (UserId, UserName, FirstName, LastName, ProfileHeadline, ProfileDescription, Password, SaltString, MobileNumber, UserContexts, Email, OrganizationalMetaDataFields, ProductPermissions, IsPasswordUpdated)
        SELECT 
            UserId, LTRIM(RTRIM(UserName)), FirstName, LastName, ProfileHeadline, ProfileDescription, Password, SaltString, MobileNumber, UserContexts, Email, OrganizationalMetaDataFields, ProductPermissions, IsPasswordUpdated
        FROM OPENJSON(@usersJson)
        WITH (
            UserId INT '$.UserId',
            UserName NVARCHAR(300) '$.UserName',
            FirstName NVARCHAR(255) '$.FirstName',
            LastName NVARCHAR(255) '$.LastName',
            ProfileHeadline NVARCHAR(255) '$.ProfileHeadline',
            ProfileDescription NVARCHAR(MAX) '$.ProfileDescription',
            Password NVARCHAR(1000) '$.Password',
            SaltString NVARCHAR(500) '$.SaltString',
            MobileNumber NVARCHAR(300) '$.mobileNumber',
            UserContexts NVARCHAR(100) '$.contexts',
            Email NVARCHAR(300) '$.Email',
            OrganizationalMetaDataFields NVARCHAR(MAX) '$.organizationalMetaDataFields' AS JSON,
            ProductPermissions NVARCHAR(MAX) '$.productPermissions' AS JSON,
            IsPasswordUpdated BIT '$.IsPasswordUpdated'
        );

        -- Batch Update Users
        UPDATE u
        SET 
            u.Display_Name = COALESCE(NULLIF(COALESCE(t.FirstName, '') + ' ' + COALESCE(t.LastName, ''), ''), u.Display_Name),
            u.First_Name = COALESCE(NULLIF(t.FirstName, ''), u.First_Name),
            u.Last_Name = COALESCE(NULLIF(t.LastName, ''), u.Last_Name),
            u.User_Status = CASE WHEN u.User_Status = 4 THEN 1 ELSE u.User_Status END,
            u.Updated_On = @currentTime,
            u.Profile_Headline = COALESCE(NULLIF(t.ProfileHeadline, ''), u.Profile_Headline),
            u.Profile_Description = COALESCE(NULLIF(t.ProfileDescription, ''), u.Profile_Description),
            u.Password = COALESCE(NULLIF(t.Password, ''), u.Password),
            u.Salt_String = COALESCE(NULLIF(t.SaltString, ''), u.Salt_String),
            u.Email = COALESCE(NULLIF(t.Email, ''), u.Email),
            u.User_Contexts = COALESCE(NULLIF(t.UserContexts, ''), u.User_Contexts),
            u.Invalid_Password_Count = @invalidPasswordCount,
            u.Role_Name = COALESCE(NULLIF(@roleName, ''), u.Role_Name),
			u.Mobile_Number = COALESCE(NULLIF(t.MobileNumber, ''), u.Mobile_Number)
			OUTPUT inserted.User_Id, 
        CASE WHEN deleted.User_Status <> inserted.User_Status THEN 1 ELSE 0 END AS IsUserStatusChanged
        INTO @UpdatedUserStatus
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Id = t.UserId;

        -- Update password history if password is set and IsPasswordUpdated is true
        UPDATE UPH
        SET UPH.Updated_On = @currentTime
        FROM User_Password_History UPH
        INNER JOIN @UserTemp t
            ON UPH.User_Id = t.UserId
        WHERE UPH.Attribute_Updated = 'Password'
          AND t.IsPasswordUpdated = 1;

        DROP TABLE IF EXISTS #userAttributeChanges;
        DROP TABLE IF EXISTS #userAttributeChangesForCache;
        
        -- Create temporary tables to hold the results
        CREATE TABLE #userAttributeChanges (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        CREATE TABLE #userAttributeChangesForCache (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            FieldType NVARCHAR(100),
            FieldText NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        -- Insert results into the temporary table for userAttributeChanges only when the field value is different
        INSERT INTO #userAttributeChanges (User_Id, FieldId, InitialFieldValue, NewFieldValue, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE userMeta.FieldId != @userLicenseUdfId 
            AND existingMeta.Field_Value != userMeta.FieldValue;


        -- Insert results into the temporary table for userAttributeChangesForCache when fieldText exists and differs
        INSERT INTO #userAttributeChangesForCache (User_Id, FieldId, InitialFieldValue, NewFieldValue, FieldType, FieldText, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            userMeta.FieldType,
            userMeta.FieldText,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue',
                FieldText NVARCHAR(MAX) '$.fieldText',
                FieldType NVARCHAR(100) '$.fieldType'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE userMeta.FieldId != @userLicenseUdfId
            AND existingMeta.Field_Value != userMeta.FieldValue
            AND userMeta.FieldText IS NOT NULL 
            AND LEN(userMeta.FieldText) > 0;

        WITH UserMetaDataCTE AS (
            SELECT 
                DISTINCT
                t.UserId,
                userMeta.FieldId, 
                COALESCE(userMeta.FieldValue, '') AS FieldValue, 
                @currentTime AS Updated_On
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
                WITH (
                    FieldId INT '$.fieldId',
                    FieldValue NVARCHAR(MAX) '$.fieldValue'
                ) AS userMeta
            WHERE userMeta.FieldId != @userLicenseUdfId
        )

        -- Update existing records
        UPDATE target
        SET 
            target.Field_Value = source.FieldValue, 
            target.Updated_On = source.Updated_On
        FROM User_Meta_Data target
        INNER JOIN UserMetaDataCTE source
            ON target.User_Id = source.UserId 
            AND target.Field_Id = source.FieldId
        WHERE target.Field_Value != source.FieldValue;


        -- Update User Product Permissions
        IF @isPermissionsUpdate = 1
        BEGIN
            DELETE FROM User_Product_Permissions 
            WHERE User_Id IN (SELECT UserId FROM @UserTemp);

            INSERT INTO User_Product_Permissions (User_Id, User_Role_Permission_Id, Updated_On)
            SELECT 
                t.UserId,
                p.PermissionId, 
                @currentTime
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.ProductPermissions) 
                WITH (PermissionId INT '$.permissionId') AS p
            WHERE NOT EXISTS (
                SELECT 1 
                FROM Admin_User_Data_Access_Restrictions a 
                WHERE a.Admin_User_Id = t.UserId
                AND (p.PermissionId = @permissionIdToDeleteJourney OR p.PermissionId = @permissionIdToConfigAndSequenceJourney)
            );
        END;

        UPDATE up
        SET 
            up.User_Preference = JSON_MODIFY(
                ISNULL(up.User_Preference, '{}'), 
                '$.autoAssignToNewSkills', 
                @canMapSkillsToUsers
            ),
            up.Updated_On = @currentTime
        FROM User_Preference up
        INNER JOIN @UserTemp t
            ON up.User_Id = t.UserId
        WHERE @canUpdateSkillMapping = 1;

    SELECT 
        u.User_Id AS userId, 
        u.User_Name AS userName, 
        u.User_Contexts AS Contexts, 
        u.First_Name AS FirstName, 
        u.Last_Name AS LastName, 
        u.Password, 
    	u.Salt_String AS SaltString,
        u.Display_Name AS UserFullName, 
        u.User_Status AS userStatus, 
        u.Mobile_Number AS mobileNumber,
    	u.Email AS email,
    	u.Organization_Identifier AS dbPointer,
    	u.Profile_Pic AS userImage,
    	ut.OrganizationalMetaDataFields,
    	1 AS notifyUser,
    	ISNULL(usrStatus.IsUserStatusChanged, 0) AS triggerWelcomeEmail,
    	    CASE 
            WHEN EXISTS (
                SELECT 1 
                FROM #userAttributeChanges uac
                WHERE uac.User_Id = u.User_Id
            ) 
            THEN 1 ELSE 0 
        END AS isUserAttributeChanged,
        (
            SELECT 
                ua.*
            FROM #userAttributeChanges ua
            WHERE ua.User_Id = u.User_Id
            FOR JSON AUTO
        ) AS UserAttributeChanges,
        (
            SELECT 
                uac.*
            FROM #userAttributeChangesForCache uac
            WHERE uac.User_Id = u.User_Id
            FOR JSON AUTO
        ) AS UserAttributeChangesForCache
    FROM Users u
    JOIN @UserTemp ut ON u.User_Id = ut.UserId
    LEFT JOIN @UpdatedUserStatus usrStatus 
        ON u.User_Id = usrStatus.User_Id


        COMMIT;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;

GO
---- End of Script 17


/****** Object:  Trigger [TrgAfteDelete_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:07 PM ******/
DROP TRIGGER [dbo].[TrgAfteDelete_Organisation_Meta_Data_Definitions]
GO

/****** Object:  Trigger [dbo].[TrgAfteDelete_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:07 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO


CREATE TRIGGER [dbo].[TrgAfteDelete_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions_Collection]
FOR DELETE  
AS  

DECLARE @fieldId INT;  
DECLARE @Query NVARCHAR(MAX);
DECLARE @isSensitive BIT;

select @fieldId = Field_ID, @isSensitive = Is_Sensitive from DELETED

If @isSensitive = 0
BEGIN
	DECLARE @ColumnName VARCHAR(MAX)

	SET @Query = 'DROP INDEX IF EXISTS NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary'
	EXEC(@Query)
	
	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + ',List_Item_Value_' + cast(@fieldId as varchar(10)) 
	
	SET @Query = N'
				ALTER TABLE UDF_Summary
				DROP COLUMN
				'
				+ @ColumnName
	
	EXEC(@Query)
END


GO

ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_Collection] ENABLE TRIGGER [TrgAfteDelete_Organisation_Meta_Data_Definitions]
GO


---- End of Script 18


CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsertAndUpdate_User_Meta_Data] ON [dbo].[User_Meta_Data]
FOR INSERT,UPDATE  
AS  

DECLARE @userId INT;  
DECLARE @fieldId INT; 
DECLARE @fieldType NVARCHAR(5); 
DECLARE @fieldValue NVARCHAR(300); 
DECLARE @Query AS NVARCHAR(MAX);
--The [User_Meta_Data] Trigger is not be triggered for the insertion of new User. So added the context_info to avoid performance issue of triggering for all users.
DECLARE @cntx VARCHAR(14)
SET @cntx = CAST(CONTEXT_INFO() AS  VARCHAR(14))
IF  @cntx = 'ExcludeTrigger'
BEGIN 
 SET CONTEXT_INFO 0x0; 
 RETURN
END

DECLARE umd_trg_cursor CURSOR LOCAL FOR 
SELECT User_Id,INSERTED.Field_Id,Field_Type,Field_Value from Organisation_Meta_Data_Definitions_Collection inner join INSERTED  on Organisation_Meta_Data_Definitions_Collection.Field_ID = INSERTED.Field_Id

OPEN umd_trg_cursor  
FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF NOT EXISTS (select User_Id from UDF_Summary where User_Id = @userId)
	BEGIN
	
		SET @Query = 'INSERT INTO UDF_Summary(User_Id) values (' + cast(@userId as varchar(10)) + ')'
		EXEC(@Query)
	END

	IF @fieldValue <> ''
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = N''' + REPLACE(@fieldValue,'''','''''') + ''' where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = (
					select NULLIF(User_Defined_Fields_List_Master.List_Item_Value,'''') from User_Defined_Fields_List_Master
					where Field_Id = ' + cast(@fieldId as varchar(10)) + 
					' and List_Item_Id = ' + @fieldValue + '
				) where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END
	ELSE
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = null where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = null where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END

	FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue
END

CLOSE umd_trg_cursor  
DEALLOCATE umd_trg_cursor 

GO

ALTER TABLE [dbo].[User_Meta_Data] ENABLE TRIGGER [TrgAfterInsertAndUpdate_User_Meta_Data]
GO


---- End of Script 19


/****** Object:  Trigger [TrgAfterInsert_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:24 PM ******/
DROP TRIGGER [dbo].[TrgAfterInsert_Organisation_Meta_Data_Definitions]
GO

/****** Object:  Trigger [dbo].[TrgAfterInsert_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:24 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO


CREATE TRIGGER [dbo].[TrgAfterInsert_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions_Collection]
FOR INSERT  
AS  

DECLARE @fieldId INT;  
DECLARE @fieldType NVARCHAR(50);  
DECLARE @Query NVARCHAR(MAX);
DECLARE @isSensitive BIT;

select @fieldId = Field_ID,@fieldType = Field_Type,@isSensitive = Is_Sensitive  from INSERTED

If @isSensitive = 0
BEGIN
	DECLARE @ColumnName VARCHAR(MAX)

	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'String' then ' NVARCHAR(150)' else ' INT' end + ',List_Item_Value_' + cast(@fieldId as varchar(10)) +' NVARCHAR(500)' 
	
	SET @Query = N'
				ALTER TABLE UDF_Summary
				ADD
				'
				+ @ColumnName
	
	EXEC(@Query)
	
	SET @Query = 'CREATE NONCLUSTERED INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary (' + 'Field_Value_' + cast(@fieldId as varchar(10)) + ') INCLUDE(List_Item_Value_' + cast(@fieldId as varchar(10)) + ')'
	EXEC(@Query)
END
  
GO

ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_Collection] ENABLE TRIGGER [TrgAfterInsert_Organisation_Meta_Data_Definitions]
GO


---- End of Script 20


/****** Object:  Trigger [TrgAfterUpdate_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:40 PM ******/
DROP TRIGGER [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions]
GO

/****** Object:  Trigger [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:40 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


-- DIS-3503 When a udf name is renamed all the values are coming as empty in user dump

CREATE TRIGGER [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions_Collection]
FOR UPDATE  
AS  

DECLARE @fieldId INT;  
DECLARE @fieldType NVARCHAR(50);  
DECLARE @oldFieldId INT;  
DECLARE @oldFieldType NVARCHAR(50);  
DECLARE @Query NVARCHAR(MAX);
DECLARE @isSensitive BIT;

select @fieldId = Field_ID,@fieldType = Field_Type, @isSensitive = Is_Sensitive  from INSERTED
select @oldFieldId = Field_ID,@oldFieldType = Field_Type  from DELETED

IF @isSensitive = 0 AND @fieldType <> @oldFieldType
BEGIN

	SET @Query = 'DROP INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary'
	EXEC(@Query)

	SET @Query = 'ALTER TABLE UDF_Summary DROP COLUMN Field_Value_' + cast(@fieldId as varchar(10)) + ',List_Item_Value_' + cast(@fieldId as varchar(10))
	EXEC(@Query)

	DECLARE @ColumnName VARCHAR(MAX)

	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'String' then ' NVARCHAR(150)' else ' INT' end + ',List_Item_Value_' + cast(@fieldId as varchar(10)) +' NVARCHAR(500)' 

	SET @Query = N'
				ALTER TABLE UDF_Summary
				ADD
				'
				+ @ColumnName

	EXEC(@Query)

	SET @Query = 'CREATE NONCLUSTERED INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary (' + 'Field_Value_' + cast(@fieldId as varchar(10)) + ') INCLUDE(List_Item_Value_' + cast(@fieldId as varchar(10)) + ')'
	EXEC(@Query)

END

GO

ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_Collection] ENABLE TRIGGER [TrgAfterUpdate_Organisation_Meta_Data_Definitions]
GO


---- End of Script 21


--Script for cleaning up Duplicate Run Data and Adding Unique constraint for Run Entity 

--Deleting Duplicate Runs 
 DECLARE @EvaluationRunsAffectedRows INT = 0;
 DROP TABLE IF EXISTS #tmpEvaluationDetails

 CREATE TABLE #tmpEvaluationDetails
 (
     evaluation_Id int,
     evaluation_Run_Id int NULL,
     evaluation_Type int
 );

WITH DuplicateRuns AS (
    SELECT 
        Evaluation_Run_Id,
        ROW_NUMBER() OVER (PARTITION BY Evaluation_Run_Entity_Id ORDER BY Audience_Completed DESC) AS RowNum
    FROM Evaluation_Runs
	WHERE Evaluation_Run_Entity_Id IS NOT NULL 
)
INSERT INTO #tmpEvaluationDetails
SELECT er.evaluation_Id as evaluation_Id, er.evaluation_Run_Id as evaluation_Run_Id, e.Evaluation_Type as evaluation_Type FROM Evaluation_Runs er
JOIN Evaluations e ON e.Evaluation_Id = er.evaluation_Id
WHERE Evaluation_Run_Id IN (
    SELECT Evaluation_Run_Id
    FROM DuplicateRuns
    WHERE RowNum > 1
) AND Evaluation_Type = 1;


IF EXISTS (
	SELECT TOP 1 1
	FROM #tmpEvaluationDetails
)
BEGIN
--Delete Runs
 INSERT INTO Evaluation_Aggregations_Deleted
        (Evaluation_Aggregation_Id, Evaluation_Id, Evaluation_Run_Id,
        Evaluation_Question_Id, External_Question_Id, Aggregation_Type,
        Aggregation_Value, Choices, Updated_On)
 SELECT Evaluation_Aggregation_Id, ea.Evaluation_Id, ea.Evaluation_Run_Id,
        Evaluation_Question_Id, External_Question_Id, Aggregation_Type,
        Aggregation_Value, Choices, Updated_On
 FROM Evaluation_Aggregations ea
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )
 DELETE ea
 FROM Evaluation_Aggregations ea
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )

 INSERT INTO Evaluation_Responses_Deleted
        (Evaluation_Response_Id, Evaluation_Id, Evaluation_Run_Id,
        Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Question_Id,
        External_Question_Id, Points, Yes_Or_No, Choice, Response_Text, Updated_On)
 SELECT Evaluation_Response_Id, er.Evaluation_Id, er.Evaluation_Run_Id,
        Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Question_Id,
        External_Question_Id, Points, Yes_Or_No, Choice, Response_Text, Updated_On
 FROM Evaluation_Responses er
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id )
 DROP TABLE IF EXISTS #ResponseIds
 SELECT er.Evaluation_Response_Id INTO #ResponseIds
 FROM Evaluation_Responses er
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id )
 DELETE
 FROM Evaluation_Responses
 WHERE
     Evaluation_Response_Id IN (SELECT Evaluation_Response_Id FROM #ResponseIds);
 DELETE
 FROM File_Attachments
 WHERE
     Attachment_Context_Type = 22 AND
     Attachment_Context_Id IN (SELECT Evaluation_Response_Id FROM #ResponseIds);


 INSERT INTO Evaluation_Audiences_Deleted
        (Evaluation_Audience_Id, Evaluation_Id, Evaluation_Run_Id,
        Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Category,
        Evaluation_Status, Updated_On, Evaluation_End_Date, Feedback_Skills_Score,Started_On)
 SELECT Evaluation_Audience_Id, ea.Evaluation_Id, ea.Evaluation_Run_Id,
        Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Category,
        Evaluation_Status, Updated_On, Evaluation_End_Date, Feedback_Skills_Score,Started_On
 FROM Evaluation_Audiences ea
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )

 DELETE ea
 FROM Evaluation_Audiences ea
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )

 INSERT INTO Evaluation_Runs_Deleted
        (Evaluation_Run_Id, Evaluation_Id, Evaluation_Run_Entity_Id,
        Evaluation_Run_Description, Evaluation_Run_Type, Evaluation_Run_Launch_Date,
        Audience_Count, Audience_Completed, Updated_On, Locale_Text,
        Administred_To, User_Attributes, Evaluation_End_Date)
 SELECT er.Evaluation_Run_Id, er.Evaluation_Id, Evaluation_Run_Entity_Id,
        Evaluation_Run_Description, Evaluation_Run_Type, Evaluation_Run_Launch_Date,
        Audience_Count, Audience_Completed, Updated_On, Locale_Text,
        Administred_To, User_Attributes, Evaluation_End_Date
 FROM Evaluation_Runs er
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id )
 DELETE er
 FROM Evaluation_Runs er
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id );

 SET @EvaluationRunsAffectedRows = @@ROWCOUNT

 DELETE eai
 FROM Evaluation_Audiences_Import eai
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = eai.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 INSERT INTO Evaluation_Questions_Deleted
        (Evaluation_Question_Id, External_Question_Id, Evaluation_Id,
        Evaluation_Category, Evaluation_Question, Evaluation_Question_Type,
        Points, Choices, Group_Name, Updated_On, Locale_Text)
 SELECT DISTINCT Evaluation_Question_Id, External_Question_Id, eq.Evaluation_Id,
        Evaluation_Category, Evaluation_Question, Evaluation_Question_Type,
        Points, Choices, Group_Name, Updated_On, Locale_Text
 FROM Evaluation_Questions eq
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = eq.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 DROP TABLE IF EXISTS #QuestionIds
 SELECT eq.Evaluation_Question_Id INTO #QuestionIds
 FROM Evaluation_Questions eq
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = eq.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 DELETE FROM File_Attachments
 WHERE
     Attachment_Context_Type = 21 AND
     Attachment_Context_Id IN (SELECT Evaluation_Question_Id FROM #QuestionIds);

 DELETE EQ
 FROM Evaluation_Questions EQ
 INNER JOIN #QuestionIds Q ON EQ.Evaluation_Question_Id = Q.Evaluation_Question_Id

 INSERT INTO Evaluations_Deleted
        (Evaluation_Id, Evaluation_Name, Status, Evaluation_Type,
        Evaluation_Entity_Id, Evaluation_Sub_Entity_Id, Evaluation_Recurrence,
        TypeFormId, Created_On, Updated_On, Locale_Text, Is_Scoring_Enabled, Is_Question_Attachement_Allowed, Is_Response_Attachement_Allowed)
 SELECT DISTINCT e.Evaluation_Id, Evaluation_Name, Status, e.Evaluation_Type,
        Evaluation_Entity_Id, Evaluation_Sub_Entity_Id, Evaluation_Recurrence,
        TypeFormId, Created_On, Updated_On, Locale_Text, Is_Scoring_Enabled, Is_Question_Attachement_Allowed, Is_Response_Attachement_Allowed
 FROM Evaluations e
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = e.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 DELETE e
 FROM Evaluations e
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = e.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 SELECT @EvaluationRunsAffectedRows
 UNION ALL
 SELECT @@ROWCOUNT

END


--Adding Unique Index
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'UK_idx_Evaluation_Runs_Evaluation_Id_And_Evaluation_Run_Entity_Id'
      AND object_id = OBJECT_ID('dbo.Evaluation_Runs')
)
BEGIN
    CREATE UNIQUE INDEX UK_idx_Evaluation_Runs_Evaluation_Id_And_Evaluation_Run_Entity_Id
    ON dbo.Evaluation_Runs(Evaluation_Id, Evaluation_Run_Entity_Id)
    WHERE Evaluation_Run_Entity_Id IS NOT NULL;
END
GO
---- End of Script 22


DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'ojt_pointers' 
                   AND column_name = 'feedback_type') THEN
        ALTER TABLE ojt_pointers 
        ADD COLUMN feedback_type INT NOT NULL DEFAULT 1;
    END IF;
    
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'ojt_pointers' 
               AND column_name = 'rule_type'
               AND is_nullable = 'NO') THEN
        ALTER TABLE ojt_pointers 
        ALTER COLUMN rule_type DROP NOT NULL;
    END IF;
    
    IF EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'ojt_pointers' 
               AND column_name = 'feedback_type'
               AND column_default IS NOT NULL) THEN
        ALTER TABLE ojt_pointers 
        ALTER COLUMN feedback_type DROP DEFAULT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'evaluation_responses' 
                   AND column_name = 'feedback') THEN
        ALTER TABLE evaluation_responses 
        ADD COLUMN feedback TEXT NULL;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'evaluation_responses_deleted' 
                   AND column_name = 'feedback') THEN
        ALTER TABLE Evaluation_Responses_deleted 
        ADD COLUMN feedback TEXT NULL;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'ojt_responses_histories' 
                   AND column_name = 'feedback') THEN
        ALTER TABLE ojt_responses_histories 
        ADD COLUMN feedback TEXT NULL;
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.table_constraints
                   WHERE constraint_name = 'chk_rule_type_required'
                   AND table_name = 'ojt_pointers') THEN
        ALTER TABLE ojt_pointers 
        ADD CONSTRAINT chk_rule_type_required 
        CHECK (feedback_type <> 1 OR (feedback_type = 1 AND rule_type IS NOT NULL));
    END IF;
END $$;
---- End of Script 23


-- Adding new table Proficiency_Scale
IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES 
                WHERE TABLE_SCHEMA = 'dbo' 
                AND TABLE_NAME = 'Proficiency_Scale' 
              )
BEGIN 
CREATE TABLE Proficiency_Scale (
    Proficiency_Scale_Code CHAR(3) NOT NULL,
    Proficiency_Scale_Name NVARCHAR(150) NOT NULL,
    Is_Active BIT NOT NULL DEFAULT 0,
    PRIMARY KEY (Proficiency_Scale_Code)
);

END;

IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES 
                WHERE TABLE_SCHEMA = 'dbo' 
                AND TABLE_NAME = 'Competency_Levels_Master' 
              )
BEGIN 
CREATE TABLE Competency_Levels_Master(
    Proficiency_Scale_Code CHAR(3) NOT NULL,
    Level_Number INT NOT NULL,
    Level_Name NVARCHAR(150) NOT NULL,
    Level_Description NVARCHAR(MAX) NOT NULL,
    Min_Score DECIMAL(5,2) NOT NULL,
    PRIMARY KEY (Proficiency_Scale_Code,Level_Number)
);

END;
    -- Adding the foreign key constraint for Competency_Levels_Master Table
IF NOT EXISTS (
    SELECT 1 
    FROM sys.foreign_keys
    WHERE name = 'FK_Competency_L_M_Proficiency_Scale'
      AND parent_object_id = OBJECT_ID('dbo.Competency_Levels_Master')
)
BEGIN

    ALTER TABLE [dbo].[Competency_Levels_Master]
    ADD CONSTRAINT FK_Competency_L_M_Proficiency_Scale
    FOREIGN KEY (Proficiency_Scale_Code)
    REFERENCES [dbo].[Proficiency_Scale] (Proficiency_Scale_Code);
END;

-- Altering the skills table to add the column
IF NOT EXISTS (SELECT 1 from INFORMATION_SCHEMA.COLUMNS
                WHERE TABLE_SCHEMA = 'dbo'
                AND TABLE_NAME= 'Skills'
                AND COLUMN_NAME = 'Proficiency_Scale_Code'
              )
BEGIN

    ALTER TABLE [dbo].[Skills]
    ADD Proficiency_Scale_Code CHAR(3) NULL;

END
-- Altering the skills deleted table to add the column
IF NOT EXISTS (SELECT 1 from INFORMATION_SCHEMA.COLUMNS
                WHERE TABLE_SCHEMA = 'dbo'
                AND TABLE_NAME= 'Skills_DELETED'
                AND COLUMN_NAME = 'Proficiency_Scale_Code'
              )
BEGIN

    ALTER TABLE [dbo].[Skills_DELETED]
    ADD Proficiency_Scale_Code CHAR(3) NULL;

END
    -- Adding the foreign key constraint for Skills Table
IF NOT EXISTS (
    SELECT 1 
    FROM sys.foreign_keys
    WHERE name = 'FK_Skills_Proficiency_Scale'
      AND parent_object_id = OBJECT_ID('dbo.Skills')
)
BEGIN

    ALTER TABLE [dbo].[Skills]
    ADD CONSTRAINT FK_Skills_Proficiency_Scale
    FOREIGN KEY (Proficiency_Scale_Code)
    REFERENCES [dbo].[Proficiency_Scale] (Proficiency_Scale_Code);
END;
    -- Adding the foreign key constraint for Skills_Deleted Table
IF NOT EXISTS (
    SELECT 1 
    FROM sys.foreign_keys
    WHERE name = 'FK_Skills_Deleted_Proficiency_Scale'
      AND parent_object_id = OBJECT_ID('dbo.Skills_DELETED')
)
BEGIN

    ALTER TABLE [dbo].[Skills_DELETED]
    ADD CONSTRAINT FK_Skills_Deleted_Proficiency_Scale
    FOREIGN KEY (Proficiency_Scale_Code)
    REFERENCES [dbo].[Proficiency_Scale] (Proficiency_Scale_Code);
END;
---- End of Script 24


-- Create Proficiency_Scale table if it doesn't exist
CREATE TABLE IF NOT EXISTS Proficiency_Scale (
    Proficiency_Scale_Code CHAR(3) NOT NULL,
    Proficiency_Scale_Name VARCHAR(150) NOT NULL,
    Is_Active BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (Proficiency_Scale_Code)
);

-- Create Competency_Levels_Master table if it doesn't exist
CREATE TABLE IF NOT EXISTS Competency_Levels_Master (
    Proficiency_Scale_Code CHAR(3) NOT NULL,
    Level_Number INTEGER NOT NULL,
    Level_Name VARCHAR(150) NOT NULL,
    Level_Description TEXT NOT NULL,
    Min_Score DECIMAL(5,2) NOT NULL,
    PRIMARY KEY (Proficiency_Scale_Code, Level_Number)
);

-- Add foreign key if it doesn't exist for Competency_Levels_Master
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_competency_l_m_proficiency_scale'
    ) THEN
        ALTER TABLE Competency_Levels_Master
        ADD CONSTRAINT fk_competency_l_m_proficiency_scale
        FOREIGN KEY (Proficiency_Scale_Code)
        REFERENCES Proficiency_Scale (Proficiency_Scale_Code);
    END IF;
END $$;

-- Add column Proficiency_Scale_Code to Skills if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_name = 'skills'
          AND column_name = 'proficiency_scale_code'
    ) THEN
        ALTER TABLE Skills
        ADD COLUMN Proficiency_Scale_Code CHAR(3);
    END IF;
END $$;

-- Add column Proficiency_Scale_Code to Skills_DELETED if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_name = 'skills_deleted'
          AND column_name = 'proficiency_scale_code'
    ) THEN
        ALTER TABLE Skills_DELETED
        ADD COLUMN Proficiency_Scale_Code CHAR(3);
    END IF;
END $$;

-- Add foreign key to Skills if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_skills_proficiency_scale'
    ) THEN
        ALTER TABLE Skills
        ADD CONSTRAINT fk_skills_proficiency_scale
        FOREIGN KEY (Proficiency_Scale_Code)
        REFERENCES Proficiency_Scale (Proficiency_Scale_Code);
    END IF;
END $$;

-- Add foreign key to Skills_DELETED if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_skills_deleted_proficiency_scale'
    ) THEN
        ALTER TABLE Skills_DELETED
        ADD CONSTRAINT fk_skills_deleted_proficiency_scale
        FOREIGN KEY (Proficiency_Scale_Code)
        REFERENCES Proficiency_Scale (Proficiency_Scale_Code);
    END IF;
END $$;
---- End of Script 25


IF (
    SELECT ISJSON(JSON_QUERY(Setting_Value, '$.lxpOnboardingConfiguration'))
    FROM Application_settings
    WHERE Setting_Id = 42
) = 1
BEGIN    
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(
		JSON_MODIFY(
			Setting_Value,
			'$.lxpOnboardingConfiguration.canPickInterestSkills',
			CAST(0 AS BIT)
		),
		'$.lxpOnboardingConfiguration.hidePrioritizationStep',
		CAST(0 AS BIT)
	)
WHERE Setting_Id = 42;
END
GO
---- End of Script 26


BEGIN TRY
    -- Start the transaction
    BEGIN TRANSACTION;

    BEGIN
        -- Check if the column 'Is_Sensitive' exists in the table
        IF NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.COLUMNS 
                       WHERE table_name = 'Organisation_Meta_Data_Definitions_Collection' 
                       AND column_name = 'Is_Sensitive')
        BEGIN
            -- Add the column 'Is_Sensitive' if it doesn't exist
            ALTER TABLE Organisation_Meta_Data_Definitions
            ADD Is_Sensitive BIT NOT NULL CONSTRAINT DF_User_Sensitive_Default_Constraint DEFAULT 0;

			Execute sp_rename 'Organisation_Meta_Data_Definitions', 'Organisation_Meta_Data_Definitions_Collection';

        END

		IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'User_Sensitive_Meta_Data')
		BEGIN
		CREATE TABLE User_Sensitive_Meta_Data (
			Global_Row_Id timestamp,
			User_Id int not null,
			Field_Id int not null,
			Field_Value nvarchar(300),
			Updated_On datetime default GETUTCDATE()
		)
		END
		
		
		-- Check if the index exists for Field_Id and Field_Value
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_Field_Id_Field_Value' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_Field_Id_Field_Value
		    ON user_sensitive_meta_data (Field_Id, Field_Value);
		END
		
		-- Check if the index exists for Field_Id and User_Id
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_Field_Id_User_Id' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_Field_Id_User_Id
		    ON user_sensitive_meta_data (Field_Id, User_Id);
		END
		
		-- Check if the index exists for Field_Id, User_Id, and Field_Value
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_Field_Id_User_Id_Field_Value' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_Field_Id_User_Id_Field_Value
		    ON user_sensitive_meta_data (Field_Id, User_Id, Field_Value);
		END
		
		-- Check if the index exists for User_Id
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_User_Id' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_User_Id
		    ON user_sensitive_meta_data (User_Id);
		END
		
		-- Check if the index exists for User_Id and Field_Id
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_User_Id_Field_Id' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_User_Id_Field_Id
		    ON user_sensitive_meta_data (User_Id, Field_Id);
		END
		
		 --Check if the primary key constraint already exists
		IF NOT EXISTS (SELECT * FROM sys.key_constraints WHERE name = 'PK_USR_User_Sensitive_Meta_Data' AND type = 'PK' AND parent_object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    -- Add primary key constraint (clustered index)
		    ALTER TABLE user_sensitive_meta_data
		    ADD CONSTRAINT PK_USR_User_Sensitive_Meta_Data PRIMARY KEY CLUSTERED (Global_Row_Id);
		END
		
		-- Add foreign key constraint for User_Id referencing Users(User_Id)
		ALTER TABLE user_sensitive_meta_data
		ADD CONSTRAINT FK_User_Sensitive_Meta_Data_Users
		FOREIGN KEY (User_Id)
		REFERENCES Users(User_Id)
		ON DELETE NO ACTION
		ON UPDATE NO ACTION;
		
		-- Add foreign key constraint for Field_Id referencing ORG_Meta_Data_Definitions(Field_Id)
		ALTER TABLE user_sensitive_meta_data
		ADD CONSTRAINT FK_USR_User_Sensitive_Meta_Data_ORG_Meta_Data_Definitions
		FOREIGN KEY (Field_Id)
		REFERENCES Organisation_Meta_Data_Definitions_Collection(Field_ID)
		ON DELETE NO ACTION
		ON UPDATE NO ACTION;

    END

    -- Commit the transaction if everything executes successfully
    COMMIT;

END TRY
BEGIN CATCH
    -- If an error occurs, roll back the transaction to maintain consistency
    ROLLBACK;

    -- Optionally, you can re-raise the error to see what went wrong or handle it further
    THROW;
END CATCH;

GO

CREATE OR ALTER VIEW Organisation_Meta_Data_Definitions AS
SELECT *
FROM Organisation_Meta_Data_Definitions_Collection
WHERE Is_Sensitive = 0;

GO

CREATE OR ALTER VIEW Organisation_Meta_Data_Definitions_Sensitive AS
SELECT *
FROM Organisation_Meta_Data_Definitions_Collection
WHERE Is_Sensitive = 1;

GO


-- Trigger after deletion of UDF
DROP TRIGGER [dbo].[TrgAfteDelete_Organisation_Meta_Data_Definitions]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO


CREATE TRIGGER [dbo].[TrgAfteDelete_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions_Collection]
FOR DELETE  
AS  

DECLARE @fieldId INT;  
DECLARE @Query NVARCHAR(MAX);
DECLARE @isSensitive BIT;

select @fieldId = Field_ID, @isSensitive = Is_Sensitive from DELETED

If @isSensitive = 0
BEGIN
	DECLARE @ColumnName VARCHAR(MAX)

	SET @Query = 'DROP INDEX IF EXISTS NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary'
	EXEC(@Query)
	
	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + ',List_Item_Value_' + cast(@fieldId as varchar(10)) 
	
	SET @Query = N'
				ALTER TABLE UDF_Summary
				DROP COLUMN
				'
				+ @ColumnName
	
	EXEC(@Query)
END
GO

ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_Collection] ENABLE TRIGGER [TrgAfteDelete_Organisation_Meta_Data_Definitions]
GO

-- Trigger after insertion of Organisation meta data definition (UDF)
DROP TRIGGER [dbo].[TrgAfterInsert_Organisation_Meta_Data_Definitions]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO

CREATE TRIGGER [dbo].[TrgAfterInsert_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions_Collection]
FOR INSERT  
AS  

DECLARE @fieldId INT;  
DECLARE @fieldType NVARCHAR(50);  
DECLARE @Query NVARCHAR(MAX);
DECLARE @isSensitive BIT;

select @fieldId = Field_ID,@fieldType = Field_Type,@isSensitive = Is_Sensitive  from INSERTED

If @isSensitive = 0
BEGIN
	DECLARE @ColumnName VARCHAR(MAX)

	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'String' then ' NVARCHAR(150)' else ' INT' end + ',List_Item_Value_' + cast(@fieldId as varchar(10)) +' NVARCHAR(500)' 
	
	SET @Query = N'
				ALTER TABLE UDF_Summary
				ADD
				'
				+ @ColumnName
	
	EXEC(@Query)
	
	SET @Query = 'CREATE NONCLUSTERED INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary (' + 'Field_Value_' + cast(@fieldId as varchar(10)) + ') INCLUDE(List_Item_Value_' + cast(@fieldId as varchar(10)) + ')'
	EXEC(@Query)
END
  
GO

ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_Collection] ENABLE TRIGGER [TrgAfterInsert_Organisation_Meta_Data_Definitions]
GO


-- Trigger after updation of UDF
DROP TRIGGER [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TRIGGER [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions_Collection]
FOR UPDATE  
AS  

DECLARE @fieldId INT;  
DECLARE @fieldType NVARCHAR(50);  
DECLARE @oldFieldId INT;  
DECLARE @oldFieldType NVARCHAR(50);  
DECLARE @Query NVARCHAR(MAX);
DECLARE @isSensitive BIT;

select @fieldId = Field_ID,@fieldType = Field_Type, @isSensitive = Is_Sensitive  from INSERTED
select @oldFieldId = Field_ID,@oldFieldType = Field_Type  from DELETED

IF @isSensitive = 0 AND @fieldType <> @oldFieldType
BEGIN

	SET @Query = 'DROP INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary'
	EXEC(@Query)

	SET @Query = 'ALTER TABLE UDF_Summary DROP COLUMN Field_Value_' + cast(@fieldId as varchar(10)) + ',List_Item_Value_' + cast(@fieldId as varchar(10))
	EXEC(@Query)

	DECLARE @ColumnName VARCHAR(MAX)

	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'String' then ' NVARCHAR(150)' else ' INT' end + ',List_Item_Value_' + cast(@fieldId as varchar(10)) +' NVARCHAR(500)' 

	SET @Query = N'
				ALTER TABLE UDF_Summary
				ADD
				'
				+ @ColumnName

	EXEC(@Query)

	SET @Query = 'CREATE NONCLUSTERED INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary (' + 'Field_Value_' + cast(@fieldId as varchar(10)) + ') INCLUDE(List_Item_Value_' + cast(@fieldId as varchar(10)) + ')'
	EXEC(@Query)

END

GO

ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_Collection] ENABLE TRIGGER [TrgAfterUpdate_Organisation_Meta_Data_Definitions]
GO


-- Trigger after insertion or updation of User Meta Data
CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsertAndUpdate_User_Meta_Data] ON [dbo].[User_Meta_Data]
FOR INSERT,UPDATE  
AS  

DECLARE @userId INT;  
DECLARE @fieldId INT; 
DECLARE @fieldType NVARCHAR(5); 
DECLARE @fieldValue NVARCHAR(300); 
DECLARE @Query AS NVARCHAR(MAX);
--The [User_Meta_Data] Trigger is not be triggered for the insertion of new User. So added the context_info to avoid performance issue of triggering for all users.
DECLARE @cntx VARCHAR(14)
SET @cntx = CAST(CONTEXT_INFO() AS  VARCHAR(14))
IF  @cntx = 'ExcludeTrigger'
BEGIN 
 SET CONTEXT_INFO 0x0; 
 RETURN
END

DECLARE umd_trg_cursor CURSOR LOCAL FOR 
SELECT User_Id,INSERTED.Field_Id,Field_Type,Field_Value from Organisation_Meta_Data_Definitions_Collection inner join INSERTED  on Organisation_Meta_Data_Definitions_Collection.Field_ID = INSERTED.Field_Id

OPEN umd_trg_cursor  
FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF NOT EXISTS (select User_Id from UDF_Summary where User_Id = @userId)
	BEGIN
	
		SET @Query = 'INSERT INTO UDF_Summary(User_Id) values (' + cast(@userId as varchar(10)) + ')'
		EXEC(@Query)
	END

	IF @fieldValue <> ''
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = N''' + REPLACE(@fieldValue,'''','''''') + ''' where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = (
					select NULLIF(User_Defined_Fields_List_Master.List_Item_Value,'''') from User_Defined_Fields_List_Master
					where Field_Id = ' + cast(@fieldId as varchar(10)) + 
					' and List_Item_Id = ' + @fieldValue + '
				) where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END
	ELSE
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = null where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = null where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END

	FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue
END

CLOSE umd_trg_cursor  
DEALLOCATE umd_trg_cursor 

GO

ALTER TABLE [dbo].[User_Meta_Data] ENABLE TRIGGER [TrgAfterInsertAndUpdate_User_Meta_Data]
GO


GO


BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                   WHERE User_Role_Permission_Id=152)
    BEGIN
    SET IDENTITY_INSERT Constants_Role_Permissions ON

        INSERT INTO Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            152,
            'Manage Sensitive Fields',
            'Corporate',
            'Product',
            3
        )

    SET IDENTITY_INSERT Constants_Role_Permissions OFF
   END
END
GO


---- End of Script 27
