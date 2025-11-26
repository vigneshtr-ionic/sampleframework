

/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 1/18/2023 4:42:32 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[UpdateJourneySummaryForUser]
@userIds NVARCHAR(MAX),
@journeyId INT,
@canMarkComplete bit = 1
AS
BEGIN  

DECLARE @userId INT;
DECLARE @Query NVARCHAR(MAX)

 --DECLARE @journeyId INT = 335
 --DECLARE @userIds NVARCHAR(MAX) = '1448'
 --Declare @canMarkComplete bit = 1

-- drop table if exists #tmpJourneyElement  
-- drop table if exists #tmpJourneyEvaluationInfo  
-- drop table if exists #tmpUserIds  
-- drop table if exists #tmpJourneySummary  
-- drop table if exists #tblJourneyDates


CREATE TABLE #tmpJourneyElement  
(  
 elementId INT,  
 isComplete BIT,  
 userId INT  
)  
 
CREATE TABLE #tmpJourneyEvaluationInfo  
(  
 Journey_Id INT,  
 Evaluation_Id INT,  
 Evaluation_Run_Id INT,  
 User_Id INT  
)  
 
CREATE TABLE #tmpUserIds  
(  
 userId INT  
)  

CREATE TABLE #tblJourneyDates
(
User_Id INT,
Start_Date DATETIME,
End_Date DATETIME
)

INSERT INTO #tmpUserIds  
Select CAST(value as INT) from string_split(@userIds,',')  
 
DECLARE @elementCount INT = (Select count(1) From Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)  
 
IF @elementCount > 0  
BEGIN  
-- Module Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 1 )  
 BEGIN  
  INSERT INTO #tmpJourneyElement  
  Select distinct
  jm.Learning_Item_Id,  
  ma.Is_Complete,  
  ma.User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID  
  INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1  
 END  
 -- Artifacts Detais 
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 2 )  
 BEGIN  
  INSERT INTO #tmpJourneyElement  
  Select distinct
  jm.Learning_Item_Id,  
  aa.Is_Complete,  
  aa.User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id  
  INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id  
  INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2  
 END  
 -- Evaluation Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 4 )  
 BEGIN  
  INSERT INTO #tmpJourneyEvaluationInfo  
  Select  
  jm.Journey_Id,  
  Evaluation_Id,  
  Evaluation_Run_Id,  
  ju.User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id  
  CROSS APPLY OPENJSON(ju.Journey_User_Meta)  
  WITH(  
   EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON  
  )  
  CROSS APPLY OPENJSON(EvaluationRuns) WITH (  
   LaunchDay INT '$.launchDay',  
   Evaluation nvarchar(max) '$.evaluations' AS JSON  
  )  
  CROSS APPLY OPENJSON(Evaluation) WITH (  
   Evaluation_Id INT '$.evaluationId',  
   Evaluation_Run_Id INT '$.evaluationRunId'  
  )  
  Where jm.Journey_Id = @journeyId
  GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
 
  INSERT INTO #tmpJourneyElement  
  Select
  ea.Evaluation_Id,  
  case when AVG(ea.Evaluation_Status) = 1 then 1 else 0 end,  
  ea.Evaluatee_User_Id  
  From  
  Journey_Mandatory_Learning jm  
  LEFT JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id  
  LEFT JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id  
  INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4  
  GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id  
 END  
 -- OJT Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 5 )
 BEGIN
    INSERT INTO #tmpJourneyElement
    SELECT O.OJT_Id,
    CASE WHEN ISNULL(EA.Evaluation_Status,0) = 7 THEN 1 ELSE 0 END,
    OAS.Audience_User_Id
    FROM Journey_Mandatory_Learning JML
    INNER JOIN OJT O ON O.OJT_Id = JML.Learning_Item_Id
    INNER JOIN Journey_Users JU ON JU.Journey_Id = JML.Journey_Id
    INNER JOIN OJT_Audience_Summary OAS ON O.OJT_Id = OAS.OJT_Id and OAS.Audience_User_Id = JU.User_Id
    INNER JOIN #tmpUserIds ON OAS.Audience_User_Id = #tmpUserIds.userId
    INNER JOIN Evaluation_Audiences EA ON EA.Evaluation_Id = OAS.Evaluation_Id AND EA.Evaluatee_User_Id = OAS.Audience_User_Id
    WHERE JML.Learning_Item_Type = 5 AND JML.Journey_Id = @journeyId AND OAS.IsEnrolled = 1
 END  
 

 CREATE TABLE #tmpJourneySummary  
 (  
Journey_Id INT,  
User_Id INT,  
Learning_Items_Assigned INT,  
Learning_Items_Completed INT,  
Learning_Items_Count INT,  
Is_Complete INT  
 )  
 
 INSERT INTO #tmpJourneySummary  
  SELECT  
  @journeyId,  
  userId,  
  (SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,@elementCount  
  ,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  FROM #tmpUserIds  

 --Update Start Date and End for the Journey Users
SET @Query = N'
INSERT INTO #tblJourneyDates
Select
a.User_Id,
MIN(Start_Date),
MAX(End_Date)
from
(
Select Journey_Users.User_Id as User_Id, Learning_Item_Id, Module_Audiences.Started_On as Start_Date, Completed_On as End_Date from
Journey_Mandatory_Learning
INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
LEFT JOIN Module_Audiences ON Module_Audiences.Module_ID = Journey_Mandatory_Learning.Learning_Item_Id and Module_Audiences.User_Id = Journey_Users.User_Id
Where Learning_Item_Type = 1 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
UNION
Select Journey_Users.User_Id as User_Id, Learning_Item_Id, Artifact_Audiences.Started_On as Start_Date, Completed_On as End_Date from
Journey_Mandatory_Learning
INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
INNER JOIN Artifacts ON Artifacts.Id = Journey_Mandatory_Learning.Learning_Item_Id
LEFT JOIN Artifact_Audiences ON Artifact_Audiences.Artifact_Id = Artifacts.Artifact_Id and Artifact_Audiences.User_Id = Journey_Users.User_Id
Where Learning_Item_Type = 2 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
UNION
Select Journey_Users.User_Id as User_Id, Learning_Item_Id, OAS.Start_Date, OAS.End_Date
From Journey_Mandatory_Learning
INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
LEFT JOIN OJT_Audience_Summary OAS ON OAS.OJT_Id = Journey_Mandatory_Learning.Learning_Item_Id AND OAS.Audience_User_Id = #tmpUserIds.userId
Where Learning_Item_Type = 5 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
)a
INNER JOIN Journey_Users on Journey_Users.User_Id = a.User_Id
INNER JOIN Learner_Journeys on Learner_Journeys.Journey_Id = Journey_Users.Journey_Id
INNER JOIN Users on Users.User_Id = a.User_Id
WHERE Learner_Journeys.Journey_Id = ' + cast(@journeyId as varchar(100)) + 'GROUP BY a.User_Id'

EXEC(@Query)

 --Updating existing records  
DECLARE @updateQuery nvarchar(max) = 'UPDATE Journey_User_Summary  
	SET '+ IIF(@canMarkComplete = 1,'Is_Complete =  #tmpJourneySummary.Is_Complete,','') +'  
	Learning_Items_Assigned = #tmpJourneySummary.Learning_Items_Assigned,  
	Learning_Items_Completed = #tmpJourneySummary.Learning_Items_Completed,  
	Learning_Items_Count =  #tmpJourneySummary.Learning_Items_Count,
	Started_On = #tblJourneyDates.Start_Date,
	Completed_On = CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END
	FROM Journey_User_Summary  
	JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id  
	JOIN #tblJourneyDates on #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
	WHERE Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(10)) + ''

