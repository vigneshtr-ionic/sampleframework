/****** Object:  StoredProcedure [dbo].[GetJourneyReportByUser]    Script Date: 03-10-2019 11:46:32 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


ALTER     PROCEDURE [dbo].[GetJourneyReportByUser]
	@journeyId INT,
	@takeCount INT = 0,
	@skipCount INT = 0,
	@totalUserCount INT OUTPUT  
AS
BEGIN

--set statistics time on
--set statistics io on

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL DROP TABLE #tblUserIds
--IF OBJECT_ID('tempdb..#tblJourneyModuleIds') IS NOT NULL DROP TABLE #tblJourneyModuleIds
--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL DROP TABLE #tblActivityScoresView
--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL DROP TABLE #tblUdfDetails
--DECLARE @journeyId INT = 21

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
--    DROP TABLE #tblUdfDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

CREATE TABLE #tblUserDetail
(
User_Id INT,
User_Name NVARCHAR(MAX),
User_FullName NVARCHAR(MAX)
)

CREATE TABLE #tblJourneyModuleIds
(
 module_id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL,
Result NVARCHAR(10)
)

CREATE TABLE #tblTempResults
(
UserId INT,
userName NVARCHAR(MAX),
userFullName NVARCHAR(MAX),
journeyModuleCount INT,
SkillCount INT,
ModuleCount INT,
ParticipationCount INT,
CompletionCount INT,
AssesmentCount INT,
AssesmentUserCount INT,
PassCount INT,
AverageScore INT
)

IF @takeCount > 0
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id,Users.User_Name,Users.First_Name + " " + Users.Last_Name as User_FullName from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by User_FullName
OFFSET @skipCount ROWS FETCH NEXT @takeCount ROWS ONLY
END
ELSE
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id,Users.User_Name,Users.First_Name + " " + Users.Last_Name as User_FullName from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by User_FullName
END


INSERT INTO #tblJourneyModuleIds
   Select distinct Module_Id from Journey_Modules jm
   JOIN Journey_User_Module_Sequencing jums on jm.Journey_Module_Key = jums.Journey_Module_Key
   where jm.Journey_Id = @journeyId

SET @totalUserCount = (Select count(User_id) from Journey_Users 
						where EXISTS(Select ma.User_id from Module_Audiences ma
						where ma.User_id = User_id AND
						Module_Id IN (Select * from #tblJourneyModuleIds)) AND Journey_Id = @journeyId);

insert into #tblActivityScoresView
select * from ActivityScores_View
where UserId in
(
	select User_Id from #tblUserDetail
)

INSERT INTO #tblTempResults
select #tblUserDetail.User_Id as UserId,
User_Name as userName,
User_FullName as userFullName,
 (select count(*) from #tblJourneyModuleIds) as journeyModuleCount,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where 
	User_Id = User_Id AND 
	EXISTS
	(
		SELECT M.Module_ID from Modules M 
		WHERE M.Module_ID IN (select * from #tblJourneyModuleIds) AND
		M.Skill_Id = Skill_Users_Mapping.Skill_Id and 
		(M.Module_State in (2,4)  or (M.Module_Type = 4 and M.Module_State in (2,3)) 
		or (M.Module_Type =  2 and M.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds)
	AND User_Id = #tblUserDetail.User_Id AND (Modules.Module_State in (2,4)  
	or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or
	(Modules.Module_Type =  2 and Modules.Module_State = 1)) 
) as ModuleCount,
(
	select COUNT(Module_ID) from
	(
		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id =  #tblUserDetail.User_Id 
			
		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Module_Audiences.Completion_Percentage > 0
		AND User_Id =  #tblUserDetail.User_Id 

		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Module_Audiences.Is_Complete = 1
		AND User_Id =  #tblUserDetail.User_Id 
	)a
) as ParticipationCount,
(
	SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id =  #tblUserDetail.User_Id 
) as CompletionCount,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
	where User_Id =  #tblUserDetail.User_Id 
	and Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	(Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Result = 'Pass'
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(UserScorePercentage) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as AverageScore
from #tblUserDetail
order by User_FullName



Select UserId,
userName,
userFullName,
journeyModuleCount,
SkillCount,
ModuleCount,
CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2)) as ParticipationCount,
CAST(((CAST(CompletionCount AS FLOAT) / CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2)) as CompletionCount,
AssesmentCount,
AssesmentUserCount  ,
case WHEN
AssesmentCount > 0 THEN CAST((CAST(PassCount AS FLOAT) / CAST(AssesmentCount AS FLOAT)) * 100 AS DECIMAL(18,2))
ELSE 0 END as PassCount,
AverageScore   from #tblTempResults
END