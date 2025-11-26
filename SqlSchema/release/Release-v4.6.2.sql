

CREATE OR ALTER   PROCEDURE [dbo].[FilterModuleIds]
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleType INT,
	@partnerId INT,
	@moduleIds VARCHAR(MAX),
	@journeyId INT,
	@journeyIds VARCHAR(MAX) = null,
	@primaryTags NVARCHAR(MAX) = null,
	@secondaryTags NVARCHAR(MAX) = null,
	@skillIds NVARCHAR(MAX) = null
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredModuleIds

DECLARE @moocAggregatorRange INT = 10000 - 1;

CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

DECLARE @Query AS NVARCHAR(MAX)

SET @Query = N'
insert into #tblFilteredModuleIds
select DISTINCT Modules.Module_Id from 
Modules 
' + IIF(ISNULL(@programId,0) > 0, 'inner join Skills on Modules.Skill_Id = Skills.Skill_Id inner join Programs on Skills.Program_Id = Programs.Program_Id','') + '
' + IIF(ISNULL(@primaryTags,'') <> '', 
		'inner join Module_Tag_Mapping primaryTagMapping ON  primaryTagMapping.Module_Id = Modules.Module_ID INNER JOIN Module_Tags primaryModuleTag ON primaryTagMapping.Tag_Id = primaryModuleTag.Tag_Id 
		AND 
		(
			primaryModuleTag.Tag_Name IN (SELECT TRIM(Value) FROM STRING_SPLIT(''' +  @primaryTags + ''',''|'')) AND primaryModuleTag.Is_Primary = 1
		)'
	,'') + ' 
' + IIF(ISNULL(@secondaryTags,'') <> '', 
		'inner join Module_Tag_Mapping secondaryTagMapping ON  secondaryTagMapping.Module_Id = Modules.Module_ID INNER JOIN Module_Tags secondaryModuleTag ON secondaryTagMapping.Tag_Id = secondaryModuleTag.Tag_Id 
		AND 
		(
			secondaryModuleTag.Tag_Name IN (SELECT TRIM(Value) FROM STRING_SPLIT(''' +  @secondaryTags + ''',''|'')) AND secondaryModuleTag.Is_Primary = 0
		)'
	,'') + ' 
' + IIF(@skillIds IS NOT NULL AND @skillIds <> '', 
	'inner join (SELECT value FROM STRING_SPLIT('''+@skillIds+''', '','')) s on s.value = Modules.Skill_Id'
	, '') + '
'+ IIF(NULLIF(@partnerId, 0) IS NOT NULL, 
	'LEFT JOIN MOOC_Partners_View MPV 
        ON IIF(Module_Metadata = '''',0,CAST(JSON_VALUE(Module_Metadata,''$.moduleCourseType'') as int)) BETWEEN MPV.id AND (MPV.id + '+CAST(@moocAggregatorRange AS VARCHAR)+') AND MPV.id >= 20000 AND MPV.id = ' + cast(@partnerId as varchar(10)) + ''
	, '')+
'
where 
(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))'
+ IIF(@moduleId is not null, ' and Modules.Module_Id = ' + cast(@moduleId as varchar(10)) ,'') 
+ IIF(@skillId is not null, ' and Modules.Skill_Id = ' + cast(@skillId as varchar(10)) ,'') 
+ IIF(@programId is not null, ' and Programs.Program_Id = ' + cast(@programId as varchar(10)) ,'') 
+ IIF(@moduleType is not null, ' and Module_Type = ' + cast(@moduleType as varchar(10)) ,'') 
+ IIF(@moduleIds is not null, ' and Modules.Module_Id in (SELECT value FROM STRING_SPLIT(''' +  @moduleIds + ''','',''))' ,'')
+ case when NULLIF(@partnerId, 0) is not null
then
'
and
(
	(
		Module_Type = 1
		and 
		(
            IIF(Module_Metadata = '''',0,cast(JSON_VALUE(Module_Metadata,''$.moduleCourseType'') as int)) = ' + cast(@partnerId as varchar(10)) + '
            OR 
		    MPV.id IS NOT NULL
        )
	)
	or
	(
		Module_Type = 3
		and
		exists
		(
			select MOOC_Course_Catalog.Partner_Id from MOOC_Course_Catalog 
			inner join MOOC_PARTNERS on MOOC_Course_Catalog.Partner_Id = MOOC_PARTNERS.Partner_Id
			where Module_LessonId = MOOC_Course_ID and MOOC_Course_Catalog.Partner_Id = ' + cast(@partnerId as varchar(10)) + '
		)
	)
)
'
else
''
end