EXEC (@updateQuery)
   
 --Inserting records if not already present in the table  
 INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete,Started_On,Completed_On)  
 SELECT  
 #tmpJourneySummary.Journey_Id,  
 #tmpJourneySummary.User_Id,  
 #tmpJourneySummary.Learning_Items_Assigned,  
 #tmpJourneySummary.Learning_Items_Completed,  
 #tmpJourneySummary.Learning_Items_Count,  
 #tmpJourneySummary.Is_Complete,
 #tblJourneyDates.Start_Date,
 CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END
 from #tmpJourneySummary
 INNER JOIN #tblJourneyDates ON #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
 LEFT JOIN Journey_User_Summary on #tmpJourneySummary.Journey_Id = Journey_User_Summary.Journey_Id  
 AND #tmpJourneySummary.User_Id = Journey_User_Summary.User_Id  
 WHERE Journey_User_Summary.User_Id IS NULL  
END  
ELSE  
 BEGIN  
 INSERT INTO #tmpUserIds  
 Select CAST(value as INT) from string_split(@userIds,',')  
 --Updating the Existing Records Counts to 0 when Journey has no Items.  
 UPDATE Journey_User_Summary  
  SET Is_Complete =  0,  
  Learning_Items_Assigned = 0,  
  Learning_Items_Completed = 0,  
  Learning_Items_Count =  0,
  Started_On = null,
  Completed_On = null
  FROM Journey_User_Summary  
  JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId  
  WHERE Journey_User_Summary.Journey_Id = @journeyId  
 END  
END
GO
---- End of Script 1


