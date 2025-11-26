SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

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
	@searchText NVARCHAR(MAX),
    @fromTimePeriod DATETIME = NULL,
    @toTimePeriod DATETIME = NULL
AS
BEGIN

    -- DROP TABLE IF EXISTS #tblRelevancePosts
    SET @searchText =  REPLACE(@searchText,'''','''''')
    DECLARE @isTimePeriodFilterApplied bit = CASE WHEN @fromTimePeriod IS NOT NULL AND @toTimePeriod IS NOT NULL THEN 1 ELSE 0 END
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
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );

    CREATE TABLE #tblRelevancePosts (
        BuzzPost_Id INT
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
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status, contextName)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Program_Name AS contextName
            FROM   BuzzPosts
            INNER JOIN Programs ON Programs.Program_Id = BuzzPosts.Buzz_Context_Id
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
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status,contextName)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Skill_Name AS contextName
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
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status, contextName, contextImage)
            SELECT BuzzPosts.BuzzPost_Id,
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
                   
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status, contextName, contextImage)
            SELECT BuzzPosts.BuzzPost_Id,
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
            LEFT JOIN #tblBuzzPosts AS TBP 
                ON TBP.BuzzPost_Id = BuzzPosts.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 7
                   AND SU.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND BuzzPosts.Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND TBP.BuzzPost_Id IS NULL
                   AND BuzzPosts.BuzzPost_Id > ISNULL(0, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 2
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status)
            SELECT DISTINCT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status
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
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status, contextName)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Team_Name AS contextName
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
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 5
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 6
        BEGIN
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status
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
            INSERT INTO #tblBuzzPosts(BuzzPost_Id, Created_By, Status)
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status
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
    SET @totalBuzzCount = (SELECT COUNT(1)
                           FROM   #tblBuzzPosts);
    SET @OrdeByType = CASE WHEN @sortType % 2 = 0 THEN 'asc' ELSE 'desc' END;
    SET @OrderByQuery = (CASE WHEN @sortType < 2 THEN 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc' WHEN @sortType < 4 THEN 'order by BuzzPosts.Updated_On ' + @OrdeByType WHEN @sortType < 6 THEN 'order by BuzzPosts.Created_On ' + @OrdeByType WHEN @sortType < 8 THEN 'order by BuzzPosts.View_Count ' + @OrdeByType WHEN @sortType < 10 THEN 'order by BuzzPosts.Text_Reply_Count ' + @OrdeByType ELSE '' END);
    SET @DateFilterQuery = (
    CASE
     WHEN @isTimePeriodFilterApplied = 1 THEN 'where BuzzPosts.Created_On > ''' + CAST(@fromTimePeriod AS VARCHAR(50)) + ''' AND BuzzPosts.Created_On < ''' + CAST(@toTimePeriod AS VARCHAR(50)) + ''''
     WHEN @dateFilterType = 2 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0' 
     WHEN @dateFilterType = 1 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' 
     WHEN @dateFilterType = 4 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' 
     WHEN @dateFilterType = 5 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' 
     WHEN @dateFilterType = 6 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' 
     WHEN @dateFilterType = 7 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' 
     WHEN @dateFilterType = 8 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' 
     WHEN @dateFilterType = 9 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' 
     ELSE '' 
    END);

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
            SELECT #tblBuzzPosts.BuzzPost_Id
            FROM   #tblBuzzPosts
            LEFT JOIN #tblRelevancePosts AS TRP 
                ON TRP.BuzzPost_Id = #tblBuzzPosts.BuzzPost_Id
            WHERE  Created_By = @userId
                   AND Status = 2 AND TRP.BuzzPost_Id IS NULL;
        END
    IF (@canIncludeOtherPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT #tblBuzzPosts.BuzzPost_Id
            FROM   #tblBuzzPosts
            LEFT JOIN #tblRelevancePosts AS TRP 
                ON TRP.BuzzPost_Id = #tblBuzzPosts.BuzzPost_Id
            WHERE  Created_By != @userId AND TRP.BuzzPost_Id IS NULL;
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
SET @Query = N'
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
attachmentsJson.value as attachmentsJson,
isUnRead.value AS isUnRead,
Display_Name As authorName,
Profile_Pic as authorProfileImage,
(case when isUnRead.value = 1 then  BuzzPostComment.fullName end) as commentedName,
(case when isUnRead.value = 1 then  BuzzPostComment.commentedType end) as commentedType,
(case when isUnRead.value = 1 then  BuzzPostComment.commentedOn end) as commentedOn,
contextName,
contextImage
from BuzzPosts
inner join #tblBuzzPosts  on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
inner join Users on BuzzPosts.Created_By = Users.User_Id
OUTER APPLY (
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
) as attachmentsJson(value)
OUTER APPLY (
    SELECT TOP 1 View_Id, Viewed_On AS LastViewedOn
    FROM BuzzPost_Views
    WHERE BuzzPost_Id = BuzzPosts.BuzzPost_Id AND User_Id = @userId
    ORDER BY Viewed_On DESC
) as bv
OUTER APPLY (
    SELECT TOP 1 Comment_Id, Commented_On AS LastCommentedOn
    FROM BuzzPost_Comments buzzcomment
    JOIN BuzzPost_Views buzzView ON buzzcomment.View_Id = buzzView.View_Id
    WHERE buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
    AND buzzView.User_Id != @userId
    ORDER BY buzzcomment.Commented_On DESC
) as bc
OUTER APPLY (
    SELECT 
    cast((
        case when BuzzPosts.Created_By = @userId 
        AND 
        (
            (bv.View_Id IS NULL AND bc.Comment_Id IS NOT NULL)
            OR 
            (bv.LastViewedOn < bc.LastCommentedOn)
        ) 
        then 1
        when Buzzposts.Created_By != @userId AND bv.View_Id IS NULL
        then 1
        else 0
        end
    ) as bit) as value
) AS isUnRead
OUTER APPLY (
    select top(1)  
        us.Display_Name as fullName,
		bc.Commented_On as commentedOn,
        (	
            case when bc.Reply_To_Comment_Id != 0

            then 0 

            else 1 

            end

        ) as commentedType

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tblBuzzPosts.BuzzPost_Id

	order by bc.Commented_On desc
) AS BuzzPostComment
' + @CommentedQuery + ' ' + @DateFilterQuery + @searchQuery + ' ' + @OrderByQuery + ' OFFSET ' + CAST (@offset AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY';
IF (@returnData = 1)
BEGIN
    EXECUTE sp_executesql
        @Query,
        N'@userId INT',
        @userId = @userId;
END
ELSE 
BEGIN
    SELECT * FROM #tblBuzzPosts WHERE 1 = 0
END

SELECT @totalBuzzCount AS totalBuzzCount;

END
GO