EXEC(@Query)

IF @journeyId IS NOT NULL
BEGIN
	DELETE #tblFilteredModuleIds FROM #tblFilteredModuleIds 
	left join Journey_Mandatory_Learning on #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id and journey_id = @journeyId and Order_No IS NOT NULL
	WHERE  Journey_Mandatory_Learning.Learning_Item_Id is null OR Journey_Mandatory_Learning.Learning_Item_Type != 1
END

IF @journeyIds IS NOT NULL
BEGIN
	DELETE #tblFilteredModuleIds FROM #tblFilteredModuleIds 
	left join Journey_Mandatory_Learning on #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id and journey_id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Order_No IS NOT NULL
	WHERE  Journey_Mandatory_Learning.Learning_Item_Id is null OR Journey_Mandatory_Learning.Learning_Item_Type != 1 
END

select * from #tblFilteredModuleIds

END

GO
---- End of Script 1


CREATE OR ALTER PROCEDURE [dbo].[GetCompletionRatioByModuleTypes]
@adminUserId INT,
@udfFilterJson NVARCHAR(MAX) = null,
@managerId INT = null,
@managerTypeId INT = null,
@fetchNestedReportees BIT = null,
@userId INT = null, 
@programId INT = null,
@skillId INT = null,
@moduleId INT = null,
@moduleIds VARCHAR(MAX) = null,
@moduleType INT = null,
@partnerId INT = null,
@firstName NVARCHAR(100) = null, 
@lastName NVARCHAR(100) = null,
@userName NVARCHAR(150) = null,
@email NVARCHAR(150) = null,
@userContexts NVARCHAR(50) = null,
@userStatus INT = null,
@isComplete INT = null,
@inProgress INT = null,
@notStarted INT = null,
@moduleFromDate DATETIME = null,
@moduleToDate DATETIME = null,
@fromTimePeriod DATETIME = null,
@toTimePeriod DATETIME = null,
@journeyId INT = null,
@includeInActiveUsers BIT,
@searchText NVARCHAR(150) = null,
@journeyIds VARCHAR(MAX) = null,
@datePeriodType INT = null,
@teamFilterIds nvarchar(MAX)= null,
@showMoocAggregators BIT = 0,
@moocAggregatorId INT = NULL

AS

BEGIN

--DROP TABLE IF EXISTS #tblModuleTypes
--DROP TABLE IF EXISTS #tblModuleCounts
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds


DECLARE @moocAggregatorRange INT = 10000 - 1;

DECLARE @Query NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) 
SET @applyDateFilterOn  = ''

CREATE TABLE #tblModuleTypes
(
Module_Id INT,
Module_Type_Name NVARCHAR(300),
Module_Type INT,
Partner_Id INT,
Aggregator_Id INT,
Aggregator_Name NVARCHAR(300)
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

CREATE TABLE #tblModuleCounts
(
Module_Id INT,
NotStartedCount INT,
InProgressCount INT,
CompletedCount INT,
InProgressWeightedAverage DECIMAL(38,17),
CompletedWeightedAverage DECIMAL(38,17)
)

DECLARE @isUserFilterRequired BIT
SET @isUserFilterRequired = 0;

IF
(
	@udfFilterJson IS NOT NULL 
	OR @managerId IS NOT NULL 
	OR @managerTypeId IS NOT NULL 
	OR @fetchNestedReportees IS NOT NULL 
	OR @userId IS NOT NULL 
	OR @firstName IS NOT NULL 
	OR @lastName IS NOT NULL 
	OR @userName IS NOT NULL 
	OR @email IS NOT NULL 
	OR @userContexts IS NOT NULL 
	OR @userStatus IS NOT NULL 
	OR @journeyId IS NOT NULL 
	OR @includeInActiveUsers IS NOT NULL 
	OR @searchText IS NOT NULL 
	OR @journeyIds IS NOT NULL
	OR @teamFilterIds IS NOT NULL OR @teamFilterIds <>''
	OR EXISTS
	(
		SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)
	)
)
BEGIN
	SET @isUserFilterRequired = 1;
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,null,null,null,null,@teamFilterIds
END

insert into #tblModuleTypes
select 
Module_Id,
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
as Module_Type_Name,
Module_Type,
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
MPV.id,
MPV.name
from Modules
inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
LEFT JOIN MOOC_Partners_View MPV 
    ON MOOC_PARTNERS.Partner_Id > 20000 and MOOC_PARTNERS.Partner_Id BETWEEN MPV.id AND MPV.id + @moocAggregatorRange AND Modules.Module_Type = 1