/****** Object:  View [dbo].[MoocProviders_Users_View]    Script Date: 9/21/2020 ******/
DROP VIEW IF EXISTS [dbo].[MoocProviders_Users_View]
GO
/****** Object:  View [dbo].[MoocProviders_Users_View]    Script Date: 9/21/2020 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[MoocProviders_Users_View] AS      
	WITH ProvidersCTE AS
	(	
		SELECT 
			cpp.Rule_Id, 
			JSON_QUERY(cpp.Mooc_Access, '$.providerIds') AS Mooc, 
			eudfa.Field_Id, STRING_AGG(eudfa.List_Item_Id, ',') AS Field_Value, 
			COUNT(eudfa.Field_Id) OVER(PARTITION BY (cpp.Rule_Id)) AS TotalConditions
		FROM 
			Content_Provider_Permissions cpp
		JOIN Entity_User_Defined_Field_Associations eudfa ON cpp.Rule_Id = eudfa.Context_Id AND eudfa.Context_Type = 4
		GROUP BY eudfa.Field_Id, cpp.Rule_Id, JSON_QUERY(cpp.Mooc_Access, '$.providerIds')
	),
	UsersCTE AS
		(
			SELECT 
				umd.User_Id, p.Rule_Id, p.Mooc
			FROM 
				User_Meta_Data umd
			INNER JOIN ProvidersCTE p ON umd.Field_Id = p.Field_Id AND umd.Field_Value IN (SELECT VALUE FROM STRING_SPLIT(p.Field_Value, ','))		
			GROUP BY umd.User_Id, p.Rule_Id, p.TotalConditions, p.Mooc
			HAVING COUNT(umd.User_Id) = p.TotalConditions
		)

	SELECT 
		DISTINCT U.User_Id AS UserId, M.value as ProviderId
	FROM UsersCTE U
	CROSS APPLY OPENJSON(Mooc) M
GO
---- End of Script 2


/****** Object:  StoredProcedure [dbo].[GetInvalidUsersWithReasonInILTBatch]    Script Date: 31/1/2023 11:10:20 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetInvalidUsersWithReasonInILTBatch]
(
	@userNames NVARCHAR(MAX),
	@adminUserId INT = 0,
	@emails NVARCHAR(MAX),
	@batchId INT = 0,
	@moduleId INT = 0
)
AS
BEGIN

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from dbo.GetAllowedUserIdsForAdminAccess(@adminUserId));

--DROP TABLE IF EXISTS #tblUserDetails
CREATE TABLE #tblUserDetails
(
  userName NVARCHAR(MAX),
  email NVARCHAR(MAX)
)
INSERT INTO #tblUserDetails(userName,email)
	SELECT value,NULL FROM OPENJSON (@userNames)
	WHERE value !='';
INSERT INTO #tblUserDetails
	SELECT NULL,value FROM OPENJSON (@emails)
	WHERE value!='';

SELECT 
	tud.userName AS UserName,
	U.Display_Name as userFullName,
	tud.email as Email,
	R.ReasonCode AS ReasonCode
FROM Users U
RIGHT JOIN #tblUserDetails tud ON tud.userName = U.User_Name or tud.email = U.Email
LEFT JOIN Module_Audiences ma on ma.Module_id= @moduleId AND ma.User_Id = U.User_Id
OUTER APPLY 
(
SELECT
	CASE
		WHEN U.User_Id IS NULL THEN 1  -- 1 - USER ACCOUNT DOES NOT EXISTS
		WHEN U.User_Status = 2 THEN 2  -- 2 - DEACTIVATED USER ACCOUNT
		WHEN @batchId IN (
			select JSON_VALUE(ma.Audience_Metadata,'$.batchId') as batchId
			union all
			select 
				r.batchId as batchId
			from OPENJSON(ma.Audience_Metadata,'$.additionalBatches')
			with 
			(
				batchId int '$.batchId'
			)r
		) THEN 3 --3 - USER HAS ALREADY INVITED TO THIS BATCH
		WHEN U.User_Contexts NOT LIKE '%2%' THEN 4 --4 - USER DOESNOT HAVE LEARNER ACCESS
		WHEN @allowedUserIdsForAdminAccessCount > 0 AND (u.User_Id NOT IN (SELECT * FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) THEN 5 --5 - USER DOESN'T BELONG TO THIS REGION
		ELSE 0
	END AS ReasonCode
) R
WHERE R.ReasonCode > 0
END

GO
---- End of Script 3


/****** Object:  StoredProcedure [dbo].[GetUserDetailsForImport]    Script Date: 12/14/2020 11:50:20 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForImport]
(
	@userIds NVARCHAR(MAX),
	@adminUserId INT,
	@moduleId INT = 0,
	@filterModuleUsers BIT,
	@forAllUsers BIT = 0,
	@batchId INT = 0
)
AS
BEGIN
CREATE TABLE #tblUserDetails 
(
  userId INT,
  moduleId INT,
  batchId INT
);


INSERT INTO #tblUserDetails (userId,moduleId,batchId)
 SELECT value,@moduleId,@batchId from string_split(@userIds,',')

 DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));


IF(@filterModuleUsers = 1 AND @moduleId != 0)
	BEGIN
		
			Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links,Display_Name
			from users u
			JOIN #tblUserDetails on u.user_Id = #tblUserDetails.userId 
			LEFT JOIN Module_Audiences ma on u.User_Id = ma.User_Id AND @moduleId = ma.Module_ID
			where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) AND ma.User_Id IS NULL

	END
ELSE IF(@batchId !=0 AND @filterModuleUsers = 0 AND @moduleId != 0)
	BEGIN
		Select u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links,Display_Name
		from users u
		INNER JOIN #tblUserDetails on u.user_Id = #tblUserDetails.userId 
		LEFT JOIN Module_Audiences ma on #tblUserDetails.userId = ma.User_Id and ma.Module_id= #tblUserDetails.moduleId
		outer apply
		(
			SELECT 
				STRING_AGG(sub.batchId, ',') AS batchIds
			FROM
			(
				select JSON_VALUE(ma.Audience_Metadata,'$.batchId') as batchId
				union all
				select 
					batchId
					from OPENJSON(ma.Audience_Metadata,'$.additionalBatches')
					with 
					(
						batchId int '$.batchId'
					)r
			) sub 
		) audienceBatch
		where 
			User_Status != 2 
			AND CHARINDEX('2',User_Contexts) > 0
			AND @batchId NOT IN (SELECT value FROM STRING_SPLIT(audienceBatch.batchIds, ','))
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) 
	END
ELSE IF(@forAllUsers = 1)
	BEGIN 
		
			Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links,Display_Name
			from users u
			JOIN #tblUserDetails on u.user_Id = #tblUserDetails.userId 
			where User_Status != 2
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))
	END


-- Do not join Module audiences if we don't need to filter users
ELSE
	BEGIN	
			Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links,Display_Name
			from users u
			JOIN #tblUserDetails on u.user_Id = #tblUserDetails.userId 
			where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))

	END		
		
END
GO
---- End of Script 4


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0,
	@fetchCountByStatus BIT = 0,
	@primaryTags NVARCHAR(MAX) = null,
	@secondaryTags NVARCHAR(MAX) = null,
	@userIds NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null,
	@isMyPeopleReport bit = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblUserBatches
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts
--DROP TABLE IF EXISTS #tblModuleJourneyNames

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) 
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) 
DECLARE @batchDetailsQuery NVARCHAR(MAX) 
DECLARE @OrderByQuery AS NVARCHAR(MAX) 
DECLARE @moduleAudienceFilter NVARCHAR(MAX) 
DECLARE @timeZone VARCHAR(50) 
DECLARE @fullDayHours DECIMAL
DECLARE @dateType NVARCHAR(30)
DECLARE @moduleDetails NVARCHAR(MAX) 
DECLARE @timeSpentDetails NVARCHAR(MAX)

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @isJourneyFlow BIT = 0
IF @journeyId is not null
BEGIN
	SET @isJourneyFlow = 1
END

SET @iltDetailsQuery  = ''
SET @iltActivityDetailsQuery  = ''
SET @batchDetailsQuery  = ''
SET @OrderByQuery   = ''
SET @moduleAudienceFilter  = ''
SET @timeZone  = (select Setting_Value from Application_Settings where Setting_Id = 13)
SET @fullDayHours  = 8;
SET @moduleDetails  = ''


SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)
DECLARE @displayTime BIT 
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) 
SET @applyDateFilterOn  = ''

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT
DECLARE @displayProgramCategory BIT 
DECLARE @isClassroomModulesExists BIT;
SET @displayProgramCategory = 0
SET @isClassroomModulesExists = 0;

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasModuleAuthorId varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorId','[' + @moduleTerminology + ' Author Id]') 
declare @aliasModuleAuthorName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorName','[' + @moduleTerminology + ' Author Name]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score Percentage]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasModuleDueDate varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleDueDate','[Due Date]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
declare @aliasVenuedetails varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'Venue','[Venue]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

CREATE TABLE #tblStatusCounts
(
	moduleId INT,
	totalUserCount INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
SET @ModuleAttributeColumns = NULL
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B

DECLARE @TableColumns NVARCHAR(MAX);
SET @TableColumns=NULL
SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> ''
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;

    SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
Batch_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
Batch_Id INT,
TotalCount INT
)

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END


if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds
END
insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4) AND ISNULL(@fetchIltDetails, 0) = 0
BEGIN
	SET @isClassroomModulesExists = 1;
END
	
CREATE TABLE #tblUserBatches
(
	User_Id INT,
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT
)

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)


IF(@isClassroomModulesExists = 1)
BEGIN
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	WHERE mb.Batch_Status <> 1

	INSERT INTO #tblUserBatches
	SELECT
		#tblUserBatches.User_Id,
		#tblUserBatches.Module_Id,
		batchId,
		Batch_Status
	FROM #tblUserBatches
	JOIN Module_Audiences ON Module_Audiences.Module_ID = #tblUserBatches.Module_Id AND Module_Audiences.User_Id = #tblUserBatches.User_Id
	CROSS APPLY 
	OPENJSON(Audience_Metadata,'$.additionalBatches')
	WITH (
		batchId int '$.batchId'
	)
END

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Mandatory_Learning.Learning_Item_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Journey_Mandatory_Learning.Learning_Item_Type = 1
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Mandatory_Learning.Learning_Item_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId and Journey_Mandatory_Learning.Learning_Item_Type = 1
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
		N'
			 insert into #tblUserManagerDetails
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

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Modules.Module_ID,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Primary_Tag],
	(
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Secondary_Tag]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) 
SET @ModuleAudiencesTable =  'Module_Audiences'

IF(@moduleId is null and @moduleIds is null)
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @moduleDetails = N''+ IIF(@fetchIltDetails = 1, ' CASE WHEN Modules.Module_Type = 4 THEN Batch_Start_Date ELSE Completion_Due_Date end as ', '
Completion_Due_Date as ')+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',
'

SET @timeSpentDetails = N' case
							when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
							when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
							when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
							else null end as ' + @aliasEstimatedDuration + ',
						   case
							when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time))
							when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
							when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
							when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0))
							when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent)
							when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
							else null end as ' + @aliasTimeSpent + ','

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0,' Users.User_Id as UserId, ','') + ' User_Name as ' + @aliasUserName + ', ' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
Display_Name as ' + @aliasUserDisplayName + ', Email, case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', '
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' '
+IIF(ISNULL(@isReport,0) = 0, ' #tblFilteredModuleAndUserIds.Batch_Id as Batch_Id, ','') + ' '
+ IIF(@isClassroomModulesExists = 1 AND ISNULL(@fetchIltDetails, 0) = 0, 'Module_Name + CASE WHEN (Batch_Name is not null) then ''-'' + Batch_Name else '''' end', 'Module_Name') + ' as ' + @aliasModuleName + ', ' 
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', ' 
+ IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  + IIF(@journeyId IS NULL,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_Start_Date
			ELSE NULL
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ISNULL(Started_On,Published_On)
			when (Is_Complete = 0 and Completion_Percentage = 0)
			then NULL
			else
			Started_On
		END
	end
) 
as '+ @aliasStartedOn + ',', IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',', '')) + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 
' ' + @moduleDetails + '','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time)) 
 when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0))
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent) 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
 else null end as ' + @aliasTimeSpent + ', ','')
 +IIF(ISNULL(@fetchModuleSpecificDetails,0) = 0 AND ISNULL(@fetchActivityAnalytics,0) = 0  AND @isMyPeopleReport = 1,''+@timeSpentDetails +'','')
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ', ','')
+ IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, ' case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Last_Accessed_On,Completed_On) else Last_Accessed_On end as ' + @aliasLatestActivityOn + ', ','')
+IIF(@journeyId IS NULL,IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN ''Completed''
			ELSE ''Not Started''
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ', ','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE Completion_Percentage END) as ','Completion_Percentage as ')  + @aliasCompletionPercentage + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' Batch_Start_Date ','
Published_On ') + ' ELSE Published_On END as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchCompletionDetails = 1, 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_End_Date
			ELSE NULL END',' Completed_On') + ' ELSE Completed_On END as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ', ','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ', '),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ', AssesmentCount as ' + @aliasAssesmentCount + ', PassCount as ' + @aliasPassCount + ', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial + 
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner 
+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',', Instructors, InstructorIds as '+@aliasInstructorUserIds)
,'') + '
' + IIF(@fetchIltDetails = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
+ ', SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ', ' + @UdfSummaryColumnName,'') + '
' + IIF(@isReport = 1 AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF (@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') + '
' + IIF (@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '') 

IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
END

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
	(
		( ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	batchStatus,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	JSON_VALUE(Batch_MetaData,''$.venue'') as Venue '
	+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',
	'	,STRING_AGG(Display_Name,'','') as Instructors,
		STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds')
	+'
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Users.User_Id,
	Modules.Module_Id,
	case 
				when (Is_Complete = 1 and Completed_On is not null) then 
					''Completed''
				when (Is_Complete = 0 and (Completion_percentage > 0 or (Modules.Module_Type = 1 and Started_On is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status],
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join Module_Audiences on Module_Audiences.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = Module_Audiences.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id';
DECLARE @statusCountQuery NVARCHAR(MAX) = @moduleDetailQuery + '
	 group by Modules.Module_id,Users.User_id,Module_Audiences.Is_Complete,Module_Audiences.Completed_On,Module_Audiences.Is_Complete,Modules.Module_Type,Started_On,Module_Audiences.Completion_Percentage'
DECLARE @countQuery NVARCHAR(MAX) = N'
		select 
			Module_id as moduleId,
			count(1) totalUserCount,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @statusCountQuery + ') as allAudience group by Module_id
	'
if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@countQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.Module_Id = #tblFilteredModuleIds.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id', '') + '
		' + @moduleAudienceFilter + '
		 order by Updated_On
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + 
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblUserBatches.Batch_Id', '') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
				' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' '
		end
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
		begin
			SET @Query = @Query 
			+ case when @fetchAssesmentDetail = 1 then
		' 
		OUTER APPLY
		(
			select
			COUNT
			(
				DISTINCT
				(
					case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
				)
			) as AssesmentCount,
			COUNT
			(
				DISTINCT
				(
					case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
				)
			) as PassCount,
			AVG(UserScorePercentage) as AverageScore
			' 
			+
				case when @fetchAssesmentResult = 1 then
				',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
					MAX(Result)
				else
					cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
				end'
				else
				',null'
				end
			 + ' as AssesmentResult
			from
			Module_Activities_Mapping 
			INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
			LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND '+@ModuleAudiencesTable+'.User_ID = #tblActivityScoresView.UserId
			where Module_Id = Modules.Module_Id
			group by Module_Id
		) activityDetail '
		else
		' '
		end
		end

		SET @Query = @Query + ' '+
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		IIF(@isClassroomModulesExists = 1, IIF(@moduleAudienceFilter <> '',' AND',' WHERE') + ' (Modules.Module_Type <> 4 OR (#tblUserBatches.User_Id IS NOT NULL)) ','') 
		+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, 
		 ' order by Users.Updated_On '  + ISNULL(@orderByType,'Asc') ,
		 ' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','')  )
		+ ' OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END

EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT User_Id from #tblFilteredModuleAndUserIdsWithDuplicates
	RETURN
END

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(ISNULL(@fetchIltDetails, 0) = 0, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end

IF (ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	set @OrderByQuery = 'order by Users.Updated_On ' + ISNULL(@orderByType,'Asc') 
END
ELSE
BEGIN
	set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','') 
END

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)


END

GO
---- End of Script 5


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT
AS
BEGIN
    --DROP TABLE IF EXISTS #tblResponses
    DECLARE @Questions AS NVARCHAR (MAX);
    DECLARE @QuestionsAlias AS NVARCHAR (MAX);
    DECLARE @QuestionsColumn AS NVARCHAR (MAX);
    DECLARE @UdfSummaryColumnName AS NVARCHAR (MAX);
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @evaluationId AS INT;
    DECLARE @evaluationRunId AS INT;
    DECLARE @moduleHasBatch AS BIT;
    CREATE TABLE #tblResponses (
        User_Id           INT     ,
        Evaluation_Run_Id INT     ,
        SubmittedOn       DATETIME
    );
    DECLARE @ColumnEncrytpionEnabled AS BIT = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                               FROM   Application_Settings
                                               WHERE  Setting_Id = 41);
    SET @evaluationId = (SELECT Evaluation_Id
                         FROM   Evaluations
                         WHERE  Evaluation_Entity_Id = @entityId);
    SET @evaluationRunId = (SELECT Evaluation_Run_Id
                            FROM   Evaluation_Runs
                            WHERE  Evaluation_Id = @evaluationId
                                   AND Evaluation_Run_Entity_Id = @runEntityId);
    SET @moduleHasBatch = (SELECT TOP 1 CAST (1 AS BIT)
                           FROM   Evaluations
                                  INNER JOIN
                                  Module_Batches
                                  ON Evaluations.Evaluation_Entity_Id = Module_Batches.Module_Id
                           WHERE  Evaluation_Entity_Id = @entityId
                                  AND Evaluation_Type = 1);
    SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1;
    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    SELECT   @Questions = ISNULL(@Questions + ',', '') + QUOTENAME(Evaluation_Question_Id)
    FROM     (SELECT DISTINCT Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SELECT   @QuestionsAlias = ISNULL(@QuestionsAlias + ',', '') + EvaluationQuestion
    FROM     (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id), ' as ', QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Evaluation_Question_Id), '. ', CAST (Evaluation_Question AS NVARCHAR (100))))) AS EvaluationQuestion,
                              Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SELECT   @QuestionsColumn = ISNULL(@QuestionsColumn + ',', '') + columnName
    FROM     (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(MAX)' AS columnName,
                              Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SET @Query = 'ALTER TABLE #tblResponses ADD ' + @QuestionsColumn;
    EXECUTE (@Query);
    SET @Query = N'
insert into #tblResponses
select
*
from
(
select 
Evaluation_Responses.Evaluator_User_Id,
Evaluation_Responses.Evaluation_Run_Id,
Question.Evaluation_Question_Id as Question,
case
when Question.Evaluation_Question_Type = 1 then convert(nvarchar,convert(DOUBLE PRECISION,Evaluation_Responses.Points))
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' when Yes_Or_No = 0 then ''No'' else ''-'' end
when Question.Evaluation_Question_Type = 3 then 
case when ISJSON(Choice) > 0 THEN
CASE WHEN ''Others'' IN ( SELECT value FROM OPENJSON(Choice,''$''))  
	THEN
	(select STRING_AGG([value],'','') from OPENJSON(Choice)) +'' - '' + [Response_Text]
	ELSE
	(select STRING_AGG([value],'','') from OPENJSON(Choice))
	END
ELSE
	Choice
END
when Question.Evaluation_Question_Type = 4 then Response_Text
end
as UserResponse,
Evaluation_Audiences.Updated_on as SubmittedOn
from Evaluations
inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
left join Evaluation_Responses on Evaluations.Evaluation_Id = Evaluation_Responses.Evaluation_Id and Question.Evaluation_Question_Id = Evaluation_Responses.Evaluation_Question_Id
left join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id AND Evaluation_Responses.Evaluation_Run_Id = Evaluation_Audiences.Evaluation_Run_Id
AND Evaluation_Responses.Evaluator_User_Id = Evaluation_Audiences.Evaluator_User_ID

where 
Evaluation_Entity_Id = ' + CAST (@entityId AS VARCHAR (50)) + ' 
' + IIF (@runEntityId IS NOT NULL, ' and Evaluation_Responses.Evaluation_Run_Id = ' + CAST (@evaluationRunId AS VARCHAR (50)), '') + '

)sourceTable
PIVOT
(
	MAX(UserResponse) FOR Question in (' + @Questions + ')
)pivotTable
';
    EXECUTE (@Query);
    SET @Query = N'
select 
User_Name as [User Id], Display_Name as [User Name], Email, ' + IIF (ISNULL(@moduleHasBatch, 0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch End Date],', '') + IIF (@ColumnEncrytpionEnabled = 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                       AND ISNULL(@moduleHasBatch, 0) = 1, 'Instructors,', '') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10), ''), CHAR(13), '') + ',
CAST(SWITCHOFFSET(SubmittedOn,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Submitted On],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as [User Status],
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id
' + CASE WHEN ISNULL(@moduleHasBatch, 0) = 1 THEN 'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + CAST (@entityId AS VARCHAR (50)) + CASE WHEN @ColumnEncrytpionEnabled = 0 THEN 'cross apply
(
	select
	STRING_AGG(Display_Name,'','') Instructors
	from Module_Batch_Instructors
	inner join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where Module_Id = Module_Batches.Module_Id and
	Batch_Id = Module_Batches.Batch_Id
)  as Instructors' ELSE '' END + '
' ELSE '' END + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where (Users.Is_Archived is null or Users.Is_Archived <> 1)
' + ' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' Users.Updated_On', ' Users.Display_Name');
    PRINT (@Query);
    EXECUTE (@Query);
END

GO
---- End of Script 6


CREATE OR ALTER PROCEDURE [dbo].[MapSkillToUsers]  
 @userIds NVARCHAR(max),  
 @skillId NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(200),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT,
 @metaData NVARCHAR(MAX) = NULL
AS  
BEGIN   
  
  CREATE TABLE #tblUserIds
  (
	User_Id INT
  );
  
  INSERT INTO #tblUserIds 
	SELECT CAST(value AS INT) FROM string_split(@userIds,',')
  
  CREATE TABLE #tblUserIdsToInsert
  (
	User_Id INT
  );

  INSERT INTO #tblUserIdsToInsert
	SELECT #tblUserIds.User_Id from #tblUserIds
	LEFT JOIN Skill_Users_Mapping on #tblUserIds.User_Id = Skill_Users_Mapping.User_Id AND Skill_Users_Mapping.Skill_ID = @skillId AND Skill_Users_Mapping.User_Context_Id = @userContext
	WHERE Skill_Users_Mapping.User_Id IS NULL


  INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level,Meta_Data)
    Select @skillId,User_Id,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel,@metaData from #tblUserIdsToInsert
  IF(@userContext = 2) -- 2 - Learner
  BEGIN
		UPDATE Skills set Skill_Learners_Count = (Skill_Learners_Count + (Select count(*) from #tblUserIdsToInsert)),Updated_On = GETUTCDATE() WHERE Skill_ID = @skillId
  END

  Select * from #tblUserIdsToInsert
END  

GO
---- End of Script 7


IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 93)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		93,
		'Assign OJT Mentors for the learners in the {{journeyTerminology}}',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/OJTMentorAllocation.html',
		'learnerName,joureyTerminology,journeyName,OJTList,ojtName',
		'Assign OJT Mentors for the learners in the {{journeyTerminology}}',
		'Hi {{learnerName}}',
		'',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		'{"category":"{term_journey_1}","categoryOrder":5}',
		NULL
	)
END
GO

SET IDENTITY_INSERT Constants_Notification_Types ON
IF NOT EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 73)
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES
    (
        73,
        'OJT_MENTOR_ALLOCATION',
        'One or more learners in the {0} {term_journey_1} do not have reporting managers/mentors assigned for OJTs. Assign mentors for the OJTs from the OJT audience section.',
        NULL,
        NULL,
        1,
        'Notification for OJT mentor allocation'
    )
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO
---- End of Script 8


IF COL_LENGTH('Users', 'Created_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users]
            ADD Created_By INT NULL
    END
GO
IF COL_LENGTH('Users', 'Creation_Source') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users]
            ADD Creation_Source INT NULL
    END
GO
IF COL_LENGTH('Users_Deleted', 'Created_By') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users_Deleted]
            ADD Created_By INT NULL
    END
GO
IF COL_LENGTH('Users_Deleted', 'Creation_Source') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Users_Deleted]
            ADD Creation_Source INT NULL
    END
GO
---- End of Script 9


IF EXISTS (
	Select * from 
	Application_Settings
	cross apply openjson ( 
	Setting_Value,'$.clientProducts')
	where Setting_Id = 42 and [value] = 'lxppro'
)
Update Application_Settings 
set Setting_Value = JSON_MODIFY(Setting_Value, '$.performanceVsPotentialConfiguration.isEnabled', CAST(1 as bit)) 
where Setting_Id = 42
GO
---- End of Script 10


WITH cteSkillsUsersCount AS (
    SELECT skill_Id AS skillId, 
    COUNT(user_Id) As learnersCount
    FROM Skill_Users_Mapping 
    WHERE user_context_Id = 2 
    GROUP BY skill_Id
)

UPDATE s 
SET Skill_Learners_count = ISNULL(cte.learnersCount, 0)
FROM skills s
LEFT JOIN cteSkillsUsersCount cte
ON cte.skillId = s.skill_ID

GO
---- End of Script 11


IF OBJECT_ID('OJT', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_Id] [int] IDENTITY(1,1) NOT NULL,
		[OJT_Name] [nvarchar](1000) NOT NULL,
		[OJT_Description] [nvarchar](max) NOT NULL,
		[Status] [int] NOT NULL,
		[Image_Url] [nvarchar](max) NOT NULL,
		[Venue] [nvarchar](max) NOT NULL,
		[Location_Meta_Data] [nvarchar](max) NOT NULL,
		[Objectives] [nvarchar](max) NOT NULL,
		[PassSetting_Meta_Data] [nvarchar](max) NOT NULL,
		[Due_Days] [int]  NULL,
		[IsOpenToPeers] [bit]  NULL,
		[OJT_Meta_Data] [nvarchar](max)  NULL,
		[Created_by] [int] NOT NULL,
		[Created_on] [datetime] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_OJT] PRIMARY KEY CLUSTERED 
	(
		[OJT_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

END
GO


IF OBJECT_ID('OJT_Attempts', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Attempts](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_ID] [int] NOT NULL,
		[Evaluatee_Id] [int] NOT NULL,
		[Attempt_Number] [int] NOT NULL,
		[Score] DECIMAL(18,2)  NULL,
		[Start_Date]  datetime  null,
		[End_Date]  datetime  null,
		[Updated_On] [datetime] NOT NULL
		)
	 
END
GO






IF OBJECT_ID('OJT_Skill_Mapping', 'U') IS NULL
BEGIN

	CREATE TABLE [dbo].[OJT_Skill_Mapping](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_Skill_Mapping_Id] [int] IDENTITY(1,1) NOT NULL,
		[OJT_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Updated_On] dateTime not null
	 CONSTRAINT [PK_OJT_Skill_Mapping] PRIMARY KEY CLUSTERED 
	(
		[OJT_Skill_Mapping_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]

END

GO




IF OBJECT_ID('Pass_codes', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Pass_codes](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Entity_Id] [int] NOT NULL,
		[Entity_Type] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Verifier_User_Id] [int] NULL,
		[Code] [int] NOT NULL,
		[Code_Type] [int] NOT NULL,
		[Validity] [int] NOT NULL,
		[Created_On] datetime not null,
		[Updated_On] datetime not null
 	 )
END
GO
IF OBJECT_ID('OJT_Pointers', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Pointers](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Question_Id] [int] NOT NULL,
		[Rule_Id] [int] Identity(1,1) NOT NULL,
		[Rule_Type] [int] NOT NULL,
		[Rule_Input] nvarchar(max)  NULL,
		[OJT_Pointer] nvarchar(max)  NULL,
		[Updated_On] datetime not null,
		 CONSTRAINT [PK_OJTPointers] PRIMARY KEY CLUSTERED 
	(
		[Rule_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]
 	 
END
GO


IF OBJECT_ID('OJT_Audience_Summary', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Audience_Summary](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_Id] [int] NOT NULL,
		[Evaluation_Id] [int]  NOT NULL,
		[Audience_User_Id] [int] NOT NULL,
		[Meta_Data] nvarchar(max)  NULL,
		[Review_Text] nvarchar(max)  NULL,
		[ReAttempt_Count] [int]  NULL,
		[Completion_Progress] int Null,
		[Start_Date]  datetime  null,
		[End_Date]  datetime  null,
		[Updated_On] datetime not null,
		[IsEnrolled] bit NOT NULL
		)
END
GO

IF OBJECT_ID('OJT_Durations', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[OJT_Durations](
		[Global_Row_Id] [timestamp] NOT NULL,
		[OJT_Id] [int] NOT NULL,
		[Evaluator_Id] [int]  NOT NULL,
		[Evaluatee_Id] [int] NOT NULL,
		[Action_Type]  [int]  NOT NULL,
		[Action_Group] nvarchar(1000) NOT  NULL,
		[Updated_On] datetime not null
		)
END
GO




IF COL_LENGTH('OJT', 'OJT_Duration') IS NULL
BEGIN
    ALTER TABLE OJT
    ADD OJT_Duration varchar(100)
END

GO


IF COL_LENGTH('OJT_Audience_Summary', 'TimeSpent_Minutes') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD TimeSpent_Minutes int
END


IF COL_LENGTH('OJT_Audience_Summary', 'OJT_Engagement') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD OJT_Engagement int
END




IF COL_LENGTH('OJT_Audience_Summary', 'Score') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD Score DECIMAL(18,2) NULL

END



IF COL_LENGTH('OJT_Audience_Summary', 'Pass_Criteria_Result') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD Pass_Criteria_Result bit NULL

END

IF COL_LENGTH('OJT_Audience_Summary', 'Pass_Percentage') IS NULL
BEGIN
    ALTER TABLE OJT_Audience_Summary
    ADD Pass_Percentage decimal NULL

END

GO


--------------INDEX-------------

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NCI_Evaluation_Audiences_Evaluation_Status' AND object_id = OBJECT_ID('Evaluation_Audiences'))
    BEGIN
		CREATE NONCLUSTERED INDEX [NCI_Evaluation_Audiences_Evaluation_Status]
		ON [dbo].[Evaluation_Audiences] ([Evaluation_Status])
		INCLUDE ([Evaluation_Id],[Evaluatee_User_Id])
END
GO
IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NclIndx_Evaluation_Id_Evaluation_Question_Id' AND object_id = OBJECT_ID('Evaluation_Responses'))
    BEGIN
		CREATE NONCLUSTERED INDEX [NclIndx_Evaluation_Id_Evaluation_Question_Id]
		ON [dbo].[Evaluation_Responses] ([Evaluation_Id],[Evaluation_Question_Id])
END
GO



IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NCLIndex_Evaluation_Audiences_Evaluation_Id' AND object_id = OBJECT_ID('Evaluation_Audiences'))
   BEGIN
		CREATE NONCLUSTERED INDEX [NCLIndex_Evaluation_Audiences_Evaluation_Id]
		ON [dbo].[Evaluation_Audiences] ([Evaluation_Id])
		INCLUDE ([Evaluator_User_Id],[Evaluatee_User_Id],[Evaluation_Status],[Updated_On])
	END
GO


IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NCLIndx_User_Managers_Manager_Id' AND object_id = OBJECT_ID('User_Managers'))
   BEGIN
	CREATE NONCLUSTERED INDEX [NCLIndx_User_Managers_Manager_Id]
	ON [dbo].[User_Managers] ([Manager_Id])
	INCLUDE ([User_Id])
	END
GO


GO
IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'NCLIndx_User_Managers_Manager_Type_Id' AND object_id = OBJECT_ID('User_Managers'))
   BEGIN
	CREATE NONCLUSTERED INDEX [NCLIndx_User_Managers_Manager_Type_Id]
	ON [dbo].[User_Managers] ([User_Id])
	INCLUDE ([Manager_Type_Id])
	END
GO



---- End of Script 12


SET IDENTITY_INSERT Constants_Notification_Types ON
GO
IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 68 AND Notification_Type_Name ='OJT_START' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(68,'OJT_START',N'Your OTP for starting {0} is {1}',null,null,1,'OTP for starting OJT''s')
END


IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 69 AND Notification_Type_Name ='OJT_CONCLUDE' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(69,'OJT_CONCLUDE', N'Your OTP for concluding {0} is {1}',null,null,1,'OTP for concluding OJT''s')
END

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 70 AND Notification_Type_Name ='OJT_COMPLETE' )
BEGIN
INSERT INTO constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
VALUES(70,'OJT_COMPLETE', N'You have attended an OJT session and your mentor has updated the details. Click here to view the status.',null,null,1,'When users complete an OJT')
END 

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO
---- End of Script 13

IF COL_LENGTH('Modules','Is_Retired') IS NULL AND COL_LENGTH('Modules','Retired_On') IS NULL
BEGIN
    ALTER TABLE [dbo].[Modules] 
        ADD Is_Retired bit NULL,
            Retired_On [datetime] NULL
END

IF COL_LENGTH('Modules_Deleted','Is_Retired') IS NULL AND COL_LENGTH('Modules_Deleted','Retired_On') IS NULL
BEGIN                 
    ALTER TABLE [dbo].[Modules_Deleted] 
        ADD Is_Retired bit NULL,
            Retired_On [datetime] NULL
END

---- End of Script 14

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.ojtConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.ojtConfiguration', 
		JSON_QUERY(N'{ "otpEnabled": true ,"otpValidity": 3, "otpDigits": 4 ,"isEnabled": false ,"ojtWebUrl": "https://ojt-mfe.disprz.com" }')
	)
	WHERE Setting_Id = 42;
END

GO

---- End of Script 15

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
  Update Question_User_Responses SET User_Response_MetaData = JSON_MODIFY(User_Response_MetaData,'$.gradedByUserId',@adminUserId)  Where 
	User_Response_MetaData IS NOT NULL 
	AND User_Response_MetaData <> '' 
	AND ISJSON(User_Response_MetaData) = 1
	AND JSON_VALUE(User_Response_MetaData,'$.gradedByUserId') IN (SELECT UserId FROM @tblUserIds)  
      
    IF @isK12 = 1      
    BEGIN      
      -- check if user has created courses and transfer ownership      
      UPDATE Courses SET Course_Created_By = @adminUserId WHERE Course_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      -- check if user has created batches and transfer ownership      
      UPDATE Batches SET Batch_Created_By = @adminUserId WHERE Batch_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      UPDATE Lesson_Topics SET Topic_Created_By = @adminUserId WHERE Topic_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      UPDATE Lessons SET Lesson_Created_By = @adminUserId WHERE Lesson_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      EXEC InsertToDeletedTable 'Batches_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Batches_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Course_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Course_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Learner_Class_Participation',@whereConditionForParticipant_Id;      
      DELETE FROM Learner_Class_Participation WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Student_Parent_Mapping',@whereConditionForStudent_Parent_Mapping;      
      DELETE FROM Student_Parent_Mapping WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds) OR Parent_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'GradeBook_Custom_Component_Student_Scores',@whereConditionForStudent_User_Id;      
      DELETE FROM GradeBook_Custom_Component_Student_Scores  WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds);      
    END      
    ELSE      
    BEGIN      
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
      
      EXEC InsertToDeletedTable 'Journey_User_Module_Sequencing',@whereConditionForJourney_Id;      
      DELETE FROM Journey_User_Module_Sequencing WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Journey_Modules',@whereConditionForJourney_Id;      
      DELETE FROM Journey_Modules WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForJourney_Id;      
      DELETE FROM Journey_Users WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Learner_Journeys',@whereConditionForCreated_By;      
      DELETE FROM Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;      
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;      
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;     
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);      
    END      
      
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
      
    EXEC InsertToDeletedTable 'User_Meta_Data',@whereConditionForUser_Id;      
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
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
  
    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    -- Proctored Tables
    DELETE FROM User_FacialImage WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
	
	-- User Skill Proficiency Table
	DELETE FROM User_Skill_Progress WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	
	-- User Career Progression Table
	DELETE FROM User_career_progression WHERE User_Id IN (SELECT UserId FROM @tblUserIds);	
  
    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;      
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

  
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
