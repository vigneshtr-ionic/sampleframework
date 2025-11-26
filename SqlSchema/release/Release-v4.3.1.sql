

/****** Object:  StoredProcedure [dbo].[GetTeamDetails]    Script Date: 16-06-2023 18:31:33 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO
CREATE OR ALTER PROCEDURE [dbo].[GetTeamDetails]
@userId INT,
@teamId INT,
@offset INT,
@limit INT,
@searchText NVARCHAR (150)=NULL,
@memberStatus INT,
@orderBy NVARCHAR (150)=NULL,
@orderByType NVARCHAR (150)='ASC',
@searchTextEncrypted NVARCHAR (150)=NULL
AS
BEGIN
    --DROP TABLE IF EXISTS #tblAllowedUserIds;
    --DROP TABLE IF EXISTS #tblSearchUserIds;
    CREATE TABLE #tblAllowedUserIds
    (
        User_Id INT
    )
    
    CREATE TABLE #tblSearchUserIds
    (
        User_Id INT
    )


    INSERT INTO #tblAllowedUserIds
        SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@userId)
    
    DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds)

	DECLARE @Member_Status_Requested INT = 5
	
	IF @allowedUserIdsForAdminAccessCount > 0
	BEGIN
		INSERT INTO #tblAllowedUserIds
		SELECT @userId
	END

	DECLARE @udfSummaryColumnWithAlias AS NVARCHAR (MAX) = NULL;
	DECLARE @likeSearch NVARCHAR(150)= '%' + @searchText + '%'
	DECLARE @ColumnEncrytpionEnabled BIT
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

    IF @ColumnEncrytpionEnabled = 1 and @searchTextEncrypted is not null 
    BEGIN
        INSERT INTO #tblSearchUserIds
        EXEC FilterUserIdsForEncryptedDB null,null,null,null,null,null,null,null,null,null,null,null,null,null,@searchTextEncrypted,null
    END

    SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',', '') + columnName
    FROM (SELECT Field_Id,
            CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;

    DECLARE @countQuery NVARCHAR(MAX)=N'SELECT
        COUNT(M.Member_Id)
    FROM Team_Members M 
    JOIN Users U ON M.Member_Id = U.User_Id'
    +IIF(@allowedUserIdsForAdminAccessCount > 0,' JOIN #tblAllowedUserIds t ON t.User_Id = U.User_Id ',' ')+
    +IIF(@ColumnEncrytpionEnabled = 1 and @searchTextEncrypted is not null,' JOIN #tblSearchUserIds ts on ts.User_Id = U.User_Id ','')+
    'WHERE M.Team_Id = '+CAST(@teamId as NVARCHAR(10))+' AND U.User_status <>2 '
    +IIF(@ColumnEncrytpionEnabled = 0 and @searchText is not null,
    ' AND (
            (U.First_Name IS NOT NULL AND U.First_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''') 
            OR 
            (U.Last_Name IS NOT NULL AND U.Last_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
            OR
            (U.User_Name IS NOT NULL AND U.User_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
			OR
			(U.Display_Name IS NOT NULL AND U.Display_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
        )',''
    )+
    ' AND (('+CAST(@memberStatus as NVARCHAR(10))+' = 0 AND M.Member_Status <> 5)  OR '+CAST(@memberStatus as NVARCHAR(10))+' = M.Member_Status)'
	
	EXEC(@countQuery)

    DECLARE @teamDetailsQuery NVARCHAR(MAX)=N'SELECT
        M.Member_Id userId,U.User_Name userName,M.Member_Role memberRole,M.Member_Status memberStatus,
        U.Profile_Pic ProfilePic,U.Display_Name AS userFullName,
        ' + @udfSummaryColumnWithAlias + '
    FROM Team_Members M 
    JOIN Users U ON M.Member_Id = U.User_Id
	'+IIF(@ColumnEncrytpionEnabled = 1 and @searchTextEncrypted is not null,'JOIN #tblSearchUserIds ts on ts.User_Id = U.User_Id','')+'
    LEFT JOIN UDF_Summary on M.Member_Id = UDF_Summary.User_Id '
    +IIF(@allowedUserIdsForAdminAccessCount > 0,' JOIN #tblAllowedUserIds t ON t.User_Id = U.User_Id ',' ')+
    'WHERE M.Team_Id = '+CAST(@teamId as NVARCHAR(10))+'
	AND U.User_status <>2
    AND (('+CAST(@memberStatus as NVARCHAR(10))+' = 0 AND M.Member_Status <> 5) OR '+CAST(@memberStatus as NVARCHAR(10))+' = M.Member_Status)'
    +IIF(@ColumnEncrytpionEnabled = 0 and @searchText is not null,
    ' AND (
            (U.First_Name IS NOT NULL AND U.First_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''') 
            OR 
            (U.Last_Name IS NOT NULL AND U.Last_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
            OR
            (U.User_Name IS NOT NULL AND U.User_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
			OR
			(U.Display_Name IS NOT NULL AND U.Display_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
        )',''
    )+
    'ORDER BY ' + IIF (@columnEncrytpionEnabled = 1, ' u.Updated_On', ISNULL(@orderBy,' u.Display_Name')) +'
    '+ ISNULL(@orderByType, 'ASC')+'
    OFFSET '+CAST(@offset as NVARCHAR(10))+' ROWS FETCH NEXT '+CAST(@limit as NVARCHAR(10))+' ROWS ONLY'    

	EXEC(@teamDetailsQuery)
	
END
GO
---- End of Script 1


CREATE OR ALTER PROCEDURE [dbo].[GetTeamsForUser]

    @userId INT,
    @teamStatus NVARCHAR (100),
	@offset INT,
	@fetchCount INT,  
	@searchText NVARCHAR(MAX),
    @fetchContentAssignmentTeams BIT
AS
BEGIN
	DECLARE 
        @canFilterByMyTeam BIT = 0,
        @canFilterByOtherTeam BIT = 0,
        @canFilterByPendingCount BIT = 0,
		@Member_Status_Invited INT = 1,
		@Member_Status_Enrolled INT = 2,
		@Member_Status_Rejected INT = 3,
		@Member_Status_Unenrolled INT = 4,
		@Member_Status_Requested INT = 5
		
    --  DROP TABLE IF EXISTS #tblTeamStatus
	--  DROP TABLE IF EXISTS #tblAllowedUserIds
	--  DROP TABLE IF EXISTS #enrolledTeamMembersCount

    CREATE TABLE #tblTeamStatus
    (
        teamStatus INT
    );

	CREATE TABLE #enrolledTeamMembersCount
	(
		enrolledCount INT,
		teamId INT
	);

    CREATE TABLE #tblAllowedUserIds
    (
        User_Id INT
    );

    INSERT INTO #tblAllowedUserIds
        SELECT 
            User_Id 
        FROM dbo.GetAllowedUserIdsForAdminAccess(@userId)

	DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds)
	
	IF @allowedUserIdsForAdminAccessCount > 0
        INSERT INTO #tblAllowedUserIds SELECT @userId
		
	DECLARE @likeSearch NVARCHAR(150)= '%' + @searchText + '%'

		
	DECLARE @enrolledQuery NVARCHAR(MAX) = N'SELECT 
												COUNT(Tm.Team_Id),Tm.Team_id
											 FROM Team_Members Tm '
											 +IIF(@allowedUserIdsForAdminAccessCount > 0,'JOIN #tblAllowedUserIds t ON t.User_Id = Tm.Member_Id ',' ')+ ' 
											  join Users on Users.user_id =  Tm.Member_Id 
											  WHERE Tm.Member_Status=' + cast(@Member_Status_Enrolled as varchar(10))+ '
											  AND Users.User_status <> 2
											  GROUP By Tm.Team_Id'

	INSERT INTO #enrolledTeamMembersCount
		EXEC(@enrolledQuery)

    INSERT INTO #tblTeamStatus
        SELECT value FROM OPENJSON(@teamStatus)
	
    SET @canFilterByMyTeam = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 1) THEN 1 ELSE 0 END)
    SET @canFilterByOtherTeam = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 2) THEN 1 ELSE 0 END)
    SET @canFilterByPendingCount = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 3) THEN 1 ELSE 0 END)
    
    DECLARE @Query NVARCHAR(MAX)=N'SELECT
	(
		(SELECT 
			COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND ' + cast(@canFilterByMyTeam as varchar(10))+ ' = 1
		AND (T.Team_Name like '''+CAST(@likeSearch as NVARCHAR(150))+''')
		AND  ((T.Created_By = ' + cast(@userId as varchar(10))+ '  OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = ' + cast(@userId as varchar(10))+ ' AND Member_Status =' + cast(@Member_Status_Enrolled as varchar(10))+ ' AND ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0)))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))'
		+
        IIF((@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0)) ,
        '+(SELECT 
			COUNT(Team_Id)  
		FROM Teams T 
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND ' + cast(@canFilterByOtherTeam as varchar(10))+ ' = 1
		AND (T.Team_Name like '''+CAST(@likeSearch as NVARCHAR(150))+''')
		AND  ( T.Team_Type = 1 AND T.Created_By <> ' + cast(@userId as varchar(10))+ ' AND ((( ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = ' + cast(@userId as varchar(10))+ ' AND(Member_Status = ' + cast(@Member_Status_Enrolled as varchar(10))+ ' OR Member_Status = ' + cast(@Member_Status_Rejected as varchar(10))+ ')))) OR ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))'
        ,
		'')
		+
		IIF((@canFilterByMyTeam = 0 AND @canFilterByPendingCount = 1),
		'+(SELECT 
	        COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( (T.Created_By = ' + cast(@userId as varchar(10))+ ' AND EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = ' + cast(@Member_Status_Requested as varchar(10))+ ')))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))',
		'')
		+
	')'

	EXEC(@Query)

    SELECT 
        COUNT(Team_Id)  
    FROM Teams T  
    WHERE T.Is_Disabled = 0  
    AND ISJSON(T.Team_Metadata) =1
	AND  ((T.Created_By = @userId OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND Member_Status =@Member_Status_Enrolled AND @fetchContentAssignmentTeams = 0)))
	AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	
	IF (@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0))
	BEGIN
		SELECT 
			COUNT(Team_Id)  
		FROM Teams T 
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( T.Team_Type = 1 AND T.Created_By <> @userId AND (@fetchContentAssignmentTeams = 1 OR (@fetchContentAssignmentTeams = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND(Member_Status = @Member_Status_Enrolled OR Member_Status = @Member_Status_Rejected)))))
		AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	END
	ELSE
	BEGIN
		SELECT 0
	END
  	
	IF (@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0))
	BEGIN
		SELECT 
	        COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( (T.Created_By = @userId AND EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested)))
		AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	END
	ELSE
	BEGIN
		SELECT 0
	END
  	
    SELECT
        T.Team_Id teamId,T.Team_Type teamType,T.Team_Name teamName,
        T.Team_Description teamDescription,T.Team_Image_URL teamImageUrl,
        T.Created_By teamCreatedBy,T.Is_Disabled isDisabled, T.Team_Metadata teamMetadata ,
        ISNULL(tc.enrolledCount, 0) enrolledTeamMemberCount ,
        (CASE WHEN T.Created_By = @userId THEN (SELECT COUNT(1) FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested) ELSE 0 END) membershipApprovalPendingRequestCount 
    FROM Teams T
	LEFT JOIN #enrolledTeamMembersCount tc ON tc.teamId = T.team_Id
    WHERE
    T.Is_Disabled = 0
    AND (@searchText is null OR T.Team_Name like '%'+@searchText+'%')
	AND ISJSON(T.Team_Metadata) =1
	AND 1 = (CASE 
                WHEN @canFilterByMyTeam = 1
                    AND (T.Created_By = @userId OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND Member_Status = @Member_Status_Enrolled AND @fetchContentAssignmentTeams = 0)) 
                    AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1 
                WHEN @canFilterByOtherTeam = 1 
				     AND ((@allowedUserIdsForAdminAccessCount = 0 OR @fetchContentAssignmentTeams = 0))
                     AND  ( T.Team_Type = 1 AND T.Created_By <> @userId AND (@fetchContentAssignmentTeams = 1 OR (@fetchContentAssignmentTeams = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND(Member_Status = @Member_Status_Enrolled OR Member_Status = @Member_Status_Rejected)))))
					 AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1
                WHEN @canFilterByPendingCount = 1 
				     AND ((@allowedUserIdsForAdminAccessCount = 0 OR @fetchContentAssignmentTeams = 0))
                     AND ( (T.Created_By = @userId AND EXISTS (SELECT TM.Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested))) 
                     AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1
                ELSE 0
            END)
    ORDER BY T.Team_name DESC
    OFFSET @offset ROWS FETCH NEXT ISNULL(@fetchCount,20000) ROWS ONLY
END

GO
---- End of Script 2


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
	@isMyPeopleReport BIT = 0,
	@fetchDistinctBatchUsersCount BIT = 0,
	@teamFilterIds nvarchar(MAX)= null,
	@isLearnerLevelReport BIT = 0,
	@skillIds NVARCHAR(MAX) = null,
	@isExternalApi bit = 0,
	@versionFilterNumbers NVARCHAR(MAX) = null,
	@fetchLatestVersions bit = 0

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
--DROP TABLE IF EXISTS #tblModuleAssesmentCount
--DROP TABLE IF EXISTS #tblModuleAudienceBatchMeta
-- DROP TABLE IF EXISTS #tblMaxModuleVersionIds
-- DROP TABLE IF EXISTS #tblModuleVersions

DECLARE @Query AS NVARCHAR(MAX) = null
DECLARE @iltDetailsQuery NVARCHAR(MAX) = null 
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = null 
DECLARE @batchDetailsQuery NVARCHAR(MAX)  = null
DECLARE @OrderByQuery AS NVARCHAR(MAX)  = null
DECLARE @moduleAudienceFilter NVARCHAR(MAX)  = null
DECLARE @timeZone VARCHAR(50)  = null
DECLARE @fullDayHours DECIMAL = null
DECLARE @dateType NVARCHAR(30) = null
DECLARE @moduleDetails NVARCHAR(MAX)  = null
DECLARE @timeSpentDetails NVARCHAR(MAX) = null

DECLARE @ColumnEncrytpionEnabled BIT = null
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @isContentRetirementEnabled BIT = ISNULL((
	SELECT 
		1 
	FROM Application_Settings
	Where setting_id = 33 AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0)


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
DECLARE @displayTime BIT  = null
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX) = null
DECLARE @ModuleAttributes AS NVARCHAR(MAX) = null
DECLARE @applyDateFilterOn NVARCHAR(MAX)  = null
SET @applyDateFilterOn  = ''

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX) = null
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX) = null
DECLARE @ManagerColumnName AS NVARCHAR(MAX) = null
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX) = null
DECLARE @ManagerTableColumns AS NVARCHAR(MAX) = null
DECLARE @SelectColumns NVARCHAR(MAX)  = null

DECLARE @enableSessionsForBatches BIT = null
DECLARE @externalTrainingEnabled BIT = null
DECLARE @displayProgramCategory BIT  = null
DECLARE @isClassroomModulesExists BIT = null;
DECLARE @isVersionEnabled BIT = null;
SET @displayProgramCategory = 0
SET @isClassroomModulesExists = 0;
SET @isVersionEnabled = 0;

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
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration (mins)]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (mins)]')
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
declare @aliasModuleCost varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleCost','[Module Cost]')
declare @aliasIsRetired varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsRetired','[Retirement Status]')
declare @aliasVersionNumber varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'VersionNumber','[Version Number]')

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
SET @applyDateFilterOn = ''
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

DECLARE @ModuleAudiencesTable NVARCHAR(30) = null
SET @ModuleAudiencesTable =  'Module_Audiences'

IF(@moduleId is null and @moduleIds is null) AND ISNULL(@isReport, 0) = 0
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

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

DECLARE @ModuleAttributeColumns as VARCHAR(MAX) = null
IF @isLearnerLevelReport = 0
BEGIN
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B
END

DECLARE @TableColumns NVARCHAR(MAX) = null
SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> '' AND @isLearnerLevelReport = 0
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

IF @fetchManagerDetails = 1 AND @isLearnerLevelReport = 0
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
Result NVARCHAR(20)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000),
IsRetired bit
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

CREATE TABLE #tblMaxModuleVersionIds
(
	moduleId INT
)

CREATE TABLE #tblModuleVersions
(
	versionNumber INT
)

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.selfpacedModuleConfig.versionConfig') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 44) IS NOT NULL
BEGIN
	SELECT 
		@isVersionEnabled = ISNULL(JSON_VALUE(Setting_Value,'$.selfpacedModuleConfig.versionConfig.isVersionEnabled'),CAST(0 AS BIT))
	FROM Application_Settings 
	WHERE Setting_Id = 44
END


IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END


if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags,@skillIds

IF(@fetchLatestVersions = 1)
BEGIN
	INSERT INTO #tblMaxModuleVersionIds
	SELECT
		M.Module_Id AS moduleId
	FROM #tblFilteredModuleIds fmi
	INNER JOIN Modules M ON fmi.Module_Id = M.Module_ID
	INNER JOIN (
		SELECT
			MAX(Md.Version_Number) AS versionNumber,
			ISNULL(Md.Parent_Module_Id, Md.Module_Id) AS moduleId
		FROM Modules Md
		WHERE Md.Module_State IN (2, 4)
		GROUP BY ISNULL(Md.Parent_Module_Id, Md.Module_Id)
	) maxVersion ON (ISNULL(M.Parent_Module_Id, M.Module_Id) = maxVersion.moduleId) AND (maxVersion.versionNumber IS NULL OR M.Version_Number = maxVersion.versionNumber)
END

IF(@versionFilterNumbers IS NOT NULL)
BEGIN
	INSERT INTO #tblModuleVersions
	SELECT VALUE FROM STRING_SPLIT(@versionFilterNumbers,',')
END



CREATE TABLE #tblModuleAssesmentCount
(
	Module_Id INT,
	Assesment_Count INT
)

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4) AND (ISNULL(@fetchIltDetails, 0) = 0 OR ISNULL(@isExternalApi, 0 ) = 1)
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

SET @moduleAudienceFilter =
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
        ' where '
        + IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','')
        + IIF(@inProgress is not null, '(Is_Complete = 0 and ((Completion_Percentage > 0 and  Completion_Percentage < 100) or started_on is not null)) and','')
        + IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0 and started_on is null) and','')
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

IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 1)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	' + @moduleAudienceFilter + ' and mb.Batch_Status <> 1
	'
	EXEC(@Query)
END


IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 0)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	' + @moduleAudienceFilter + ' and mb.Batch_Status <> 1
	'
	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT
		#tblUserBatches.User_Id,
		#tblUserBatches.Module_Id,
		batchId,
		Batch_Status
	FROM #tblUserBatches
	JOIN  ' + @ModuleAudiencesTable + ' ON  ' + @ModuleAudiencesTable + '.Module_ID = #tblUserBatches.Module_Id AND  ' + @ModuleAudiencesTable + '.User_Id = #tblUserBatches.User_Id
	CROSS APPLY 
	OPENJSON(Audience_Metadata,''$.additionalBatches'')
	WITH (
		batchId int ''$.batchId''
	)
	'
	EXEC(@Query)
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

IF @fetchAssesmentDetail = 1 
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
	inner join #tblFilteredUserIds on  ActivityScores_View.UserId = #tblFilteredUserIds.User_Id

	Insert Into #tblModuleAssesmentCount
	Select distinct
			tblIds.Module_Id,Count(1) over(Partition by tblIds.Module_Id)
			From #tblFilteredModuleIds tblIds
			Join Module_Activities_Mapping mam on mam.Module_ID = tblIds.Module_Id
			Join Activities a on a.Activity_ID = mam.Activity_ID 
			Where
			(a.Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(mam.Activity_Id) = 1
			or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
			group by JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId'),tblIds.Module_Id
			order by tblIds.Module_Id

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
	) as [Secondary_Tag],
    CASE 
            WHEN Modules.Is_Retired = 1 AND (DATEDIFF(SECOND,GETUTCDATE(), Modules.Removed_On) ) < 0 THEN 1 
            ELSE 0 
    END AS [IsRetired]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @moduleDetails = N''+ IIF(@fetchIltDetails = 1, ' CASE WHEN Modules.Module_Type = 4 THEN Batch_Start_Date ELSE Completion_Due_Date end as ', '
Completion_Due_Date as ')+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)') +
'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',
'

SET @timeSpentDetails = N' case
							when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
							'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
								'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)')+
							'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
							else null end as ' + @aliasEstimatedDuration + ',
						   case
							when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time))
							when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
							when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
							'+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4 AND iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND (iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'') then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,1,1),0))',
							    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
							'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent)
							when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
							else null end as ' + @aliasTimeSpent + ','

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 1 OR @isLearnerLevelReport = 1 ,'', ' Users.User_Id as UserId, ') + '
' + IIF(@isLearnerLevelReport = 0 , ' User_Name as ' + @aliasUserName + ', ','') + '
' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
' + IIF(@isLearnerLevelReport = 0 ,' Display_Name as ' + @aliasUserDisplayName + ',  Email, ','') + '
' + IIF(@isLearnerLevelReport = 0 , 'case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', ','')
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' '
+IIF(ISNULL(@isReport,0) = 0, ' #tblFilteredModuleAndUserIds.Batch_Id as Batch_Id, ','') + ' '
+ IIF(@isClassroomModulesExists = 1 AND ISNULL(@fetchIltDetails, 0) = 0, 'Module_Name + CASE WHEN (Batch_Name is not null) then ''-'' + Batch_Name else '''' end', 'Module_Name') + ' as ' + @aliasModuleName + ', ' 
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', '
+IIF(ISNULL(@isReport,0) = 0,'Modules.Module_Cost as '+ @aliasModuleCost + ', ' , '') +
+IIF( @isVersionEnabled = 1,'Modules.Version_Number as '+ @aliasVersionNumber + ', ' , ' ' ) +
+ IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  
+ IIF(@journeyId IS NULL AND @isLearnerLevelReport = 0,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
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
as '+ @aliasStartedOn + ',', IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) else Started_On end as ' + @aliasStartedOn + ',', '')) + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 
' ' + @moduleDetails + '','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time)) 
 when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
 '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4 AND iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND ( iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'') then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,1,1),0))',
	'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
 'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent) 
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
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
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
	ELSE CAST(Completion_Percentage as decimal(5,2)) END) as ','CAST(Completion_Percentage as decimal(5,2)) as ')  + @aliasCompletionPercentage + ', ','') + '
	' + IIF(@isContentRetirementEnabled = 1 AND @fetchModuleSpecificDetails = 1 , IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.IsRetired as ', '(CASE WHEN #tblModuleDetails.IsRetired = 1 THEN ''Retired'' ELSE ''Active'' END) as ') + @aliasIsRetired + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' Batch_Start_Date ','
Published_On ') + ' ELSE Published_On END as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchCompletionDetails = 1, 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_End_Date
			ELSE NULL END',' Completed_On') + ' ELSE Completed_On END as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, 

			IIF(ISNULL(@isReport,0) = 0,
							'Is_Complete as ',
								IIF(@fetchIltDetails = 1,
								'(
										CASE WHEN Modules.Module_Type = 4
											THEN
												CASE WHEN 
													iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND (iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'')
												THEN ''Yes''
												ELSE ''No''
											END
										ELSE
											case when Is_Complete = 1 then ''Yes'' else ''No'' end 
											end
									) AS ',
								'case when Is_Complete = 1 then ''Yes'' else ''No'' end AS ' )) + @aliasIsComplete + ', ','') +' 
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',ISNULL(#tblModuleAssesmentCount.Assesment_Count,0) as ' + @aliasAssesmentCount + ''+IIF(@isLearnerLevelReport = 0,', ISNULL(PassCount,0) as ' + @aliasPassCount + '',' ')+', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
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
' + IIF((@isReport = 1 AND @isLearnerLevelReport = 0 ) AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF (@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') + '
' + IIF (@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '')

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
	end as ILTModuleType,
	isSurveyAttended
	from
	Classroom_Module_Users where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id ' + IIF(@isClassroomModulesExists = 1 AND ISNULL(@isReport, 0) = 0, ' and Batch_Id = #tblUserBatches.Batch_Id', '') + '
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
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 3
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
	inner join #tblModuleAudienceBatchMeta on Module_Batches.Module_Id = #tblModuleAudienceBatchMeta.moduleId and Module_Batches.Batch_Id = #tblModuleAudienceBatchMeta.batchId and #tblModuleAudienceBatchMeta.userId =  ' + @ModuleAudiencesTable + '.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	#tblModuleAudienceBatchMeta.batchId = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Modules.Module_Id AS moduleId,
    COUNT( Users.User_Id) AS totalUserCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 1 AND  ' + @ModuleAudiencesTable + '.Completed_On IS NOT NULL THEN 1 ELSE 0 END) AS CompletedCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 0 AND ( ' + @ModuleAudiencesTable + '.Completion_Percentage > 0 OR (Modules.Module_Type = 1 AND  ' + @ModuleAudiencesTable + '.Started_On IS NOT NULL)) THEN 1 ELSE 0 END) AS InProgressCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 0 AND  ' + @ModuleAudiencesTable + '.Completion_Percentage = 0 AND (Modules.Module_Type <> 1 OR  ' + @ModuleAudiencesTable + '.Started_On IS NULL) THEN 1 ELSE 0 END) AS NotStartedCount
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join  ' + @ModuleAudiencesTable + ' on  ' + @ModuleAudiencesTable + '.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN  ' + @ModuleAudiencesTable + ' on  ' + @ModuleAudiencesTable + '.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on  ' + @ModuleAudiencesTable + '.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on  ' + @ModuleAudiencesTable + '.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	group by Modules.Module_id ';

if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@moduleDetailQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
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
		inner join Modules ON Modules.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.Module_Id = #tblFilteredModuleIds.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id', '') + '
		' + @moduleAudienceFilter + '
		order by Module_Type, '+@ModuleAudiencesTable+'.Module_Id,'+@ModuleAudiencesTable+'.User_Id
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
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
		LEFT JOIN #tblModuleAssesmentCount on '+@ModuleAudiencesTable+'.Module_ID = #tblModuleAssesmentCount.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblUserBatches.Batch_Id', '') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId','SkillName'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + ' '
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
				'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	' 	case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			 ELSE AVG(UserScorePercentage) 
		END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	',case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
		    ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
		END'
	else
	',null'
	end
	+
	' as AssesmentResult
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
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		--+ REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') --Commenting this for because #tblModuleAudienceBatchMeta will be executed later.
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		IIF(@isClassroomModulesExists = 1, IIF(@moduleAudienceFilter <> '',' AND',' WHERE') + ' (Modules.Module_Type <> 4 OR (#tblUserBatches.User_Id IS NOT NULL)) ','') 
		+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, 
		 ' order by Users.Updated_On '  + ISNULL(@orderByType,'Asc') ,
		 ' order by '+' '
         + IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when (Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') 
		 + ISNULL(@orderByType,'Asc') + IIF(@orderBy IN ('AssesmentCount','PassCount','AverageScore','AssesmentResult'), ',Modules.Module_Id ','') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','')  )
		+ ' OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END


EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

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
				#tblFilteredModuleAndUserIds.User_Id,
				Manager_Type_Name as Manager_Type_Name,     
				User_Managers.Manager_Id as Manager_Id
				from #tblFilteredModuleAndUserIds
				left join User_Managers on #tblFilteredModuleAndUserIds.User_Id = User_Managers.User_Id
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
				#tblFilteredModuleAndUserIds.User_Id,
				case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
				User_Managers.Manager_Id as Manager_User_Id
				from #tblFilteredModuleAndUserIds
				left join User_Managers on #tblFilteredModuleAndUserIds.User_Id = User_Managers.User_Id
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

------Changeing Classroom_Module_Users View to this for better performance------------
	
		Select M.module_Id as moduleId,MA.User_Id as userId,audMeta.batchId as batchId
		INTO #tblModuleAudienceBatchMeta
		from Module_Audiences MA
		join Modules M ON M.Module_ID = MA.Module_ID
		JOIN #tblFilteredModuleAndUserIds on MA.Module_ID = #tblFilteredModuleAndUserIds.Module_Id AND MA.User_Id = #tblFilteredModuleAndUserIds.User_Id
		cross apply 
		( 
			select 
			JSON_VALUE(Audience_Metadata,'$.batchId') as batchId			
			union  
			select  
			batchId
			from OPENJSON(Audience_Metadata,'$.additionalBatches') 
			with 
			( 
				batchId int '$.batchId'
			) 
		)as audMeta 
		WHERE M.Module_Type = 4

--------------------------------

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT mud.User_Id, u.User_Status 
	FROM #tblFilteredModuleAndUserIdsWithDuplicates mud
	INNER JOIN Users u ON mud.User_Id = u.User_Id
	RETURN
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
LEFT JOIN #tblModuleAssesmentCount on #tblModuleAssesmentCount.Module_Id = #tblFilteredModuleAndUserIds.Module_ID
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join  ' + @ModuleAudiencesTable + ' on #tblFilteredModuleAndUserIds.User_Id =  ' + @ModuleAudiencesTable + '.User_Id  and #tblFilteredModuleAndUserIds.Module_ID =  ' + @ModuleAudiencesTable + '.Module_Id'
ELSE 
'INNER join  ' + @ModuleAudiencesTable + ' on #tblFilteredModuleAndUserIds.User_Id =  ' + @ModuleAudiencesTable + '.User_Id  and #tblFilteredModuleAndUserIds.Module_ID =  ' + @ModuleAudiencesTable + '.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@isClassroomModulesExists = 1 AND ISNULL(@isReport, 0) = 0, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.User_Id = #tblFilteredModuleAndUserIds.User_Id AND #tblUserBatches.Module_Id = #tblFilteredModuleAndUserIds.Module_Id AND #tblUserBatches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(ISNULL(@fetchIltDetails, 0) = 0, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on  ' + @ModuleAudiencesTable + '.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	'   case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			ELSE
				AVG(UserScorePercentage) 
	  	END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	', case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
			ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
	    END'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND  ' + @ModuleAudiencesTable + '.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end

IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	set @OrderByQuery = 'order by Modules.Module_Type, #tblFilteredModuleAndUserIds.Module_Id, #tblFilteredModuleAndUserIds.User_Id ' + ISNULL(@orderByType,'Asc') 
END
ELSE
BEGIN
	IF (ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		set @OrderByQuery = 'order by Users.Updated_On ' + ISNULL(@orderByType,'Asc') 
	END
	ELSE
	BEGIN
		set @OrderByQuery = ' order by '+' '
		+ IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when(Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') + '
		'+ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ',' ')
	END
END


EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)

END


GO
---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetBuzzPostsForCorp]
	@userId INT,
	@programId INT,
	@latestBuzzId INT,
	@buzzPostType INT,
	@offset INT,
	@rowCount INT,
	@totalBuzzCount INT = 0 OUTPUT,
	@returnData BIT = 1,
	@contextIds NVARCHAR(MAX),
	@relevanceFilters NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1,
	@sortType INT = 0,
	@dateFilterType INT = 0,
	@searchText NVARCHAR(MAX)
AS
BEGIN
    DECLARE @inludeAllShareTypes AS BIT;
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @OrderByQuery AS NVARCHAR (MAX);
    DECLARE @OrdeByType AS NVARCHAR (100);
    DECLARE @DateFilterQuery AS NVARCHAR (MAX);
    DECLARE @RelevanceQuery AS NVARCHAR (MAX);
    DECLARE @CommentedQuery AS NVARCHAR (MAX);
    DECLARE @searchQuery AS NVARCHAR (MAX);
    DECLARE @getAllPosts AS BIT;
    SET @inludeAllShareTypes = 0;
    SET @CommentedQuery = '';
    SET @getAllPosts = 0;
    IF (@shareType IS NULL)
        SET @inludeAllShareTypes = 1;
    IF (@relevanceFilters IS NULL
        OR LEN(@relevanceFilters) = 0)
        SET @getAllPosts = 1;
    DECLARE @tblContextIdsCount AS INT;
    SET @tblContextIdsCount = 0;
    DECLARE @tblContextIds TABLE (
        Context_Id INT);
    DECLARE @tblRelevanceIds TABLE (
        Relevance_Id INT);
    IF (@contextIds IS NOT NULL
        AND LEN(@contextIds) > 0)
        BEGIN
            INSERT INTO @tblContextIds
            SELECT Item
            FROM   UTIL_SplitString(@contextIds, ',');
            SELECT @tblContextIdsCount = COUNT(*)
            FROM   @tblContextIds;
        END
    IF (@relevanceFilters IS NOT NULL
        AND LEN(@relevanceFilters) > 0)
        BEGIN
            INSERT INTO @tblRelevanceIds
            SELECT Item
            FROM   UTIL_SplitString(@relevanceFilters, ',');
        END
    DECLARE @canIncludeMyPosts AS BIT;
    DECLARE @canIncludeOtherPosts AS BIT;
    DECLARE @canIncludeCommentedPosts AS BIT;
    SET @canIncludeMyPosts = 0;
    SET @canIncludeOtherPosts = 0;
    SET @canIncludeCommentedPosts = 0;
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 1)
        BEGIN
            SET @canIncludeMyPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 2)
        BEGIN
            SET @canIncludeOtherPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 3)
        BEGIN
            SET @canIncludeCommentedPosts = 1;
        END
    IF (@canIncludeMyPosts = 1
        AND @canIncludeOtherPosts = 1)
        BEGIN
            SET @getAllPosts = 1;
        END
    IF OBJECT_ID('tempdb..#tblProgramIds') IS NOT NULL
        DROP TABLE #tblProgramIds;
    IF OBJECT_ID('tempdb..#tblBuzzPosts') IS NOT NULL
        DROP TABLE #tblBuzzPosts;
    CREATE TABLE #tblProgramIds (
        Program_Id INT
    );
    CREATE TABLE #tblBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblProgramBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblSkillBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblModuleBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblDirectProgramBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblTeamBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblOpenBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblDirectBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblDraftPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblRelevancePosts (
        BuzzPost_Id INT
    );
    CREATE TABLE #tmpBuzzPostss (
        uniqueId            INT            IDENTITY (1, 1) PRIMARY KEY,
        buzzPostId          INT            NOT NULL,
        buzzPostContent     NVARCHAR (MAX) NOT NULL,
        buzzPostContextId   INT            NOT NULL,
        buzzPostShareType   INT            NOT NULL,
        buzzPostContextType INT            NOT NULL,
        buzzPostType        INT            NOT NULL,
        buzzPostMetaData    NVARCHAR (MAX) NOT NULL,
        createdOn           DATETIME       NOT NULL,
        updatedOn           DATETIME       NOT NULL,
        createdBy           INT            NOT NULL,
        status              INT            NOT NULL,
        viewCount           INT            NOT NULL,
        audioReplyCount     INT            NOT NULL,
        videoReplyCount     INT            NOT NULL,
        textReplyCount      INT            NOT NULL,
        totalReplyCount     INT            NOT NULL,
        attachmentsJson     NVARCHAR (MAX),
        isUnRead            BIT            NOT NULL,
        authorId            INT           ,
        authorProfileImage  NVARCHAR (500),
        commentedText       NVARCHAR (MAX),
        contextName         NVARCHAR (200),
        contextImage        NVARCHAR (MAX),
        businessRoleName    NVARCHAR (200)
    );
    CREATE TABLE #tmpUniqueBuzzPostIds (
        buzzPostId INT NOT NULL
    );
    IF @programId IS NOT NULL
        INSERT INTO #tblProgramIds
        SELECT @programId AS Program_Id;
    ELSE
        INSERT INTO #tblProgramIds
        SELECT DISTINCT Program_Id
        FROM   Skill_Users_Mapping
               INNER JOIN
               Skills
               ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
        WHERE  User_Id = @userId;
    IF @inludeAllShareTypes = 1
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblProgramBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   (SELECT TOP 1 Program_Name
                    FROM   Programs
                    WHERE  Program_Id = BuzzPosts.Buzz_Context_Id) AS contextName,
                    NULL AS contextImage
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 1
                   AND ((@tblContextIdsCount = 0
                         AND Buzz_Context_Id IN (SELECT Program_Id
                                                 FROM   #tblProgramIds))
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 3
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Skill_Name AS contextName,
                   NULL As contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   Skill_Users_Mapping
                   ON BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID
                      AND BuzzPost_Share_Type = 3
                   INNER JOIN
                   Skills
                   ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
            WHERE  BuzzPost_Share_Type = 3
                   AND Skill_Users_Mapping.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 7
        BEGIN
            INSERT INTO #tblModuleBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName,
                   Module_Image_URL AS moduleImage
            FROM   BuzzPosts
                   INNER JOIN
                   Module_Audiences
                   ON BuzzPosts.Buzz_Context_Id = Module_Audiences.Module_ID
                      AND BuzzPost_Share_Type = 7
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = Module_Audiences.Module_ID
            WHERE  BuzzPost_Share_Type = 7
                   AND Module_Audiences.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
            INSERT INTO #tblModuleBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName,
                   Module_Image_URL AS moduleImage
            FROM   BuzzPosts
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = BuzzPosts.Buzz_Context_Id
                   INNER JOIN
                   Skill_Users_Mapping AS SU
                   ON SU.Skill_ID = Modules.Skill_ID
                      AND User_Context_Id = 1
                   INNER JOIN
                   Skills AS S
                   ON S.Skill_ID = SU.Skill_Id
            WHERE  BuzzPost_Share_Type = 7
                   AND SU.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(0, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 2
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblDirectProgramBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 2
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR BuzzPosts.Created_By = @userId)
                   AND (BuzzPost_Type != 1
                        OR Buzz_Context_Id IN (SELECT Program_Id
                                               FROM   #tblProgramIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 4
        BEGIN
            INSERT INTO #tblTeamBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Team_Name AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   Team_Members
                   ON BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id
                      AND BuzzPost_Share_Type = 4
                   INNER JOIN
                   Teams
                   ON Team_Members.Team_Id = Teams.Team_Id
            WHERE  BuzzPost_Share_Type = 4
                   AND (@tblContextIdsCount = 0
                        OR Teams.Team_Id IN (SELECT Context_Id
                                             FROM   @tblContextIds))
                   AND Member_Id = @userId
                   AND Member_Status = 2
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 5
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 5
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 6
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 6
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR (BuzzPosts.Created_By = @userId
                            AND BuzzPost_MetaData NOT LIKE '%journey%'))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @isDraftIncluded = 1
        BEGIN
            INSERT INTO #tblDraftPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
            WHERE  (@inludeAllShareTypes = 1
                    OR BuzzPosts.BuzzPost_Share_Type = @shareType)
                   AND (@tblContextIdsCount = 0
                        OR (BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id
                                                          FROM   @tblContextIds)))
                   AND BuzzPosts.Created_By = @userId
                   AND Status = 1
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    BEGIN
        INSERT INTO #tblBuzzPosts
        SELECT *
        FROM   #tblProgramBuzzPosts
        UNION
        SELECT *
        FROM   #tblSkillBuzzPosts
        UNION
        SELECT *
        FROM   #tblDirectBuzzPosts
        UNION
        SELECT *
        FROM   #tblDirectProgramBuzzPosts
        UNION
        SELECT *
        FROM   #tblTeamBuzzPosts
        UNION
        SELECT *
        FROM   #tblOpenBuzzPosts
        UNION
        SELECT *
        FROM   #tblDraftPosts
        UNION
        SELECT *
        FROM   #tblModuleBuzzPosts;
    END
    SET @totalBuzzCount = (SELECT COUNT(1)
                           FROM   #tblBuzzPosts);
    SET @OrdeByType = CASE WHEN @sortType % 2 = 0 THEN 'asc' ELSE 'desc' END;
    SET @OrderByQuery = (CASE WHEN @sortType < 2 THEN 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc' WHEN @sortType < 4 THEN 'order by BuzzPosts.Updated_On ' + @OrdeByType WHEN @sortType < 6 THEN 'order by BuzzPosts.Created_On ' + @OrdeByType WHEN @sortType < 8 THEN 'order by BuzzPosts.View_Count ' + @OrdeByType WHEN @sortType < 10 THEN 'order by BuzzPosts.Text_Reply_Count ' + @OrdeByType ELSE '' END);
    SET @DateFilterQuery = (CASE WHEN @dateFilterType = 2 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0' WHEN @dateFilterType = 1 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' WHEN @dateFilterType = 4 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' WHEN @dateFilterType = 5 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' WHEN @dateFilterType = 6 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' WHEN @dateFilterType = 7 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' WHEN @dateFilterType = 8 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' WHEN @dateFilterType = 9 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' ELSE '' END);
    IF (@canIncludeCommentedPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT DISTINCT BuzzPost_Comments.BuzzPost_Id
            FROM   BuzzPost_Comments
                   INNER JOIN
                   BuzzPost_Views
                   ON BuzzPost_Comments.View_Id = BuzzPost_Views.View_Id
            WHERE  BuzzPost_Views.User_Id = @userId;
        END
    IF (@canIncludeMyPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT BuzzPost_Id
            FROM   #tblBuzzPosts
            WHERE  Created_By = @userId
                   AND Status = 2;
        END
    IF (@canIncludeOtherPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT BuzzPost_Id
            FROM   #tblBuzzPosts
            WHERE  Created_By != @userId;
        END
    IF ((@searchText IS NULL
         OR @searchText = ''))
        SET @searchQuery = '';
    ELSE
        IF ((@DateFilterQuery IS NOT NULL
             AND @DateFilterQuery != ''))
            SET @searchQuery = ' and BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
        ELSE
            SET @searchQuery = ' where BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
    IF (@getAllPosts != 1)
        BEGIN
            SET @CommentedQuery = ' INNER JOIN #tblRelevancePosts ON BuzzPosts.BuzzPost_Id = #tblRelevancePosts.BuzzPost_Id ';
        END
    SET @Query = '
INSERT INTO #tmpBuzzPostss
select 
BuzzPosts.BuzzPost_Id as buzzPostId,
BuzzPost_Content as buzzPostContent,
Buzz_Context_Id as buzzPostContextId,
BuzzPost_Share_Type as buzzPostShareType,
Buzz_Context_Type as buzzPostContextType,
BuzzPost_Type as buzzPostType,
BuzzPost_MetaData as buzzPostMetaData,
BuzzPosts.Created_On createdOn,
BuzzPosts.Updated_On as updatedOn,
BuzzPosts.Created_By as createdBy,
BuzzPosts.Status as status,
View_Count as viewCount,
Audio_Reply_Count as audioReplyCount,
Video_Reply_Count as videoReplyCount,
Text_Reply_Count as textReplyCount,
Reply_Count as totalReplyCount,
( 
	select 
	BuzzPost_Id as buzzPostId,
	Attachment_Id as attachmentId,
	Attachment_MetaData as attachmentMetaData,
	File_Extn as fileExtension,
	Orginal_File_Url as fileUrl,
	Is_Downloadable as isDownloadable
	from BuzzPost_Attachments
	where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	FOR JSON PATH
) as attachmentsJson,
cast((

	 case when BuzzPosts.Created_By = ' + CAST (@userId AS VARCHAR (20)) + ' 
	 AND 
	(
		(
			not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' + CAST (@userId AS VARCHAR (20)) + ' 
			) 
			and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
		) 
		OR 
		(
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = ' + CAST (@userId AS VARCHAR (20)) + '  order by Viewed_On desc)
			<
			-- Latest comment posted by other users
			(select top 1 buzzcomment.Commented_On from BuzzPost_Comments buzzcomment JOIN BuzzPost_Views buzzView on 
			buzzcomment.View_Id = buzzView.View_Id  where buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id AND
			buzzView.User_Id != ' + CAST (@userId AS VARCHAR (20)) + '  order by buzzcomment.Commented_On desc)
		)
	)
	then 1
	
	
	when Buzzposts.Created_By != ' + CAST (@userId AS VARCHAR (20)) + ' 
	AND 

	not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' + CAST (@userId AS VARCHAR (20)) + ' 
	)	
	then 1

	else 0

	end
) as bit) as isUnRead,
User_Id as authorId,
Profile_Pic as authorProfileImage,
null as commentedText,
contextName,
contextImage,
(
	select Role_Name from Business_Roles
	where Role_Id in
	(
		select Role_Id from User_Business_Role_Mapping where User_Id = Users.User_Id
	)
) as businessRoleName
from #tblBuzzPosts
inner join BuzzPosts  on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
inner join Users on BuzzPosts.Created_By = Users.User_Id
' + @CommentedQuery + ' ' + @DateFilterQuery + @searchQuery + ' ' + @OrderByQuery + ' OFFSET ' + CAST (@offset AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY';
    IF (@returnData = 1)
        BEGIN
            EXECUTE (@Query);
        END
    INSERT INTO #tmpUniqueBuzzPostIds
    SELECT DISTINCT buzzPostId
    FROM   #tmpBuzzPostss;

    --SET @Query = '
Select
#tmpBuzzPostss.buzzPostId,
buzzPostContent,
buzzPostContextId,
buzzPostShareType,
buzzPostContextType,
buzzPostType,
buzzPostMetaData,
createdOn,
updatedOn,
createdBy,
status,
viewCount,
audioReplyCount,
videoReplyCount,
textReplyCount,
totalReplyCount,
attachmentsJson,
isUnRead,
(Select Display_Name from Users where User_Id = authorId) as authorName,
authorProfileImage,
(case when isUnRead = 1
then 
(select top(1)  us.Display_Name as fullName

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
 )
else null end ) as commentedName,
(case when isUnRead = 1
then 
(select top(1)  

			(	
				case when bc.Reply_To_Comment_Id != 0

				then 0 

				else 1 

				end

			) as commentType

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
 )
else null end ) as commentedType,
(case when isUnRead = 1
then 
(select top(1)  

			bc.Commented_On as commentedOn

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
)
else null end ) as commentedOn,
contextName,
contextImage,
businessRoleName	
from #tmpBuzzPostss
INNER JOIN #tmpUniqueBuzzPostIds on #tmpBuzzPostss.buzzPostId = #tmpUniqueBuzzPostIds.buzzPostId
order by uniqueId
END
GO
---- End of Script 4


IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 101)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		101,
		'Trainer - A {term_module_1} is retired or is nearing retirement',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ContentRetirement-trainer.html',
		'trainerDisplayName,moduleTerminology,modulesTerminology,journeyTerminology,learnersTerminology',
		'A {{moduleTerminology}} is retired or is nearing retirement',
		N'<tr align="center" style="display: block; height: 44px"><td align="center" style="font-weight: bold; font-size: 22px">Retiring {{modulesTerminology}}</td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px; font-weight: normal; display: block">&emsp;&emsp;&emsp;Hey {{trainerDisplayName}}, The following retiring/retired {{modulesTerminology}} are a part of certain {{journeyTerminology}}/collections created by you. To ensure continuous learning for your {{learnersTerminology}}, please consider adding replacements for these {{modulesTerminology}}.</td></tr>',
		' ',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		'{"timerConfig": "* * * * 1","category":"{term_mooc_module_1}","categoryOrder":50,"toIncludeMandatoryModules": false, "moduleTypes": [], "enrollmentTypes": [],"managerTypesToCc": [],"toIncludeModuleTypes": false,"toIncludeEnrollmentTypes": false}',
		N'{"Email_Type_Description":{}}'
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 101)
BEGIN
	INSERT INTO Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
	VALUES
	(
		101,
		1,
		1,
		null,
		'A {{moduleTerminology}} is retired or is nearing retirement',
		'<tr align="center" style="display: block; height: 44px"><td align="center" style="font-weight: bold; font-size: 22px">Retiring {{modulesTerminology}}</td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px; font-weight: normal; display: block">&emsp;&emsp;&emsp;Hey {{trainerDisplayName}}, The following retiring/retired {{modulesTerminology}} are a part of certain {{journeyTerminology}}/collections created by you. To ensure continuous learning for your {{learnersTerminology}}, please consider adding replacements for these {{modulesTerminology}}.</td></tr>',
		' ',
		'',
		GETUTCDATE()
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 102)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		102,
		'Admin - A {term_module_1} is retired or is nearing retirement',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ContentRetirement-admin.html',
		'adminDisplayName,modulesTerminology,moduleTerminology,contentRetirementScreenUrl',
		'A {{moduleTerminology}} is retired or is nearing retirement',
		N'<tr align="center" style="display: block; height: 60px"><td align="center" style="font-weight: bold; font-size: 22px">Retiring {{modulesTerminology}}</td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px; font-weight: normal; display: block">&emsp;&emsp;&emsp;Hey {{adminDisplayName}}, One or more of your {{modulesTerminology}} are set to be retired. Please visit the Manage Content page for full details.</td></tr><tr height="80px"><td align="start"></td></tr><tr><td align="center"><a class="primary-button" href="{{contentRetirementScreenUrl}}">View Dashboard</a></td></tr>',
		' ',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		'{"timerConfig": "* * * * 1","category":"{term_mooc_module_1}","categoryOrder":50,"toIncludeMandatoryModules": false, "moduleTypes": [], "enrollmentTypes": [],"managerTypesToCc": [],"toIncludeModuleTypes": false,"toIncludeEnrollmentTypes": false}',
		N'{"Email_Type_Description":{}}'
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 102)
BEGIN
	INSERT INTO Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
	VALUES
	(
		102,
		1,
		1,
		null,
		'A {{moduleTerminology}} is retired or is nearing retirement',
		'<tr align="center" style="display: block; height: 60px"><td align="center" style="font-weight: bold; font-size: 22px">Retiring {{modulesTerminology}}</td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px; font-weight: normal; display: block">&emsp;&emsp;&emsp;Hey {{adminDisplayName}}, One or more of your {{modulesTerminology}} are set to be retired. Please visit the Manage Content page for full details.</td></tr><tr height="80px"><td align="start"></td></tr><tr><td align="center"><a class="primary-button" href="{{contentRetirementScreenUrl}}">View Dashboard</a></td></tr>',
		' ',
		'',
		GETUTCDATE()
	)
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 101 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(101,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ContentRetirement-trainer.html',
	N'أ {{moduleTerminology}} متقاعد أو على وشك التقاعد',
	N'<tr align="center" style="display: block; height: 44px"><td align="center" style="font-weight:old;font-size: 22px">إيقاف {{modulesTerminology}}</ td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px;font-weight:normal;display:block">&emsp;&emsp;&emsp;مرحبًا {{trainerDisplayName}}، يعد المتقاعدون/المتقاعدون {{modulesTerminology}} جزءًا من {{journeyTerminology}}/مجموعات محددة أنشأتها أنت. لضمان التعلم المستمر للمتعلمين، يرجى التفكير في إضافة بدائل لهذه {{modulesTerminology}}.</td></tr>',
	N'',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 102 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(102,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ContentRetirement-admin.html',
	N'أ {{moduleTerminology}} متقاعد أو على وشك التقاعد',
	N'<tr align="center" style="display: block; height: 60px"><td align="center" style="font-weight:old;font-size: 22px">إيقاف {{modulesTerminology}}</ td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px;font-weight:normal;display:block">&emsp;&emsp;&emsp;مرحبًا {{adminDisplayName}}، واحد تم تعيين أو أكثر من {{modulesTerminology}} على التقاعد. يرجى زيارة صفحة إدارة المحتوى للحصول على التفاصيل الكاملة.</td></tr><tr height="80px"><td align="start"></td></tr><tr><td align=" center"><a class="primary-button" href="{{contentRetirementScreenUrl}}">عرض لوحة التحكم</a></td></tr>',
	N'',GETUTCDATE(),GETUTCDATE())
END
GO
---- End of Script 5


WITH CTEModuleAudiences AS (
    SELECT
        User_Id,
        Module_ID,
        Audience_Batch_Id,
        Participation_log,
        Is_Complete,
        Completion_Percentage
    FROM
        Module_Audiences
    WHERE
        Is_Complete = 0 AND 
        Completion_Percentage = 0 AND
        ISJSON(Participation_log) > 0
),

CTESettings AS (
    SELECT
        CAST(JSON_VALUE(Setting_Value, '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) AS ConsiderAllSessionAttendance,
		CAST(JSON_VALUE(Setting_Value, '$.classroomModuleConfig.completionOnlyOnSurveySubmission') AS BIT) AS SurveyMandatory
    FROM
        Application_Settings
    WHERE
        Setting_Id = 44
),

CTEpresentInBatch AS (
    SELECT
        User_Id,
        Module_ID,
        Audience_Batch_Id AS Batch_Id
    FROM
        CTEModuleAudiences
    WHERE
        ISJSON(Participation_log) > 0
        AND (
            JSON_QUERY(Participation_log, '$.sessionParticipationLog') IS NULL
            OR JSON_QUERY(ISNULL(NULLIF(Participation_log, ''), '{}'), '$.sessionParticipationLog') = '[]'
        )
        AND JSON_VALUE(ISNULL(NULLIF(Participation_log, ''), '{}'), '$.attendance') = 0
),

CTEPresentInAnySession AS (
    SELECT
        MA.User_Id,
        MA.Module_ID,
        MA.Audience_Batch_Id AS Batch_Id
    FROM
        CTEModuleAudiences MA
    JOIN CTESettings S ON S.ConsiderAllSessionAttendance = 0
    WHERE
        ISJSON(MA.Participation_log) > 0
        AND JSON_QUERY(MA.Participation_log, '$.sessionParticipationLog') IS NOT NULL
        AND JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog') <> '[]'
        AND EXISTS (
            SELECT attendance
            FROM OPENJSON(JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog'))
            WITH (
                attendance INT '$.attendance'
            )
            WHERE attendance = 0
        )
),

CTEPresentInAllSessions AS (
    SELECT
		MA.User_Id,
        MA.Module_ID,
        MA.Audience_Batch_Id AS Batch_Id
    FROM
        CTEModuleAudiences MA
    JOIN CTESettings S ON S.ConsiderAllSessionAttendance = 1
    WHERE
        ISJSON(MA.Participation_log) > 0
        AND JSON_QUERY(MA.Participation_log, '$.sessionParticipationLog') IS NOT NULL
        AND JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog') <> '[]'
        AND ( 
				0
				=
				ALL
				(
					SELECT attendance
					FROM OPENJSON(JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog'))
					WITH (
						attendance INT '$.attendance'
					)
				)
        )
),

CTEAllModuleAudiences AS (
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEpresentInBatch
    UNION
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEPresentInAnySession
    UNION
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEPresentInAllSessions
),

CTEModuleAudiencesWithSurveyStatus AS (
    SELECT
	    AMA.User_Id,
        AMA.Module_Id,
        AMA.Batch_Id,
        MB.Updated_On AS Completed_On,
		CASE
			WHEN S.SurveyMandatory = 1 THEN 
				CASE
					WHEN EXISTS (
						SELECT 1
						FROM Evaluations E
						WHERE E.Evaluation_Entity_Id = AMA.Module_Id
						AND EXISTS (
							SELECT 1
							FROM Evaluation_Audiences EA
							JOIN Evaluation_Runs ER ON EA.Evaluation_Run_Id = ER.Evaluation_Run_Id
							WHERE EA.Evaluation_Id = E.Evaluation_Id
							AND ER.Evaluation_Run_Entity_Id = MB.Batch_Id
							AND EA.Evaluator_User_Id = AMA.User_Id
							AND EA.Evaluation_Status = 1
						)
					) THEN 1
					ELSE 0
				END
			ELSE 1
		END AS IncludeRow
    FROM
        CTEAllModuleAudiences AMA
		JOIN Module_Batches MB ON MB.Batch_Id = AMA.Batch_Id
		CROSS APPLY CTESettings S
),

CTEModuleAudiencesToUpdate AS (
	select * from CTEModuleAudiencesWithSurveyStatus where IncludeRow = 1
)

UPDATE MA
SET MA.Is_Complete = 1, MA.Completed_On = MAU.Completed_On, MA.Completion_Percentage = 100, MA.Updated_On = GETUTCDATE()
FROM Module_Audiences MA
JOIN CTEModuleAudiencesToUpdate MAU ON MA.Module_ID = MAU.Module_Id and MA.User_Id = MAU.User_Id
GO
---- End of Script 6


WITH CTEModuleAudiences AS (
    SELECT
        User_Id,
        Module_ID,
        Audience_Batch_Id,
        Participation_log,
        Is_Complete,
        Completion_Percentage
    FROM
        Module_Audiences
    WHERE
        Is_Complete = 1 AND 
        Completion_Percentage = 100 AND
        ISJSON(Participation_log) > 0
),

CTESettings AS (
    SELECT
        CAST(JSON_VALUE(Setting_Value, '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) AS ConsiderAllSessionAttendance,
		CAST(JSON_VALUE(Setting_Value, '$.classroomModuleConfig.completionOnlyOnSurveySubmission') AS BIT) AS SurveyMandatory
    FROM
        Application_Settings
    WHERE
        Setting_Id = 44
),

CTEAbsentInBatch AS (
    SELECT
        User_Id,
        Module_ID,
        Audience_Batch_Id AS Batch_Id
    FROM
        CTEModuleAudiences
    WHERE
        ISJSON(Participation_log) > 0
        AND (
            JSON_QUERY(Participation_log, '$.sessionParticipationLog') IS NULL
            OR JSON_QUERY(ISNULL(NULLIF(Participation_log, ''), '{}'), '$.sessionParticipationLog') = '[]'
        )
        AND JSON_VALUE(ISNULL(NULLIF(Participation_log, ''), '{}'), '$.attendance') IN (1,2)
),

CTEAbsentInAllSession AS(
	SELECT
        MA.User_Id,
        MA.Module_ID,
        MA.Audience_Batch_Id AS Batch_Id
    FROM
        CTEModuleAudiences MA
    JOIN CTESettings S ON S.ConsiderAllSessionAttendance = 0
    WHERE
        ISJSON(MA.Participation_log) > 0
        AND JSON_QUERY(MA.Participation_log, '$.sessionParticipationLog') IS NOT NULL
        AND JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog') <> '[]'
        AND NOT EXISTS
		(
	            SELECT attendance
				FROM OPENJSON(JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog'))
				WITH (
						attendance INT '$.attendance'
					)
				WHERE attendance = 0
		)
),

CTEAbsentInAnySessions AS (
    SELECT
		MA.User_Id,
        MA.Module_ID,
        MA.Audience_Batch_Id AS Batch_Id
    FROM
        CTEModuleAudiences MA
    JOIN CTESettings S ON S.ConsiderAllSessionAttendance = 1
    WHERE
        ISJSON(MA.Participation_log) > 0
        AND JSON_QUERY(MA.Participation_log, '$.sessionParticipationLog') IS NOT NULL
        AND JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog') <> '[]'
        AND NOT ( 
				0
				=
				ALL
				(
					SELECT attendance
					FROM OPENJSON(JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog'))
					WITH (
						attendance INT '$.attendance'
					)
				)
			)
),

CTEAllAbsentModuleAudiences AS (
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEAbsentInBatch
    UNION
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEAbsentInAnySessions
	UNION
	SELECT
		User_Id,
        Module_ID,
        Batch_Id
	FROM
		CTEAbsentInAllSession
)

Update MA
SET MA.Is_Complete = 0 , MA.Completed_On = null, MA.Completion_Percentage = 0, MA.Updated_On = GETUTCDATE()
FROM  Module_Audiences MA
JOIN CTEAllAbsentModuleAudiences AAM ON AAM.Module_Id = MA.Module_ID and MA.User_Id = AAM.User_Id
GO
---- End of Script 7
