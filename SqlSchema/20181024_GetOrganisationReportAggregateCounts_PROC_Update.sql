ALTER PROCEDURE [dbo].[GetOrganisationReportAggregateCounts]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@skillId INT,
	@moduleId INT
AS
BEGIN

		WITH cteUserManager
		AS 
		(
			select User_Id from User_Managers where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId
			UNION ALL
			select User_Managers.User_Id from user_managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			WHERE user_managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2
		)
		select
		(
			SELECT COUNT(DISTINCT Skill_ID) FROM Skill_Users_Mapping
			WHERE User_ID IN
			(
				SELECT User_Id FROM cteUserManager
			) and Skill_Id = ISNULL(@skillId,Skill_Id)
		) as SkillCount,
		(
			SELECT COUNT(DISTINCT Module_Audiences.Module_ID) FROM Module_Audiences
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_State in (2,4,3) AND User_ID IN
			(
				SELECT User_Id FROM cteUserManager
			) AND Skill_Id = ISNULL(@skillId,Skill_Id) and Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		) as ModuleCount,
		(
			SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
			INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_State in (2,4,3) AND User_Id in
			(
				SELECT User_Id FROM cteUserManager
			) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		) as ModuleUsersCount,
		(
			(
				SELECT COUNT(DISTINCT Module_Audiences.User_Id) FROM Module_Audiences
				INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
				INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
				INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
				WHERE Modules.Module_State in (2,4,3)
				AND Modules.Module_Type = 1 and Module_Audiences.User_Id in
				(
					SELECT User_Id FROM cteUserManager
				) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
			)
			+
			(
				SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
				INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
				WHERE Modules.Module_State in (2,4,3)
				AND Modules.Module_Type IN (2,3,4)
				AND Module_Audiences.Completion_Percentage > 0
				AND User_Id in
				(
					SELECT User_Id FROM cteUserManager
				) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
			)
		) as ModuleParticipationCount,
		(
			SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_State in (2,4,3) AND Is_Complete = 1 AND User_Id in
			(
				SELECT User_Id FROM cteUserManager
			) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)	
		) as ModuleCompletionCount,
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) AND 
			Skill_Id = ISNULL(@skillId,Skill_Id) AND 
			Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID) AND 
			(Activity_Type_Id IN (2,3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) AND
			User_Id IN
			(
				SELECT User_Id FROM cteUserManager
			)
		) as AssesmentCount,
		(
			select SUM(UserCount) from 
			(
				SELECT Activities.Activity_Id,COUNT(DISTINCT Module_Audiences.User_Id) as UserCount FROM Activities 
				INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
				INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
				INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
				where Modules.Module_State in (2,4,3) AND 
				Skill_Id = ISNULL(@skillId,Skill_Id) AND 
				Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID) AND 
				(Activity_Type_Id IN (2,3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) AND
				User_Id IN
				(
					SELECT User_Id FROM cteUserManager
				)
				group by Activities.Activity_Id
			)a
		) as AssesmentUserCount,
		ISNULL((
			select SUM(UserCount) from 
			(
				SELECT Module_Activities_Mapping.Activity_Id,COUNT(DISTINCT Module_Audiences.User_Id) as UserCount FROM Module_Audiences
				INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
				INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
				INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
				WHERE Modules.Module_State in (2,4,3) and ActivityScores_View.Result = 'Pass'
				AND Module_Audiences.User_Id in
				(
					SELECT User_Id FROM cteUserManager
				) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
				group by Module_Activities_Mapping.Activity_Id
			)a
		),0) as AssesmentPassCount,
		ISNULL((
			SELECT AVG(UserScorePercentage) as UserScorePercentage FROM Module_Audiences
			INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3)
			AND Module_Audiences.User_Id in
			(
				SELECT User_Id FROM cteUserManager
			) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		),0) as AssesmentAverageScore

END


GO


