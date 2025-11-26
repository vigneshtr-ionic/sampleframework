/****** Object:  StoredProcedure [dbo].[GetBuzzPostsForCorp]    Script Date: 06-11-2019 14:51:15 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO





ALTER   PROCEDURE [dbo].[GetBuzzPostsForCorp]
	@userId INT,
	@programId INT,
	@latestBuzzId INT,
	@buzzPostType INT,
	@offset INT,
	@rowCount INT,
	@totalBuzzCount INT = 0 OUTPUT,
	@returnData BIT = 1,
	@contextIds NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1,
	@sortType INT = 0,
	@dateFilterType INT = 0,
	@searchText NVARCHAR(MAX)

AS
BEGIN

--IF((@contextIds IS NOT NULL AND @contextIds != '') AND (ISNULL(@shareType,0) = 0))
 --THROW 50001,'Share type cannot be 0, when context IDs are passed',1

declare @inludeAllShareTypes BIT = 0;
DECLARE @Query AS NVARCHAR(MAX);
DECLARE @OrderByQuery AS NVARCHAR(MAX);
DECLARE @OrdeByType AS NVARCHAR(100);
DECLARE @DateFilterQuery AS NVARCHAR(MAX);
DECLARE @searchQuery AS NVARCHAR(MAX);

IF(@shareType IS NULL)
 SET @inludeAllShareTypes = 1;

DECLARE @tblContextIdsCount INT = 0;
DECLARE @tblContextIds table(Context_Id int);
if (@contextIds IS NOT NULL and LEN(@contextIds) > 0)
BEGIN
	insert into @tblContextIds SELECT Item FROM UTIL_SplitString(@contextIds,',');
	select @tblContextIdsCount = COUNT(*) FROM @tblContextIds;
END

IF OBJECT_ID('tempdb..#tblProgramIds') IS NOT NULL
    DROP TABLE #tblProgramIds

IF OBJECT_ID('tempdb..#tblBuzzPosts') IS NOT NULL
    DROP TABLE #tblBuzzPosts

	
CREATE TABLE #tblProgramIds
(
Program_Id INT
)

CREATE TABLE #tblBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tblProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tblSkillBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
contextName NVARCHAR(300)
)


CREATE TABLE #tblDirectProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
contextName NVARCHAR(300)
)


CREATE TABLE #tblTeamBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
contextName NVARCHAR(300)
)


CREATE TABLE #tblOpenBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDirectBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDraftPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tmpBuzzPostss
(
uniqueId int IDENTITY(1,1) PRIMARY KEY ,
buzzPostId int not null,
buzzPostContent nvarchar(max) not null,
buzzPostContextId int not null,
buzzPostShareType int not null,
buzzPostContextType int not null,
buzzPostType int not null,
buzzPostMetaData nvarchar(max) not null,
createdOn datetime not null,
updatedOn datetime not null,
createdBy int not null,
status int not null,
viewCount int not null,
audioReplyCount int not null,
videoReplyCount int not null,
textReplyCount int not null,
attachmentsJson nvarchar(max),
isUnRead BIT not null,
authorName nvarchar(200),
authorProfileImage nvarchar(500),
commentedText nvarchar(max),
contextName nvarchar(200),
businessRoleName nvarchar(200)	
);




IF @programId IS NOT NULL
	insert into #tblProgramIds
	select @programId as Program_Id;
ELSE
	insert into #tblProgramIds
	select  DISTINCT Program_Id from Skill_Users_Mapping
	inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
	where User_Id = @userId;


--insert into #tblBuzzPosts

/* Program Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 1
BEGIN
Insert into #tblProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
(
	select top 1 Program_Name from Programs where Program_Id = BuzzPosts.Buzz_Context_Id
)  as contextName
from BuzzPosts
where BuzzPost_Share_Type = 1 and 
(
	(@tblContextIdsCount = 0 AND Buzz_Context_Id in (select Program_Id from #tblProgramIds)) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Skill Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 3
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
Skill_Name as contextName
from BuzzPosts
inner join Skill_Users_Mapping on BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID and BuzzPost_Share_Type = 3
inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
where BuzzPost_Share_Type = 3 and Skill_Users_Mapping.User_Id = @userId and  
(
	(@tblContextIdsCount = 0) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Direct Posts to specific Users inside a program */