where
(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))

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

SET @Query = N'
insert into #tblModuleCounts
select
Module_Audiences_Copy.Module_Id,
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage <= 0) then 1 else 0 end
) as NotStarted,
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then 1 else 0 end
) as InProgress,
SUM
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then 1 else 0 end
) as Completed,
AVG
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then Completion_Percentage else null end
) 
*
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then 1 else 0 end
)
as InProgressWeightedAverage,
AVG
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then Completion_Percentage else null end
) 
*
SUM
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then 1 else 0 end
)
as CompletedWeightedAverage
from
Module_Audiences_Copy 
'
+
 case when @isUserFilterRequired = 1 then
 '
 inner join #tblFilteredUserIds on Module_Audiences_Copy.User_Id = #tblFilteredUserIds.User_Id
 '
 Else
 '' END
+
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'
left join Module_AccessDetails_View on Module_Audiences_Copy.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences_Copy.User_Id = Module_AccessDetails_View.User_Id
'
else
''
end
+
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
			(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		) 
		and ','')
		+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
		(
			Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			or 
			Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
			or 
			Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		) 
		and ','')
		+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
		(
			Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			or 
			Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			or 
			Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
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
+

'
group by Module_Audiences_Copy.Module_Id
'

EXEC(@Query)

DECLARE @finalQuery NVARCHAR(MAX) = N'
	SELECT 
		* 
	FROM (
		SELECT 
			Module_Type as ModuleType,
			Partner_Id as MoocPartnerId,
			case when Partner_Id is not null then Module_Type_Name else null end as MoocCourseProviderName,
			COUNT(DISTINCT #tblModuleTypes.Module_Id) as ModuleCount,
			COUNT(DISTINCT #tblModuleCounts.Module_Id) as EnrolledModuleCount,
			SUM(NotStartedCount) as NotStartedUserCount,
			SUM(InProgressCount) as InProgressUserCount,
			SUM(CompletedCount) as CompletedUserCount,
			0 as NotStartedWeightedAverage,
			SUM(InProgressWeightedAverage)/ISNULL(NULLIF(SUM(InProgressCount),0),1) as InProgressWeightedAverage,
			SUM(CompletedWeightedAverage)/ISNULL(NULLIF(SUM(CompletedCount),0),1) as CompletedWeightedAverage,
			Aggregator_Id as AggregatorId
		FROM #tblModuleTypes
		LEFT JOIN #tblModuleCounts 
			ON #tblModuleTypes.Module_Id = #tblModuleCounts.Module_Id
		WHERE Aggregator_Id IS NULL AND (@moocAggregatorId IS NULL OR @moocAggregatorId = Aggregator_Id)
		GROUP BY 
			Module_Type,
			Module_Type_Name,
			Partner_Id,
			Aggregator_Id,
			Aggregator_Name

		UNION ALL

		SELECT 
			Module_Type as ModuleType,
			'+IIF(@showMoocAggregators = 0, '
				Partner_Id as MoocPartnerId,
				case when Partner_Id is not null then Module_Type_Name else null end as MoocCourseProviderName,
			', 
			'
				Aggregator_Id as MoocPartnerId,
				Aggregator_Name as MoocCourseProviderName,
			')+'
			COUNT(DISTINCT #tblModuleTypes.Module_Id) as ModuleCount,
			COUNT(DISTINCT #tblModuleCounts.Module_Id) as EnrolledModuleCount,
			SUM(NotStartedCount) as NotStartedUserCount,
			SUM(InProgressCount) as InProgressUserCount,
			SUM(CompletedCount) as CompletedUserCount,
			0 as NotStartedWeightedAverage,
			SUM(InProgressWeightedAverage)/ISNULL(NULLIF(SUM(InProgressCount),0),1) as InProgressWeightedAverage,
			SUM(CompletedWeightedAverage)/ISNULL(NULLIF(SUM(CompletedCount),0),1) as CompletedWeightedAverage,
			Aggregator_Id as AggregatorId
		FROM #tblModuleTypes
		LEFT JOIN #tblModuleCounts 
			ON #tblModuleTypes.Module_Id = #tblModuleCounts.Module_Id
		WHERE Aggregator_Id IS NOT NULL AND (@moocAggregatorId IS NULL OR @moocAggregatorId = Aggregator_Id)
		GROUP BY 
			Module_Type,
			Aggregator_Id,
			Aggregator_Name'
			+ IIF(@showMoocAggregators = 0,',Module_Type_Name,Partner_Id', '') +

	') as res 
	ORDER BY 
		ModuleType,
		MoocPartnerId
';

EXEC sp_executesql @finalQuery, N'@moocAggregatorId INT', @moocAggregatorId;

END

GO
---- End of Script 2


CREATE OR ALTER PROCEDURE [dbo].[GetBuzzPostsForCorp]
	@userId INT,
	@programId INT,
	@latestBuzzId INT,
	@buzzPostType INT,
	@offset INT,
	@rowCount INT,
	@totalBuzzCount INT = 0,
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
order by uniqueId;
SELECT @totalBuzzCount AS totalBuzzCount;
END
GO
---- End of Script 3


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetContentProvidersForUser]
	@userId INT
AS
BEGIN
	
	DECLARE @UDF_ENTITY_TYPE__CONTENT_PROVIDERS_PERMISSIONS INT = 6;
	DECLARE @APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS INT = 33;

	DECLARE @isContentPermissionsEnabled BIT = 0
	SELECT @isContentPermissionsEnabled = 
		CAST(ISNULL(JSON_VALUE(Setting_Value, '$.webEntitlements.isContentPermissionsEnabled'), 0) AS BIT) 
	FROM Application_Settings 
	WHERE Setting_Id = @APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS

	SELECT @isContentPermissionsEnabled

	IF @isContentPermissionsEnabled = 1
	BEGIN
		DECLARE @query VARCHAR(MAX)
		SELECT 
			@query = '  SELECT JSON_QUERY(cpp.Mooc_Access, ''$.providerIds'') as moocPartnerIds, JSON_QUERY(cpp.Artifact_Access, ''$.types'') as artifactTypes 
						FROM 
						('+
							STRING_AGG
								(
								CAST('
								SELECT DISTINCT
									CASE  WHEN '+contentPermissionSettings.whereCondition+' THEN '+CAST(ruleId AS VARCHAR(15))+' END AS ruleId     
								FROM 
									UDF_Summary 
								WHERE User_Id = '+ CAST(@userId AS VARCHAR(15)) +'' AS VARCHAR(MAX)), 
								' UNION '
								)
						+') p
						JOIN Content_Provider_Permissions cpp ON p.ruleId = cpp.Rule_Id
					'
		FROM
			(
				SELECT
					rules.ruleId,
					STRING_AGG(udfName+' IN '+ udfValue, ' AND ') AS whereCondition
				FROM	
				(
					SELECT 
						cpp.Rule_Id as ruleId, 
						'Field_Value_'+CAST(eudfa.Field_Id AS VARCHAR(15)) AS udfName, 
						'('+STRING_AGG(''''+CAST(eudfa.List_Item_Id AS VARCHAR(15))+'''', ',')+')'  AS udfValue
					FROM 
						Content_Provider_Permissions cpp
					JOIN Entity_User_Defined_Field_Associations eudfa ON eudfa.Context_Id = cpp.Rule_Id
					WHERE 
						eudfa.Context_Type = @UDF_ENTITY_TYPE__CONTENT_PROVIDERS_PERMISSIONS
					GROUP BY cpp.Rule_Id, 'Field_Value_'+CAST(eudfa.Field_Id AS VARCHAR(15))
				) rules
				GROUP BY rules.ruleId
			) contentPermissionSettings
		
		SET @query = ISNULL(@query, ' SELECT JSON_QUERY(''["0"]'') as moocPartnerIds, JSON_QUERY(''[]'') as artifactTypes ')
		
		EXEC(@query)
	END
	ELSE
		BEGIN
			SELECT JSON_QUERY('[]') as moocPartnerIds, JSON_QUERY('[]') as artifactTypes
		END
END
GO
---- End of Script 4


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]
 @ModuleId INT,
 @UserId INT = NULL
AS  
BEGIN

	/**
	this procedure recomputes:
	- Learner_Module_Summary table - Completed_Activities count
	- Module_Audiences table - Percentage_Completion column using activity counts - completed / total
	- Module_Audiences table - Is_Complete column using mandatory activity counts - mandatory-completed / mandatory-total
	- Module_Audiences table - Cumulative_Time_Spent column using individual activity-level times spent
	- Module_Audiences table - Completed_on column using the info on recent activity completion date
	For all users in a module
	*/
	
  DECLARE @Module_Type INT;
  SELECT  @Module_Type = Module_Type FROM Modules WHERE Module_ID = @ModuleId;

  IF(@Module_Type = 4)
  BEGIN
		UPDATE Module_Audiences SET Last_Accessed_On = GETUTCDATE() 
		WHERE Module_ID = @ModuleId AND User_Id = @UserId;
		RETURN;
  END

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT 
  SET @TotalActivitiesCount = 0;
  SELECT @TotalActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds

  DECLARE @MandatoryActivitiesCount INT;
  SELECT  @MandatoryActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds WHERE Is_Mandatory = 1 


  IF(@TotalActivitiesCount > 0)
  BEGIN
	  
	-- Prepare this data set for user completion on activities in the module 
	-- for updating analytics tables
	DECLARE @UserActivitiesCompletionMetrics TABLE (
		User_ID INT,
		Accessed_Activities_Count INT,
		Accessed_Mandatory_Activities_Count INT,
		Activities_Total_Time_Spent_Mins INT,
		Recent_Activity_Completed_On DATETIME NULL,
		Completed_Activities_Count INT,
		Completed_Mandatory_Activities_Count INT,
		Started_On DATETIME,
		Last_Accessed_On DATETIME
	)
	INSERT INTO @UserActivitiesCompletionMetrics
	SELECT DISTINCT MA.User_ID,
		   ISNULL(ACT_ACCESS_DATA.Accessed_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_MANDANT_DATA.Accessed_Mandatory_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_DATA.Activities_Total_Time_Spent_Mins, 0),
		   ACT_COMP_MANDANT_DATA.Recent_Activity_Completed_On,
		   ISNULL(ACT_COMP_DATA.Completed_Activities_Count, 0),
		   ISNULL(ACT_COMP_MANDANT_DATA.Completed_Mandatory_Activities_Count, 0),
		   ACT_ACCESS_DATA.Started_On,
		   ACT_ACCESS_DATA.Last_Accessed_On
	FROM   Module_Audiences MA
	LEFT OUTER JOIN (
		  SELECT COMP.User_Id, 
					COUNT(DISTINCT IDS.groupId) AS Completed_Activities_Count
	 	  FROM Learner_Activity_Completion COMP
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	 	  WHERE COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	 	  GROUP BY COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	 	  SELECT COMP.User_Id, 
		  		 MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				 COUNT(Distinct IDS.groupId) AS Completed_Mandatory_Activities_Count				 	  
	 	  FROM Learner_Activity_Completion COMP
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	 	  WHERE COMP.Is_Complete = 1 AND IDS.Is_Mandatory = 1
		  AND (@UserId IS NULL OR COMP.User_Id = @UserId)
	 	  GROUP BY COMP.User_Id
	) ACT_COMP_MANDANT_DATA ON MA.User_Id = ACT_COMP_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
	 	  SELECT ANALS.User_Id, 
				 COUNT(Distinct IDS.groupId) AS Accessed_Mandatory_Activities_Count				 	  
	 	  FROM Learner_Activity_Analytics ANALS
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = ANALS.Activity_Id
	 	  WHERE IDS.Is_Mandatory = 1
		  AND (@UserId IS NULL OR ANALS.User_Id = @UserId)
	 	  GROUP BY ANALS.User_Id
	) ACT_ACCESS_MANDANT_DATA ON MA.User_Id = ACT_ACCESS_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
			SELECT 
				ANALS.User_Id,
				COUNT(DISTINCT IDS.groupId) AS Accessed_Activities_Count,
				CASE
					WHEN SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60 = 0 THEN 1
					ELSE SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60
				END AS Activities_Total_Time_Spent_Mins,
				MIN(ANALS.Started_On) AS Started_On,
				MAX(ANALS.Last_Accessed_On) AS Last_Accessed_On
			FROM @tblModuleActivityIds IDS  
			JOIN (
				SELECT 
					ANALS.User_Id,
					ANALS.Activity_Id,
					SUM(DATEDIFF(SECOND, Start_Time, End_Time)) AS timeDiff,
					MIN(Start_Time) as Started_On,
					MAX(Start_Time) as Last_Accessed_On
				FROM Learner_Activity_Analytics ANALS			
			WHERE (@UserId IS NULL OR ANALS.User_Id = @UserId)
				GROUP BY ANALS.User_Id, ANALS.Activity_Id
			) ANALS ON IDS.Activity_Id = ANALS.Activity_Id
			LEFT JOIN Quiz_Participants QP ON QP.Quiz_ID = ANALS.Activity_Id AND QP.Participant_User_Id = ANALS.User_Id
			GROUP BY ANALS.User_Id
	) ACT_ACCESS_DATA ON MA.User_Id = ACT_ACCESS_DATA.User_Id 
	WHERE  MA.Module_ID = @ModuleId
	AND    (@UserId IS NULL OR MA.User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary
	SET    Learner_Module_Summary.Completed_Activities = ACT.Completed_Activities_Count,
           Updated_On = GETUTCDATE()
	FROM   Learner_Module_Summary
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Learner_Module_Summary.User_Id
	WHERE Learner_Module_Summary.Module_Id = @ModuleId
	AND   (@UserId IS NULL OR Learner_Module_Summary.User_Id = @UserId);

	-- Update all MOdule_Audience Records
	-- Use @UserActivitiesCompletionMetrics to update Module_Audiences records
	UPDATE Module_Audiences
	SET Module_Audiences.Completion_Percentage = (
				CASE WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count
						THEN 100
					WHEN ACT.Completed_Mandatory_Activities_Count > 0 
						THEN 100 * (CAST (ACT.Completed_Mandatory_Activities_Count AS decimal(18,2)) / @MandatoryActivitiesCount)
					WHEN ACT.Accessed_Mandatory_Activities_Count > 0 
						THEN -- Each accessed activity gets 50% completion
							50 * (CAST (ACT.Accessed_Mandatory_Activities_Count AS decimal(18,2)) / @MandatoryActivitiesCount)
					ELSE 0
				END
	  	   ),
       	   Module_Audiences.Is_Complete = (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN 1 ELSE 0
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN 1 ELSE 0
						END
				END
	  	   ),
		   Module_Audiences.Cumulative_Time_Spent = ACT.Activities_Total_Time_Spent_Mins,
		   Module_Audiences.Started_On = ACT.Started_On,
		   Module_Audiences.Last_Accessed_On =  ACT.Last_Accessed_On,
		   Module_Audiences.Completed_On = 
		   (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
				END
	  	   ),
		  Module_Audiences.Audience_Metadata = (  
		  		CASE 
					WHEN (@MandatoryActivitiesCount > 0 AND @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count) 
							OR @TotalActivitiesCount <= ACT.Completed_Activities_Count
					THEN 
						CASE 
							WHEN Audience_Metadata IS NOT NULL AND CAST(JSON_VALUE(Audience_metadata, '$.isTrainerCompletion') AS BIT) = 1
								THEN Audience_Metadata
							ELSE 
								JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
						END
					ELSE 
						CASE 
							WHEN (@MandatoryActivitiesCount > ACT.Completed_Mandatory_Activities_Count 
									OR @TotalActivitiesCount > ACT.Completed_Activities_Count) 
								THEN 
									JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
							ELSE
								Audience_Metadata
						END
				END
		  ),
		  Module_Audiences.Average_Score = tbl.Score,
		  Module_Audiences.Pass_Percentage = tbl.PassPercentage,
	  	  Updated_On = GETUTCDATE()
	FROM   Module_Audiences
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Module_Audiences.User_Id
	LEFT JOIN 
	        (
		        SELECT
		        @ModuleId as moduleId,
		        lac.User_Id as userId,
		        AVG(Activity_Score) as Score,
		        CASE WHEN COUNT(Activity_Result) > 0 
			        THEN CAST(COUNT(case when Activity_Result = 'Pass' then 1 else null end) / CAST(COUNT(Activity_Result) as decimal(18,2)) * 100 as INT)
			        ELSE NULL
		        END as PassPercentage 
		        FROM Learner_Activity_Completion lac
		        JOIN Module_Activities_Mapping mam on lac.Activity_Id = mam.Activity_ID
		        WHERE mam.Module_ID = @ModuleId
		        GROUP BY lac.User_Id,mam.Module_ID
	        ) as tbl on tbl.moduleId = Module_Audiences.Module_ID AND Module_Audiences.User_Id = tbl.userId
	WHERE  Module_Audiences.Module_Id = @ModuleId
	AND    (@UserId IS NULL OR Module_Audiences.User_Id = @UserId);

  END

  ELSE
  BEGIN

	-- Update all MOdule_Audience Records
	UPDATE Module_Audiences
	SET    Completion_Percentage = 0,
		   Is_Complete = 0,
		   Started_On = null,
		   Last_Accessed_On = null,
		   Completed_On = NULL,
		   Cumulative_Time_Spent = 0,
		   Updated_On = GETUTCDATE(),
		   Audience_Metadata = JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)),
		   Average_Score = NULL,
		   Pass_Percentage = NULL
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary 
	SET    Completed_Activities = 0
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

  END  

END  

GO
---- End of Script 5


/****** Object:  UserDefinedFunction [dbo].[SkillScoring_Get360AssessmentsScoreForUserSkill]    Script Date: 23/10/20 5:49:03 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER   FUNCTION [dbo].[SkillScoring_Get360AssessmentsScoreForUserSkill]    
	( @UserId INT, @SkillId INT, @EvaluationId INT = 0, @EvaluationRunId INT = 0)   
RETURNS DECIMAL(18,2)    
AS    
BEGIN    
    DECLARE @json NVARCHAR(4000) =         
		(SELECT TOP 1 Setting_Value FROM Application_Settings WHERE Setting_Id = 47);      
      
	-- Gets the appraisal weightages based of Leadership Role
	DECLARE @leadershipRoleUDFId INT= CAST (JSON_VALUE(@json, '$.leadershipRoleUDFId') AS INT)      
	DECLARE @leadershipRoleListItemId INT = 
		(SELECT CAST (Field_Value AS INT) FROM User_Meta_Data WHERE Field_Id = @leadershipRoleUDFId AND User_Id = @userId);    
	DECLARE @selfAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @peerAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @reporteeAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @managerAppraisalWeight DECIMAL(18,2) =0            
	SELECT @selfAppraisalWeight=Feedback_Self_weightage, 
	       @peerAppraisalWeight=Feedback_Peer_weightage, 
		   @managerAppraisalWeight=Feedback_Manager_weightage,      
	       @reporteeAppraisalWeight=Feedback_Reportee_weightage 
    FROM   Leadership_Role_Weightages WHERE List_Item_Id = @leadershipRoleListItemId;      
    
	--self    
	DECLARE @selfAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,1, @EvaluationId, @EvaluationRunId);
	--peer    
	DECLARE @peerAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,2, @EvaluationId, @EvaluationRunId);
	--reportee, Using 4 as we need this data from Evaluatee perspective
	DECLARE @reporteeAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,4, @EvaluationId, @EvaluationRunId);
	--manager, Using 3 as we need this data from Evaluatee perspective
	DECLARE @managerAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,3, @EvaluationId, @EvaluationRunId);    
    
	DECLARE @Nr DECIMAL(18,2) = 0;
	DECLARE @Dr DECIMAL(18,2) = 0;
    DECLARE @CumulativeWeightage DECIMAL(18,2) = 0;
	DECLARE @MAX_360FEEDBACK_SCORE DECIMAL(18,2) = 125;

    SET @CumulativeWeightage =  (CASE WHEN @selfAppraisalScore IS NOT NULL THEN @selfAppraisalWeight ELSE 0 END) +  
		                        (CASE WHEN @peerAppraisalScore IS NOT NULL THEN @peerAppraisalWeight ELSE 0 END) +
								(CASE WHEN @reporteeAppraisalScore IS NOT NULL THEN @reporteeAppraisalWeight ELSE 0 END) +
								(CASE WHEN @managerAppraisalScore IS NOT NULL THEN @managerAppraisalWeight ELSE 0 END);

	--PRINT (@CumulativeWeightage);

	IF @selfAppraisalScore IS NOT NULL    
	BEGIN    
        SET @Nr = (@selfAppraisalScore / @MAX_360FEEDBACK_SCORE) * (@selfAppraisalWeight / @CumulativeWeightage);
  		SET @Dr = @Dr + @Nr; 
		--PRINT CONCAT('@selfAppraisalWeight * @selfAppraisalScore = ', @selfAppraisalWeight, ' * ', @selfAppraisalScore);
	END    
	IF @peerAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = (@peerAppraisalScore / @MAX_360FEEDBACK_SCORE) * (@peerAppraisalWeight / @CumulativeWeightage);   
  		SET @Dr = @Dr + @Nr;    
		--PRINT CONCAT('@peerAppraisalWeight * @peerAppraisalScore = ', @peerAppraisalWeight, ' * ', @peerAppraisalScore);
	END    
	IF @reporteeAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = (@reporteeAppraisalScore / @MAX_360FEEDBACK_SCORE) * (@reporteeAppraisalWeight / @CumulativeWeightage);      
  		SET @Dr = @Dr + @Nr;     
		--PRINT CONCAT('@reporteeAppraisalWeight * @reporteeAppraisalScore = ', @reporteeAppraisalWeight, ' * ', @reporteeAppraisalScore);
	END    
	IF @managerAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = (@managerAppraisalScore / @MAX_360FEEDBACK_SCORE) * (@managerAppraisalWeight / @CumulativeWeightage);   
  		SET @Dr = @Dr + @Nr;     
		--PRINT CONCAT('@managerAppraisalWeight * @managerAppraisalScore = ', @managerAppraisalWeight, ' * ', @managerAppraisalScore);
	END     

	RETURN CAST(@Dr*100 AS DECIMAL(5, 2));   
    
END;
GO
---- End of Script 6



DECLARE @settingId INT = 42;

IF EXISTS (
    SELECT 1
    FROM Application_settings
    CROSS APPLY OPENJSON(Setting_Value, '$.universalFeedbackConfiguration')
    WHERE Setting_Id = @settingId
)
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration.applicableContext',
        JSON_QUERY('{"1":true,"2":false,"3":true}')
    )
    WHERE Setting_Id = @settingId;
END
ELSE
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.universalFeedbackConfiguration',
        JSON_QUERY('{"enabled": false, "applicableContext":{"1":true,"2":false,"3":true}}')
    )
    WHERE Setting_Id = @settingId;
END

GO
---- End of Script 7


WITH FilteredModules AS (
    SELECT 
        m.module_id, 
        m.module_name, 
        m.Module_Type
    FROM 
        modules m
    JOIN 
        Module_Activities_Mapping mam 
        ON m.module_id = mam.module_id
    JOIN 
        Activities a 
        ON mam.activity_id = a.activity_id
    WHERE 
        m.Module_State > 1 
    GROUP BY 
        m.module_id, m.module_name, m.Module_Type
    HAVING 
        COUNT(CASE WHEN a.Activity_Type_ID IN (2, 3, 13) THEN 1 END) = 0
)

UPDATE 
    ma
SET 
    Pass_Percentage = NULL
FROM 
    Module_Audiences ma
JOIN 
    FilteredModules fm
    ON fm.module_id = ma.module_id
WHERE 
    ma.Pass_Percentage = 0;

GO
---- End of Script 8


DECLARE @Evaluation_Type__FEEDBACK INT = 2;

UPDATE EA
SET EA.Feedback_Skills_Score = S.feedbackSkillsScore
FROM Evaluation_Audiences EA
JOIN Evaluations E ON E.Evaluation_Id = EA.Evaluation_Id AND E.Evaluation_Type = @Evaluation_Type__FEEDBACK
OUTER APPLY 
	(
	SELECT 
		(SELECT 
			EQ.Evaluation_Skill_Id AS skillId, 
            dbo.SkillScoring_Get360AssessmentsScoreForUserSkill(EA.Evaluatee_User_Id, EQ.Evaluation_Skill_Id, ISNULL(EA.Evaluation_Id, 0), ISNULL(EA.Evaluation_Run_Id, 0)) AS score
		FROM Evaluation_Questions EQ 
		JOIN Evaluations E ON E.Evaluation_Id = EQ.Evaluation_Id AND E.Evaluation_Type = @Evaluation_Type__FEEDBACK
		WHERE 
			EQ.Evaluation_Id = EA.Evaluation_Id 
		GROUP BY EQ.Evaluation_Skill_Id
		FOR JSON PATH) AS feedbackSkillsScore
	) S
WHERE 
     EA.Feedback_Skills_Score is not null

GO
---- End of Script 9


DECLARE @settingId INT = 42;

IF EXISTS (
    SELECT 1
    FROM Application_settings
    CROSS APPLY OPENJSON(Setting_Value, '$.chatSupportProviderConfiguration')
    WHERE Setting_Id = @settingId
)
BEGIN
    -- Update the existing chatSupportProviderConfiguration to include exclusive contexts
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.chatSupportProviderConfiguration.exclusiveContexts',
        JSON_QUERY('{"2":"71f72a9d-7235-41b9-8081-a127eea215af"}')
    )
    WHERE Setting_Id = @settingId;
END

GO
---- End of Script 10


IF EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 47 AND JSON_VALUE(Setting_Value, '$.personalisedJourneyMinimumLearningHours') IS NULL)
BEGIN 
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.personalisedJourneyMinimumLearningHours', 0.00)
    WHERE Setting_Id = 47
END
GO
---- End of Script 11
