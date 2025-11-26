GO
/****** Object:  StoredProcedure [dbo].[GetCompletionRatioByPrograms]    Script Date: 19-06-2019 13:35:47 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   PROCEDURE [dbo].[GetCompletionRatioByPrograms]
	@userId INT
AS
BEGIN
	
	
	--IF OBJECT_ID('tempdb..#cteAllowedUserIds') IS NOT NULL
 --   DROP TABLE #cteAllowedUserIds

	CREATE TABLE #cteAllowedUserIds
	(
		User_Id INT
	)

	DECLARE @allowedUserIdsForAdminAccessCount INT 

	SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@userId));

	IF @allowedUserIdsForAdminAccessCount > 0
	BEGIN

		insert into #cteAllowedUserIds
		SELECT User_Id from GetAllowedUserIdsForAdminAccess(@userId)

	END

	select
	COUNT(Module_Audiences.User_Id) as moduleAudiencesCount,
	SUM(case when Is_Complete = 1 then 1 else 0 end) * AVG(case when Is_Complete = 1 then Completion_Percentage else null end) as completionRatio,
	SUM(case when Is_Complete = 1 then 1 else 0 end) as completedAudiencesCount,
	COUNT(DISTINCT Module_Audiences.User_Id) as learnersCount,
	AVG(Completion_Percentage) as averageCompletionPercentage,
	COUNT(DISTINCT Modules.Module_Id) as modulesCount,
	Skills.Skill_Id as skillId,
	Skill_Name as skillName,
	MAX(Programs.Program_Id) as programId,
	MAX(Program_Name) as programName
	from
	Module_Audiences
	inner join Users on Module_Audiences.User_Id = Users.User_Id
	inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
	inner join Skills on Modules.Skill_Id = Skills.Skill_Id
	inner join Programs on Skills.Program_Id = Programs.Program_Id
	where (Users.User_Status != 2) and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
	and
	(
		@allowedUserIdsForAdminAccessCount = 0
		or
		Module_Audiences.User_Id IN (SELECT User_Id from #cteAllowedUserIds)
	)
	group by Skills.Skill_Id,Skill_Name
	order by Skill_Name

END