IF @inludeAllShareTypes = 1 OR @shareType = 2 OR @shareType = 1 /* Checking shareType 1 here inorder to list buzz under the program*/
BEGIN
Insert into #tblDirectProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 2 and (BuzzPost_Audience.User_Id = @userId or
BuzzPosts.Created_By = @userId)
and (BuzzPost_Type != 1 or Buzz_Context_Id in (select Program_Id from #tblProgramIds))
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Team Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 4
BEGIN
Insert into #tblTeamBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
Team_Name as contextName
from BuzzPosts
inner join Team_Members on BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id and BuzzPost_Share_Type = 4
inner join Teams on Team_Members.Team_Id = Teams.Team_Id
where BuzzPost_Share_Type =  4 and 
(
	@tblContextIdsCount = 0
	OR 
	Teams.Team_Id IN (SELECT Context_Id from @tblContextIds)
)
and Member_Id = @userId and Member_Status = 2 
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Open to all system users - Type BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 5
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
null as contextName
from BuzzPosts
where BuzzPost_Share_Type = 5 
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Specific system Users - BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 6
BEGIN
Insert into #tblSkillBuzzPosts 

select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 6 and (BuzzPost_Audience.User_Id = @userId or
(BuzzPosts.Created_By = @userId and BuzzPost_MetaData not like '%journey%'))
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END

/* Draft Buzz created by the current user */
IF @isDraftIncluded = 1
BEGIN
Insert into #tblDraftPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
null as contextName
from BuzzPosts
where (@inludeAllShareTypes = 1 OR BuzzPosts.BuzzPost_Share_Type = @shareType)  AND
(
	@tblContextIdsCount = 0 
	OR 
	(BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds))
)
AND BuzzPosts.Created_By = @userId and Status = 1 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Results Table */
BEGIN
INSERT INTO #tblBuzzPosts
  Select * from #tblProgramBuzzPosts
union
  Select * from #tblSkillBuzzPosts
union
  Select * from #tblDirectBuzzPosts
union 
  Select * from #tblDirectProgramBuzzPosts
union
  Select * from #tblTeamBuzzPosts
union 
  Select * from #tblOpenBuzzPosts
union
  Select * from #tblDraftPosts
END


SET @totalBuzzCount = (select COUNT(1) from #tblBuzzPosts)
SET @OrdeByType = case when @sortType%2 = 0 then 'asc' else 'desc' end;

SET @OrderByQuery = 
					(Case 
						when @sortType < 2 then 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc'
						when @sortType < 4 then 'order by BuzzPosts.Updated_On '+@OrdeByType
						when @sortType < 6 then 'order by BuzzPosts.Created_On '+@OrdeByType
						when @sortType < 8 then 'order by BuzzPosts.View_Count '+@OrdeByType
						when @sortType < 10 then 'order by BuzzPosts.Text_Reply_Count '+@OrdeByType
					else '' end);
SET @DateFilterQuery = 
						(case 
						when @dateFilterType = 2 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0'  -- Today
						when @dateFilterType = 1 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' -- Yesterday
						when @dateFilterType = 4 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' -- Last 7 days
						when @dateFilterType = 5 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' -- Last 30 days
						when @dateFilterType = 6 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' -- Last 90 days
						when @dateFilterType = 7 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' -- Last 180 days
						when @dateFilterType = 8 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' -- Last 365 days
						when @dateFilterType = 9 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' -- Before 365 days
						else '' end);
IF((@searchText IS NULL OR @searchText = ''))
SET @searchQuery = '';
ELSE IF((@DateFilterQuery IS NOT NULL AND @DateFilterQuery != ''))
SET @searchQuery = ' and BuzzPosts.BuzzPost_Content LIKE ''%'+@searchText+'%'' '
ELSE 
SET @searchQuery = ' where BuzzPosts.BuzzPost_Content LIKE ''%'+@searchText+'%'' '


SET @Query = 
'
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
Created_By as createdBy,
Status as status,
View_Count as viewCount,
Audio_Reply_Count as audioReplyCount,
Video_Reply_Count as videoReplyCount,
Text_Reply_Count as textReplyCount,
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

	 case when BuzzPosts.Created_By = '+cast(@userId as varchar(20))+' 
	 AND 
	(
		(
			not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = '+cast(@userId as varchar(20))+' 
			) 
			and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
		) 
		OR 
		(
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = '+cast(@userId as varchar(20))+'  order by Viewed_On desc)
			<
			-- Latest comment posted by other users
			(select top 1 buzzcomment.Commented_On from BuzzPost_Comments buzzcomment JOIN BuzzPost_Views buzzView on 
			buzzcomment.View_Id = buzzView.View_Id  where buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id AND
			buzzView.User_Id != '+cast(@userId as varchar(20))+'  order by buzzcomment.Commented_On desc)
		)
	)
	then 1
	
	
	when Buzzposts.Created_By != '+cast(@userId as varchar(20))+' 
	AND 

	not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = '+cast(@userId as varchar(20))+' 
	)	
	then 1

	else 0

	end
) as bit) as isUnRead,
(First_Name + '+' '+' + Last_Name) as authorName,
Profile_Pic as authorProfileImage,
null as commentedText,
contextName,
(
	select Role_Name from Business_Roles
	where Role_Id in
	(
		select Role_Id from User_Business_Role_Mapping where User_Id = Users.User_Id
	)
) as businessRoleName
from #tblBuzzPosts
inner join BuzzPosts  on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id
inner join Users on BuzzPosts.Created_By = Users.User_Id '+@DateFilterQuery+@searchQuery+' '+@OrderByQuery+' OFFSET '+cast(@offset as varchar(20))+' ROWS FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY'

IF ( @returnData = 1)
BEGIN
EXEC (@Query);
END

Select 
buzzPostId,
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
attachmentsJson,
isUnRead,
authorName,
authorProfileImage,
(case when isUnRead = 1
then 
(select top(1)  us.First_Name + ' ' + us.Last_Name as fullName,

			(	
				case when bc.Reply_To_Comment_Id != 0

				then 0 

				else 1 

				end

			) as commentType, --0 For Replied and 1 for Commented

			bc.Commented_On as commentedOn

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  buzzPostId

	order by bc.Commented_On desc
	
	FOR JSON PATH )
else null end ) as commentedText,
contextName,
businessRoleName	
from #tmpBuzzPostss
order by uniqueId


END
 
GO


