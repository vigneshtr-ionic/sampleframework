/****** Object:  StoredProcedure [dbo].[GetApplicableFiltersForBuzz]    Script Date: 06-11-2019 14:33:49 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




ALTER   PROCEDURE [dbo].[GetApplicableFiltersForBuzz]
	@userId INT,
	@programId INT,
	@buzzPostType INT,
	@contextIds NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1


AS
BEGIN


declare @inludeAllShareTypes BIT = 0;

IF(@shareType IS NULL)
 SET @inludeAllShareTypes = 1;

DECLARE @tblContextIdsCount INT = 0;
DECLARE @tblContextIds table(Context_Id int);
if (@contextIds IS NOT NULL and LEN(@contextIds) > 0)
BEGIN
	insert into @tblContextIds SELECT Item FROM UTIL_SplitString(@contextIds,',');
	select @tblContextIdsCount = COUNT(*) FROM @tblContextIds;
END

	
CREATE TABLE #tblProgramIds
(
Program_Id INT
)


CREATE TABLE #tblBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tblProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tblSkillBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
contextName NVARCHAR(300)
)


CREATE TABLE #tblDirectProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
contextName NVARCHAR(300)
)


CREATE TABLE #tblTeamBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
contextName NVARCHAR(300)
)


CREATE TABLE #tblOpenBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDirectBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDraftPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
contextName NVARCHAR(300)
)

CREATE TABLE #tblFilterSkills
(
skillId int,
skillName NVARCHAR(500),
buzzCount int
)

CREATE TABLE #tblFilterTeams
(
teamId int,
teamName NVARCHAR(500),
buzzCount int
)

CREATE TABLE #tbldateFilters
(
	FilterSection int,
	FilterValueId  int,
	FilterCount int
)


IF @programId IS NOT NULL
	insert into #tblProgramIds
	select @programId as Program_Id;
ELSE
	insert into #tblProgramIds
	select  DISTINCT Program_Id from Skill_Users_Mapping
	inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
	where User_Id = @userId;


IF @inludeAllShareTypes = 1 OR @shareType = 1
BEGIN
Insert into #tblProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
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
and Status = 2 and BuzzPost_Type = @buzzPostType
END

/* Skill Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 3
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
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
and Status = 2 and BuzzPost_Type = @buzzPostType
END

/* Direct Posts to specific Users inside a program */
IF @inludeAllShareTypes = 1 OR @shareType = 2 OR @shareType = 1 /* Checking shareType 1 here inorder to list buzz under the program*/
BEGIN
Insert into #tblDirectProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 2 and (BuzzPost_Audience.User_Id = @userId or
BuzzPosts.Created_By = @userId)
and (BuzzPost_Type != 1 or Buzz_Context_Id in (select Program_Id from #tblProgramIds))
and Status = 2 and BuzzPost_Type = @buzzPostType
END


/* Team Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 4
BEGIN
Insert into #tblTeamBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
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
and Status = 2 and BuzzPost_Type = @buzzPostType
END
/* Open to all system users - Type BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 5
BEGIN
Insert into #tblOpenBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
null as contextName
from BuzzPosts
where BuzzPost_Share_Type = 5 
and Status = 2 and BuzzPost_Type = @buzzPostType
END
/* Specific system Users - BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 6
BEGIN
Insert into #tblOpenBuzzPosts 

select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 6 and (BuzzPost_Audience.User_Id = @userId or
(BuzzPosts.Created_By = @userId and BuzzPost_MetaData not like '%journey%'))
and Status = 2 and BuzzPost_Type = @buzzPostType
END

/* Draft Buzz created by the current user */
IF @isDraftIncluded = 1
BEGIN
Insert into #tblDraftPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
null as contextName
from BuzzPosts
where (@inludeAllShareTypes = 1 OR BuzzPosts.BuzzPost_Share_Type = @shareType)  AND
(
	@tblContextIdsCount = 0 
	OR 
	(BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds))
)
AND BuzzPosts.Created_By = @userId and Status = 1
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


INSERT INTO #tblFilterSkills
SELECT DISTINCT skillId,skillName, count(1) as buzzCount from
(
SELECT
contextId as skillId,contextName as skillName  from #tblSkillBuzzPosts 
)as tfs where tfs.skillId ! = 0 GROUP BY tfs.skillId,tfs.skillName;

INSERT INTO #tblFilterTeams
SELECT DISTINCT teamId,teamName, count(1) as buzzCount from
(
SELECT
contextId as teamId,contextName as teamName  from #tblTeamBuzzPosts 
)as tfs where tfs.teamId ! = 0 GROUP BY tfs.teamId,tfs.teamName;

INSERT INTO #tbldateFilters
SELECT DISTINCT FilterSection,FilterValueId,COUNT(buzzId) as FilterCount FROM 
	(
	SELECT 
	100 as FilterSection,
	(
		CASE
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)= 0	 THEN 2		 -- Today
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)=1	 THEN 1		-- Yesterday
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=7	 THEN 4		-- Last 7 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=30  THEN 5		-- Last 30 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=90  THEN 6		-- Last 90 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=180 THEN 7		-- Last 180 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=365 THEN 8 	-- Last 365 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)>365	 THEN 9 ELSE 0 -- Before 365 days
		END
		
	) AS FilterValueId,
	BuzzPost_Id as buzzId
	FROM #tblBuzzPosts)AS A WHERE FilterValueId!=0  GROUP BY A.FilterSection,A.FilterValueId;


select(
	select 
	*
	from #tblFilterSkills
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as SkillsJson,
(
	select
	*
	from #tblFilterTeams 
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as TeamsJson,
(
	select *
	from #tbldateFilters
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as DateFiltersJson

END 
GO


