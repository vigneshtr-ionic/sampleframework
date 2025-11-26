CREATE OR ALTER FUNCTION [dbo].[HasAssesmentsForManager](
    @managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@skillId INT,
	@moduleId INT
)

RETURNS BIT

AS
BEGIN
		DECLARE @tblUser TABLE(User_Id INT);

		WITH cteUserManager
		AS 
		(
			select User_Id from User_Managers where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId
			UNION ALL
			select user_managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2
		)

		INSERT INTO @tblUser select User_Id from cteUserManager

		IF EXISTS 
		(
			SELECT Activities.Activity_ID FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Modules on Module_Activities_Mapping.Module_ID = Modules.Module_ID
			INNER JOIN Module_Audiences on Modules.Module_ID = Module_Audiences.Module_ID
			where Modules.Module_State in (2,4,3)  AND
			(Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) AND
			Module_Audiences.User_Id IN
			(
				SELECT User_Id FROM @tblUser
			) AND 
			Skill_Id = ISNULL(@skillId,Skill_Id) AND 
			Modules.Module_Id = ISNULL(@moduleId, Modules.Module_Id)

		)
		BEGIN
			RETURN 1
		END

	RETURN 0

END

GO

ALTER PROCEDURE [dbo].[GetOrganisationReportAggregateCounts]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT
AS
BEGIN

		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
		),
		cteModuleEngagementDetails
		AS
		(
			select 
			Module_Id,
			(
				SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
				INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
				WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
				(
					SELECT User_Id FROM cteUserManager
				)
			) as UserCount,
			(
				case when outerModules.Module_Type = 1 then 
					cast(
							(
								SELECT COUNT(DISTINCT Module_Audiences.User_Id) 
								FROM Module_Audiences
								INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
								INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
								INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3)
								AND Modules.Module_Type = 1 and Module_Audiences.User_Id in
								(
									SELECT User_Id FROM cteUserManager
								) 
							)
					as decimal(5,2))
					/
					ISNULL
					(
						(
							NULLIF
							(
								(
									SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
									INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
									WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
									(
										SELECT User_Id FROM cteUserManager
									)
								)
							,0)
						)
					,1) * 100
				when outerModules.Module_Type = 2 or outerModules.Module_Type = 3 then 
					cast(
							(
									SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
									INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
									WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3)
									AND Modules.Module_Type IN (2,3)
									AND Module_Audiences.Completion_Percentage > 0
									AND User_Id in
									(
										SELECT User_Id FROM cteUserManager
									) 
							)
					as decimal(5,2))
					/
					ISNULL
					(
						(
							NULLIF
							(
								(
									SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
									INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
									WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
									(
										SELECT User_Id FROM cteUserManager
									)
								)
							,0)
						)
					,1) * 100
				when outerModules.Module_Type = 4 then 
					cast(
							(
								SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
								INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3)
								AND Modules.Module_Type= 4
								AND Module_Audiences.Is_Complete = 1
								AND User_Id in
								(
									SELECT User_Id FROM cteUserManager
								) 
							)
					as decimal(5,2))
					/
					ISNULL
					(
						(
							NULLIF
							(
								(
									SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
									INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
									WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
									(
										SELECT User_Id FROM cteUserManager
									)
								)
							,0)
						)
					,1) * 100
				end
			) as ParticipationPercentage,
			(
				cast
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and  Modules.Module_State in (2,4,3) AND Is_Complete = 1 AND User_Id in
						(
							SELECT User_Id FROM cteUserManager
						) 
					)
				as decimal(5,2))
				/
				ISNULL
				(
					(
						NULLIF
						(
							(
								SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
								INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
								(
									SELECT User_Id FROM cteUserManager
								)
							)
						,0)
					)
				,1)  * 100
			) as CompletionPercentage
			from Modules outerModules where Module_Id in
			(
				SELECT Module_Id FROM Module_Audiences where User_Id in
				(
					SELECT User_Id FROM cteUserManager
				)
			) and Module_State in (2,4,3)
		),
		cteAssesmentEngagementDetails
		AS
		(
			select
			Activity_ID,
			(
				SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
				Learner_Activity_Analytics
				where Activity_Id = outerActivities.Activity_Id and
				User_Id IN
				(
					SELECT User_Id FROM cteUserManager
				)
			) as UserCount,
			(
				cast
				(
					(
						select COUNT(UserId)
						from ActivityScores_View
						where activityId = outerActivities.Activity_Id and Result = 'Pass' and
						UserId IN
						(
							SELECT User_Id FROM cteUserManager
						)
					)
				as decimal(5,2))
				/
				ISNULL
				(
					(
						NULLIF
						(
							(
								SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
								Learner_Activity_Analytics
								where Activity_Id = outerActivities.Activity_Id and
								User_Id IN
								(
									SELECT User_Id FROM cteUserManager
								)
							)
						,0)
					)
				,1) * 100
			) as PassPercentage,
			(
				select AVG(UserScorePercentage)
				from ActivityScores_View
				where activityId = outerActivities.Activity_Id and
				UserId IN
				(
					SELECT User_Id FROM cteUserManager
				)
			) as AverageScore
			from Activities outerActivities
			where Activity_ID in
			(
				select
				Activity_ID
				FROM Module_Audiences
				INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
				INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
				WHERE Modules.Module_State in (2,4,3) AND Module_Audiences.User_Id in
				(
					SELECT User_Id FROM cteUserManager
				)
			)
			AND (Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) 
		)


		select
		(
			SELECT COUNT(DISTINCT Skill_ID) FROM Skill_Users_Mapping
			WHERE User_ID IN
			(
				SELECT User_Id FROM cteUserManager
			) AND EXISTS
			(
				SELECT Module_Id FROM Modules
				WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Modules.Module_State in (2,4,3) 
			)
		) as SkillCount,
		(
			SELECT COUNT(DISTINCT Module_Audiences.Module_ID) FROM Module_Audiences
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_State in (2,4,3) AND User_ID IN
			(
				SELECT User_Id FROM cteUserManager
			)
		) as ModuleCount,
		(
			SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
			INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_State in (2,4,3) AND User_Id in
			(
				SELECT User_Id FROM cteUserManager
			)
		) as ModuleUsersCount,
		ISNULL
		(
			(
				select cast(SUM(UserCount * ParticipationPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from cteModuleEngagementDetails
			) 
		,0) as ModuleParticipationPercentage,
		ISNULL
		(
			(
				select cast(SUM(UserCount * CompletionPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from cteModuleEngagementDetails
			) 
		,0) as ModuleCompletionPercentage,
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) AND 
			(Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) AND
			User_Id IN
			(
				SELECT User_Id FROM cteUserManager
			)
		) as AssesmentCount,
		ISNULL((
			select COUNT(User_Id) from 
			(
				SELECT DISTINCT Module_Audiences.User_Id FROM Activities 
				INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
				INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
				INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
				where Modules.Module_State in (2,4,3) AND 
				Activity_Type_Id IN (3) AND
				Module_Audiences.User_Id IN
				(
					SELECT User_Id FROM cteUserManager
				)

				UNION

				SELECT DISTINCT Module_Audiences.User_Id FROM Activities 
				INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
				INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
				INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
				where Modules.Module_State in (2,4,3) AND 
				(Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%') AND
				Module_Audiences.User_Id IN
				(
					SELECT User_Id FROM cteUserManager
				)
			)a
		),0) as AssesmentUserCount,
		ISNULL
		(
			(
				select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from cteAssesmentEngagementDetails
			)
		,0) as AssesmentPassPercentage,
		ISNULL
		(
			(
				select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from cteAssesmentEngagementDetails
			)
		,0) as AssesmentAverageScore

END

GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByActivitiesForModule]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@moduleId INT
AS
BEGIN

		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
		),
		cteModuleAudiences
		AS
		(
			select 
			Module_Id,
			User_Id,
			Completion_Percentage,
			Is_Complete
			from Module_Audiences where User_Id in
			(
				select User_Id from cteUserManager
			) and Module_Id = @moduleId
		),
		cteLearnerActivityCompletion
		AS
		(
			select 
			Activity_Id,
			User_Id
			from Learner_Activity_Completion where User_Id in
			(
				select User_Id from cteUserManager
			) and User_Id in
			(
				select User_Id from cteModuleAudiences
			)
			and Is_Complete = 1
		),
		cteLearnerActivityAnalytics
		AS
		(
			select 
			Activity_Id,
			User_Id
			from Learner_Activity_Analytics where User_Id in
			(
				select User_Id from cteUserManager
			)
			and User_Id in
			(
				select User_Id from cteModuleAudiences
			)
		)

		select 
		Activities.Activity_Id as ActivityId,
		Activity_Name as ActivityName,
		Activity_Type_Id as ActivityTypeId,
		(
			select COUNT(DISTINCT User_Id) from cteModuleAudiences
		) as UserCount,
		(
			select COUNT(DISTINCT User_Id) from cteLearnerActivityCompletion
			where Activity_Id = Activities.Activity_Id
		) as CompletionCount,
		(
			select COUNT(DISTINCT User_Id) from cteLearnerActivityAnalytics
			where Activity_Id = Activities.Activity_Id and User_Id not in
			(
				select User_Id from cteLearnerActivityCompletion
				where Activity_Id = Activities.Activity_Id
			)
		) as InProgressCount,
		(
			select COUNT(DISTINCT User_Id) from cteModuleAudiences 
			where User_Id not in
			(
				select User_Id from cteLearnerActivityAnalytics 
				where Activity_Id = Activities.Activity_Id
			)
		) as NotStartedCount
		from Activities
		inner join Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
		where Module_Id = @moduleId
END

GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByAssesments]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@result NVARCHAR(10) = null
	
AS
BEGIN

		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
		),
		cteModuleAudiences
		AS
		(
			select 
			Module_Id,
			User_Id,
			Completion_Percentage,
			Is_Complete
			from Module_Audiences where User_Id in
			(
				select User_Id from cteUserManager
			)
		)
		SELECT Activities.Activity_ID as ActivityId,
		Activity_Name as ActivityName,
		Module_Name as ModuleName,
		Skill_Name as SkillName,
		(
			select count(distinct User_Id) from cteModuleAudiences
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			where Modules.Module_State in (2,4,3) AND cteModuleAudiences.Module_Id =  M.Module_Id
			AND Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
		) as UserCount,
		(
			SELECT count(distinct Learner_Activity_Analytics.User_Id) from Learner_Activity_Analytics
			INNER JOIN cteModuleAudiences on Learner_Activity_Analytics.User_Id = cteModuleAudiences.User_Id
			where Activity_Id = Activities.Activity_Id 
		) as AttemptCount,
		(
			SELECT COUNT(distinct cteModuleAudiences.User_Id) FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id 
			AND ActivityScores_View.Result = 'Pass'
			AND Module_Activities_Mapping.Activity_Id = Activities.Activity_Id 
		) as PassCount,
		ISNULL(
		(
			SELECT AVG(UserScorePercentage) as UserScorePercentage FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id 
			and Module_Activities_Mapping.Activity_ID = Activities.Activity_Id
			AND Module_Activities_Mapping.Activity_Id = Activities.Activity_Id 
		),0) as Averagescore
		FROM Activities 
		inner join Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
		inner join Modules M on Module_Activities_Mapping.Module_Id = M.Module_Id
		inner join Skills on M.Skill_Id = Skills.Skill_Id
		where Activities.Activity_Id in
		(
			select
			Activity_ID
			FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			WHERE Modules.Module_State in (2,4,3) AND cteModuleAudiences.User_Id in
			(
				SELECT User_Id FROM cteUserManager
			)
			AND (Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) 
		)
		and
		(
			(@result is null)
			or
			(
				@result = 'Pass'
				and
				exists
				(
					select ActivityId from ActivityScores_View where ActivityId = Activities.Activity_Id and Result = 'Pass'
					and UserId in
					(
						SELECT User_Id FROM cteUserManager
					)
				)
			)
		)
		order by Activity_Name
END

GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByBatchesForModule]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@moduleId INT
AS
BEGIN

		WITH cteUserManager
		AS 
		(
			select User_Id from User_Managers where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId
			UNION ALL
			select user_managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2
		),
		cteModuleAudiences
		AS
		(
			select 
			Module_Id,
			User_Id,
			Completion_Percentage,
			Is_Complete,
			JSON_VALUE(Audience_Metadata,'$.batchId') as Batch_Id
			from Module_Audiences where User_Id in
			(
				select User_Id from cteUserManager
			) and Module_Id = @moduleId
		)

		select 
		Batch_Id as BatchId,
		Batch_Name as BatchName,
		Batch_Start_Date as BatchStartDate,
		Batch_End_Date as BatchEndDate,
		(
			select COUNT(DISTINCT User_Id) from cteModuleAudiences
			where Batch_Id = Module_Batches.Batch_Id
		) as UserCount,
		(
			select COUNT(DISTINCT User_Id) from cteModuleAudiences
			where Batch_Id = Module_Batches.Batch_Id and Is_Complete = 1
		) as AttendedCount

		from Module_Batches
		where Module_Id = @moduleId
END

GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByModules]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@skillId INT,
	@isComplete INT = null,
	@isParticipation INT = null
AS
BEGIN

		
	WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
		),
		cteModuleAudiences
		AS
		(
			select 
			Module_Id,
			User_Id,
			Completion_Percentage,
			Is_Complete
			from Module_Audiences where User_Id in
			(
				select User_Id from cteUserManager
			) 
		),
		cteModuleHasAssesmentsForManager
		AS
		(
			select 
			Module_Id,
			case when dbo.HasAssesmentsForManager(@managerId,@managerTypeId,@reporteeType,null,Module_Id) = 1
			then 1 else 0 end
			as HasAssesments
			from
			(
				select distinct Module_Id from cteModuleAudiences
			)a
		),
		cteAssesmentEngagementDetails
		AS
		(
			select
			Activity_ID,
			(
				select top 1 Module_Id from Module_Activities_Mapping where Activity_Id = outerActivities.Activity_Id
			) as Module_Id,
			(
				SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
				Learner_Activity_Analytics
				where Activity_Id = outerActivities.Activity_Id and
				User_Id IN
				(
					SELECT User_Id FROM cteUserManager
				)
			) as UserCount,
			(
				cast
				(
					(
						select COUNT(UserId)
						from ActivityScores_View
						where activityId = outerActivities.Activity_Id and Result = 'Pass' and
						UserId IN
						(
							SELECT User_Id FROM cteUserManager
						)
					)
				as decimal(5,2))
				/
				ISNULL
				(
					(
						NULLIF
						(
							(
								SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
								Learner_Activity_Analytics
								where Activity_Id = outerActivities.Activity_Id and
								User_Id IN
								(
									SELECT User_Id FROM cteUserManager
								)
							)
						,0)
					)
				,1) * 100
			) as PassPercentage,
			(
				select AVG(UserScorePercentage)
				from ActivityScores_View
				where activityId = outerActivities.Activity_Id and
				UserId IN
				(
					SELECT User_Id FROM cteUserManager
				)
			) as AverageScore
			from Activities outerActivities
			where Activity_ID in
			(
				select
				activityId
				FROM cteModuleAudiences
				INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
				INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
				INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
				WHERE Modules.Module_State in (2,4,3) AND cteModuleAudiences.User_Id in
				(
					SELECT User_Id FROM cteUserManager
				)
			)
		)


		select
		M.Module_Id as ModuleId,
		M.Module_Name as ModuleName,
		Module_Type as ModuleType,
		Skills.Skill_Id as SkillId,
		Skill_Name as SkillName,
		(
			select count(distinct User_Id) from cteModuleAudiences
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) AND cteModuleAudiences.Module_Id =  M.Module_Id
		) as UserCount,
		(
			select COUNT(User_Id) from
			(
				SELECT distinct cteModuleAudiences.User_Id FROM cteModuleAudiences
				INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
				INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
				INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND cteModuleAudiences.User_ID = Learner_Activity_Analytics.User_ID
				WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id
				AND Modules.Module_Type = 1 
			
				UNION

				SELECT distinct User_Id FROM cteModuleAudiences
				INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
				WHERE Modules.Module_State in (2,4,3)
				AND Modules.Module_Type IN (2,3)
				AND Modules.Module_Id = M.Module_Id
				AND cteModuleAudiences.Completion_Percentage > 0

				UNION

				SELECT distinct User_Id FROM cteModuleAudiences
				INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
				WHERE Modules.Module_State in (2,4,3)
				AND Modules.Module_Type = 4
				AND Modules.Module_Id = M.Module_Id
				AND cteModuleAudiences.Is_Complete = 1
			) a
		) as ParticipationCount,
		(
			SELECT COUNT(distinct User_Id) FROM cteModuleAudiences
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID and Is_Complete = 1
			WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id 
		) as CompletionCount,
		case when HasAssesments = 1
		then
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN cteModuleAudiences on Module_Activities_Mapping.Module_ID = cteModuleAudiences.Module_ID
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id and 
			(Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
		)
		else 0 end as AssesmentCount,
		case when HasAssesments = 1
		then
		ISNULL
		(
		(
			select COUNT(User_Id) from
			(
				SELECT DISTINCT cteModuleAudiences.User_Id FROM Activities
				INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
				INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				INNER JOIN cteModuleAudiences on Module_Activities_Mapping.Module_ID = cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = cteModuleAudiences.User_Id
				INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
				where Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id and 
				Activity_Type_Id IN (3)

				UNION

				SELECT DISTINCT cteModuleAudiences.User_Id FROM Activities
				INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
				INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				INNER JOIN cteModuleAudiences on Module_Activities_Mapping.Module_ID = cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = cteModuleAudiences.User_Id
				INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
				where Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id and 
				(Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')
			)a
		),0) 
		else 0 end as AssesmentUserCount,
		case when HasAssesments = 1
		then
		ISNULL
		(
			(
				select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
				from cteAssesmentEngagementDetails
				where Module_Id = M.Module_Id
			)
		,0) 
		else 0 end as PassPercentage,
		case when HasAssesments = 1
		then
		ISNULL
		(
			(
				select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
				from cteAssesmentEngagementDetails
				where Module_Id = M.Module_Id
			)
		,0) 
		else 0 end as AverageScore
		from Modules M
		inner join Skills on M.Skill_Id = Skills.Skill_Id
		inner join cteModuleHasAssesmentsForManager on M.Module_Id = cteModuleHasAssesmentsForManager.Module_Id
		where M.Skill_Id = ISNULL(@skillId,M.Skill_Id) and 
		M.Module_State in (2,4,3)
		and
		(
			(@isParticipation is null)
			or
			(
				@isParticipation =  1 
				and 
				Module_Type = 1
				and
				exists
				(
					select Activity_Id from Learner_Activity_Analytics where
					Activity_Id in
					(
					select Activity_Id from Module_Activities_Mapping where Module_Id = M.Module_Id
					)
					and User_Id in
					(
						select User_Id from cteModuleAudiences
					)
				)
			)
			or
			(
				@isParticipation =  1 
				and 
				Module_Type IN (2,3,4)
				and
				exists
				(
					select Module_Id from cteModuleAudiences where Module_Id = M.Module_Id and Completion_Percentage > 0
				)
			)
		)
		and
		(
			(@isComplete is null)
			or
			(
				@isComplete = 1
				and
				exists
				(
					select Module_Id from cteModuleAudiences where Module_Id = M.Module_Id and Is_Complete = 1
				)
			)
		)
		Order By M.Module_Name
END


GO

ALTER PROCEDURE [dbo].[GetOrganisationReportBySkills]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT
AS
BEGIN

		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
		),
		ctemappedSkillIds
		AS
		(
			select Skill_Id,
			case when dbo.HasAssesmentsForManager(@managerId,@managerTypeId,@reporteeType,Skill_Users_Mapping.Skill_Id,null) = 1
			then 1 else 0 end
			as HasAssesments,
			(
				STUFF((SELECT ',' + cast(Module_Id as varchar(50))
				   FROM Modules
				   WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Modules.Module_State in (2,4,3) 
				  FOR XML PATH('')), 1, 1, '')
			) as ModuleIds
			from Skill_Users_Mapping where User_Id in
			(
				select User_Id from cteUserManager
			)
			group by Skill_Id
		),
		cteModuleAudiences
		AS
		(
			select 
			Module_Id,
			User_Id,
			Completion_Percentage,
			Is_Complete
			from Module_Audiences where User_Id in
			(
				select User_Id from cteUserManager
			)
		),
		cteModuleEngagementDetails
		AS
		(
			select 
			Module_Id,
			Skill_Id,
			(
				SELECT COUNT(DISTINCT User_Id) FROM cteModuleAudiences
				INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
				WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
				(
					SELECT User_Id FROM cteUserManager
				)
			) as UserCount,
			(
				case when outerModules.Module_Type = 1 then 
					cast(
							(
								SELECT COUNT(DISTINCT cteModuleAudiences.User_Id) 
								FROM cteModuleAudiences
								INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
								INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
								INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND cteModuleAudiences.User_ID = Learner_Activity_Analytics.User_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3)
								AND Modules.Module_Type = 1 and cteModuleAudiences.User_Id in
								(
									SELECT User_Id FROM cteUserManager
								) 
							)
					as decimal(5,2))
					/
					ISNULL
					(
						(
							NULLIF
							(
								(
									SELECT COUNT(DISTINCT User_Id) FROM cteModuleAudiences
									INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
									WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
									(
										SELECT User_Id FROM cteUserManager
									)
								)
							,0)
						)
					,1) * 100
				when outerModules.Module_Type = 2 or outerModules.Module_Type = 3 then 
					cast(
							(
									SELECT COUNT(DISTINCT User_Id) FROM cteModuleAudiences
									INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
									WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3)
									AND Modules.Module_Type IN (2,3)
									AND cteModuleAudiences.Completion_Percentage > 0
									AND User_Id in
									(
										SELECT User_Id FROM cteUserManager
									) 
							)
					as decimal(5,2))
					/
					ISNULL
					(
						(
							NULLIF
							(
								(
									SELECT COUNT(DISTINCT User_Id) FROM cteModuleAudiences
									INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
									WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
									(
										SELECT User_Id FROM cteUserManager
									)
								)
							,0)
						)
					,1) * 100
				when outerModules.Module_Type = 4 then 
					cast(
							(
								SELECT COUNT(DISTINCT User_Id) FROM cteModuleAudiences
								INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3)
								AND Modules.Module_Type= 4
								AND cteModuleAudiences.Is_Complete = 1
								AND User_Id in
								(
									SELECT User_Id FROM cteUserManager
								) 
							)
					as decimal(5,2))
					/
					ISNULL
					(
						(
							NULLIF
							(
								(
									SELECT COUNT(DISTINCT User_Id) FROM cteModuleAudiences
									INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
									WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
									(
										SELECT User_Id FROM cteUserManager
									)
								)
							,0)
						)
					,1) * 100
				end
			) as ParticipationPercentage,
			(
				cast
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM cteModuleAudiences
						INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and  Modules.Module_State in (2,4,3) AND Is_Complete = 1 AND User_Id in
						(
							SELECT User_Id FROM cteUserManager
						) 
					)
				as decimal(5,2))
				/
				ISNULL
				(
					(
						NULLIF
						(
							(
								SELECT COUNT(DISTINCT User_Id) FROM cteModuleAudiences
								INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
								(
									SELECT User_Id FROM cteUserManager
								)
							)
						,0)
					)
				,1)  * 100
			) as CompletionPercentage
			from Modules outerModules where Module_Id in
			(
				SELECT Module_Id FROM cteModuleAudiences where User_Id in
				(
					SELECT User_Id FROM cteUserManager
				)
			) and Module_State in (2,4,3)
		),
		cteAssesmentEngagementDetails
		AS
		(
			select
			Activity_ID,
			(
				select top 1 Skill_Id from Modules where Module_Id in
				(
					select Module_Id from Module_Activities_Mapping where Activity_Id = outerActivities.Activity_Id
				)
			) as Skill_Id,
			(
				SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
				Learner_Activity_Analytics
				where Activity_Id = outerActivities.Activity_Id and
				User_Id IN
				(
					SELECT User_Id FROM cteUserManager
				)
			) as UserCount,
			(
				cast
				(
					(
						select COUNT(UserId)
						from ActivityScores_View
						where activityId = outerActivities.Activity_Id and Result = 'Pass' and
						UserId IN
						(
							SELECT User_Id FROM cteUserManager
						)
					)
				as decimal(5,2))
				/
				ISNULL
				(
					(
						NULLIF
						(
							(
								SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
								Learner_Activity_Analytics
								where Activity_Id = outerActivities.Activity_Id and
								User_Id IN
								(
									SELECT User_Id FROM cteUserManager
								)
							)
						,0)
					)
				,1) * 100
			) as PassPercentage,
			(
				select AVG(UserScorePercentage)
				from ActivityScores_View
				where activityId = outerActivities.Activity_Id and
				UserId IN
				(
					SELECT User_Id FROM cteUserManager
				)
			) as AverageScore
			from Activities outerActivities
			where Activity_ID in
			(
				select
				activityId
				FROM cteModuleAudiences
				INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
				INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
				INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
				WHERE Modules.Module_State in (2,4,3) AND cteModuleAudiences.User_Id in
				(
					SELECT User_Id FROM cteUserManager
				)
			)
		)

		select 
		Skills.Skill_Id as SkillId,
		Skill_Name as SkillName,
		(
			select count(distinct Modules.Module_Id) from Modules
			inner join cteModuleAudiences on Modules.Module_Id = cteModuleAudiences.Module_Id
			where Skill_Id = Skills.Skill_Id and User_Id in
			(
				select User_Id from cteUserManager
			) and Modules.Module_State in (2,4,3)
		) as ModuleCount,
		(
			select count(distinct User_Id) from Skills SubSkill
			INNER JOIN Modules on Skills.Skill_Id = Modules.Skill_Id
			INNER JOIN cteModuleAudiences on Modules.Module_Id = cteModuleAudiences.Module_Id
			where SubSkill.Skill_Id = Skills.Skill_Id
			and cteModuleAudiences.User_Id in
			(
				select User_Id from cteUserManager
			) and Modules.Module_State in (2,4,3)
		) as UserCount,
		ISNULL
		(
			(
				select cast(SUM(UserCount * ParticipationPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
				from cteModuleEngagementDetails
				where Skill_Id = Skills.Skill_Id
			) 
		,0) as ParticipationPercentage,
		ISNULL
		(
			(
				select cast(SUM(UserCount * CompletionPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
				from cteModuleEngagementDetails
				where Skill_Id = Skills.Skill_Id
			) 
		,0) as CompletionPercentage,
		case when HasAssesments = 1
		then
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Modules on Module_Activities_Mapping.Module_ID = Modules.Module_ID
			INNER JOIN cteModuleAudiences on Modules.Module_ID = cteModuleAudiences.Module_ID
			where Modules.Module_State in (2,4,3) AND Skill_Id = Skills.Skill_Id and 
			(Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) 
		) 
		else 0 end as AssesmentCount,
		case when HasAssesments = 1
		then
		ISNULL
		(
		(
			select COUNT(User_Id) from 
			(
				SELECT DISTINCT cteModuleAudiences.User_Id FROM Activities
				INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
				INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				INNER JOIN cteModuleAudiences on Module_Activities_Mapping.Module_ID = cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = cteModuleAudiences.User_Id
				INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
				where Modules.Module_State in (2,4,3) AND Skill_Id = Skills.Skill_Id and 
				Activity_Type_Id IN (3) 

				UNION

				SELECT DISTINCT cteModuleAudiences.User_Id FROM Activities
				INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
				INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
				INNER JOIN cteModuleAudiences on Module_Activities_Mapping.Module_ID = cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = cteModuleAudiences.User_Id
				INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
				where Modules.Module_State in (2,4,3) AND Skill_Id = Skills.Skill_Id and 
				(Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%') 
			)a
		),0) 
		else 0 end as AssesmentUserCount,
		case when HasAssesments = 1
		then
		ISNULL
		(
			(
				select 
				cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
				from cteAssesmentEngagementDetails
				where Skill_Id = Skills.Skill_Id
			)
		,0) 
		else 0 end as PassPercentage,
		case when HasAssesments = 1
		then
		ISNULL
		(
			(
				select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
				from cteAssesmentEngagementDetails
				where Skill_Id = Skills.Skill_Id
			)
		,0) 
		else 0 end as AverageScore
		from Skills
		inner join ctemappedSkillIds on Skills.Skill_Id = ctemappedSkillIds.Skill_Id
		where ModuleIds is not null 
		order by Skill_Name
END


GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByUDF]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@fieldId INT
AS
BEGIN
	WITH cteUserManager
	AS 
	(
		select User_Managers.User_Id from User_Managers
		INNER JOIN Users on User_Managers.User_Id = Users.User_Id
		where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
		UNION ALL
		select User_Managers.User_Id from User_Managers
		INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
		INNER JOIN Users on User_Managers.User_Id = Users.User_Id
		WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
	),
	cteUserMetaDataUsers
	AS
	(
		select User_Id,Field_Id,Field_Value from User_Meta_Data where user_id in 
		(
			select User_Id from cteUserManager
		)
	),
	cteUserDefinedFields 
	AS
	(
		select distinct cteUserMetaDataUsers.Field_Id as FieldId,
		Organisation_Meta_Data_Definitions.Field_Name as FieldName,
		Organisation_Meta_Data_Definitions.Field_Type as FieldType,
		null as ListId,
		cteUserMetaDataUsers.Field_Value as FieldValue
		from Organisation_Meta_Data_Definitions 
		inner join cteUserMetaDataUsers on Organisation_Meta_Data_Definitions.Field_Id = cteUserMetaDataUsers.Field_Id
		where lower(Field_Type) = 'string'

		Union 

		select distinct Organisation_Meta_Data_Definitions.Field_Id,
		Organisation_Meta_Data_Definitions.Field_Name as FieldName,
		Organisation_Meta_Data_Definitions.Field_Type as FieldType,
		User_Defined_Fields_List_Master.List_Item_Id as ListId,
		List_Item_Value as Field_Value
		from Organisation_Meta_Data_Definitions 
		inner join cteUserMetaDataUsers on Organisation_Meta_Data_Definitions.Field_Id = cteUserMetaDataUsers.Field_Id
		inner join User_Defined_Fields_List_Master on cteUserMetaDataUsers.Field_Id = User_Defined_Fields_List_Master.Field_Id and cteUserMetaDataUsers.Field_Value = cast(List_Item_Id as nvarchar(300))
	),
	cteUserDefinedFieldsWithUserIds
	AS
	(
		select 
		FieldId,
		FieldName,
		FieldType,
		ListId,
		FieldValue,
		(
		STUFF((SELECT distinct ',' + cast(User_Id as varchar(50))
		FROM cteUserMetaDataUsers
		WHERE Field_Id = cteUserDefinedFields.FieldId and
		Field_Value = (case when lower(cteUserDefinedFields.FieldType) = 'string' then cteUserDefinedFields.FieldValue else cast(cteUserDefinedFields.ListId as nvarchar(300)) end)

		FOR XML PATH('')
		), 1, 1, '')
		) as UserIds
		from cteUserDefinedFields
	),
	cteModuleIdsForUserDefinedFields
	AS
	(
		select distinct Modules.Module_Id,Module_Type,FieldId,UserIds,FieldValue 
		from cteUserDefinedFieldsWithUserIds inner join  Modules on 1=1 
		inner join Module_Audiences on Modules.Module_Id = Module_Audiences.Module_Id
		where FieldId = @fieldId and User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		) and Module_State in (2,4,3)
	),
	cteModuleEngagementDetails
	AS
	(
		select 
		Module_Id,
		FieldId,
		FieldValue,
		(
			SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
			INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
			(
				SELECT Item FROM UTIL_SplitString(UserIds,',')
			)
		) as UserCount,
		(
			case when outerModules.Module_Type = 1 then 
				cast(
						(
							SELECT COUNT(DISTINCT Module_Audiences.User_Id) 
							FROM Module_Audiences
							INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
							INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
							INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
							WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3)
							AND Modules.Module_Type = 1 and Module_Audiences.User_Id in
							(
								SELECT Item FROM UTIL_SplitString(UserIds,',')
							)
						)
				as decimal(5,2))
				/
				ISNULL
				(
					(
						NULLIF
						(
							(
								SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
								INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
								(
									SELECT Item FROM UTIL_SplitString(UserIds,',')
								)
							)
						,0)
					)
				,1) * 100
			when outerModules.Module_Type = 2 or outerModules.Module_Type = 3 then 
				cast(
						(
								SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
								INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3)
								AND Modules.Module_Type IN (2,3)
								AND Module_Audiences.Completion_Percentage > 0
								AND User_Id in
								(
									SELECT Item FROM UTIL_SplitString(UserIds,',')
								)
						)
				as decimal(5,2))
				/
				ISNULL
				(
					(
						NULLIF
						(
							(
								SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
								INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
								(
									SELECT Item FROM UTIL_SplitString(UserIds,',')
								)
							)
						,0)
					)
				,1) * 100
			when outerModules.Module_Type = 4 then 
				cast(
						(
							SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
							INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
							WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3)
							AND Modules.Module_Type= 4
							AND Module_Audiences.Is_Complete = 1
							AND User_Id in
							(
								SELECT Item FROM UTIL_SplitString(UserIds,',')
							)
						)
				as decimal(5,2))
				/
				ISNULL
				(
					(
						NULLIF
						(
							(
								SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
								INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
								WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
								(
									SELECT Item FROM UTIL_SplitString(UserIds,',')
								)
							)
						,0)
					)
				,1) * 100
			end
		) as ParticipationPercentage,
		(
			cast
			(
				(
					SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
					INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and  Modules.Module_State in (2,4,3) AND Is_Complete = 1 AND User_Id in
					(
						SELECT Item FROM UTIL_SplitString(UserIds,',')
					)
				)
			as decimal(5,2))
			/
			ISNULL
			(
				(
					NULLIF
					(
						(
							SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
							INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
							WHERE Modules.Module_Id = outerModules.Module_Id and Modules.Module_State in (2,4,3) AND User_Id in
							(
								SELECT Item FROM UTIL_SplitString(UserIds,',')
							)
						)
					,0)
				)
			,1)  * 100
		) as CompletionPercentage
		from cteModuleIdsForUserDefinedFields outerModules 
		
	),
	cteActivityIdsForUserDefinedFields
	AS
	(
		select
		DISTINCT Activities.Activity_ID,FieldId,UserIds,FieldValue  from cteModuleIdsForUserDefinedFields
		INNER JOIN Module_Activities_Mapping ON cteModuleIdsForUserDefinedFields.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
		where (Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) 
	),
	cteAssesmentEngagementDetails
		AS
		(
			select
			Activity_ID,
			FieldId,
			FieldValue,
			(
				SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
				Learner_Activity_Analytics
				where Activity_Id = outerActivities.Activity_Id and
				User_Id IN
				(
					SELECT Item FROM UTIL_SplitString(UserIds,',')
				)
			) as UserCount,
			(
				cast
				(
					(
						select COUNT(UserId)
						from ActivityScores_View
						where activityId = outerActivities.Activity_Id and Result = 'Pass' and
						UserId IN
						(
							SELECT Item FROM UTIL_SplitString(UserIds,',')
						)
					)
				as decimal(5,2))
				/
				ISNULL
				(
					(
						NULLIF
						(
							(
								SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
								Learner_Activity_Analytics
								where Activity_Id = outerActivities.Activity_Id and
								User_Id IN
								(
									SELECT Item FROM UTIL_SplitString(UserIds,',')
								)
							)
						,0)
					)
				,1) * 100
			) as PassPercentage,
			(
				select AVG(UserScorePercentage)
				from ActivityScores_View
				where activityId = outerActivities.Activity_Id and
				UserId IN
				(
					SELECT User_Id FROM cteUserManager
				)
			) as AverageScore
			from cteActivityIdsForUserDefinedFields outerActivities
			 
		)

	select
	FieldName,
	FieldValue,
	ListId,
	(
		SELECT count(distinct Item) FROM UTIL_SplitString(UserIds,',')
	) as UserCount,
	(
		select count(distinct Skill_Id) from Skill_Users_Mapping 
		where User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		) 
		AND EXISTS
		(
			SELECT Module_Id FROM Modules
			WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Modules.Module_State in (2,4,3) 
		)
	) as SkillCount,
	(
		select count(distinct Modules.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where Modules.Module_State in (2,4,3) and User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		)
	) as ModuleCount,
	ISNULL
	(
		(
			select cast(SUM(UserCount * ParticipationPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
			from cteModuleEngagementDetails
			where cteModuleEngagementDetails.FieldId = cteUserDefinedFieldsWithUserIds.FieldId
			and  cteModuleEngagementDetails.FieldValue = cteUserDefinedFieldsWithUserIds.FieldValue
		) 
	,0) as ParticipationPercentage,
	ISNULL
	(
		(
			select cast(SUM(UserCount * CompletionPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
			from cteModuleEngagementDetails
			where cteModuleEngagementDetails.FieldId = cteUserDefinedFieldsWithUserIds.FieldId
			and  cteModuleEngagementDetails.FieldValue = cteUserDefinedFieldsWithUserIds.FieldValue
		) 
	,0) as CompletionPercentage,
	(
		SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where Modules.Module_State in (2,4,3) 
		and (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
		and User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		)
	) as AssesmentCount,
	ISNULL
	(
	(
		select COUNT(User_Id) from 
		(
			SELECT DISTINCT Module_Audiences.User_Id FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) 
			and Activity_Type_Id IN (3)
			and Module_Audiences.User_Id in
			(
				SELECT Item FROM UTIL_SplitString(UserIds,',')
			)
			
			UNION

			SELECT DISTINCT Module_Audiences.User_Id FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) 
			and (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')
			and Module_Audiences.User_Id in
			(
				SELECT Item FROM UTIL_SplitString(UserIds,',')
			)
		)a
	),0) as AssesmentUserCount,
	ISNULL
	(
	(
		(
			select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
			from cteAssesmentEngagementDetails
			where cteAssesmentEngagementDetails.FieldId = cteUserDefinedFieldsWithUserIds.FieldId
			and  cteAssesmentEngagementDetails.FieldValue = cteUserDefinedFieldsWithUserIds.FieldValue
		)
	),0) as PassPercentage,
	ISNULL
	(
	(
		(
			select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
			from cteAssesmentEngagementDetails
			where cteAssesmentEngagementDetails.FieldId = cteUserDefinedFieldsWithUserIds.FieldId
			and  cteAssesmentEngagementDetails.FieldValue = cteUserDefinedFieldsWithUserIds.FieldValue
		)
	),0) as AverageScore
	from
	cteUserDefinedFieldsWithUserIds
	where FieldId = @fieldId
END


GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByUser]
	@managerId INT,
	@managerTypeId INT
AS
BEGIN

DECLARE @DynamicPivotQuery1 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery2 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery3 AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Id)
FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @DynamicPivotQuery1 = 
N'
select UserDetail.*,
(
	select First_Name + '' '' + Last_Name from Users where User_Id = User_Managers.Manager_Id
) as ReporteeOf,
Manager_Type_Name as ReporteeType,
User_Managers.Manager_Type_Id as ManagerTypeId,
cast
(
	(
		case when exists(select user_Id from User_Managers where manager_id=UserId and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + ')
		then 1
		else 0
		end
	)
as bit) as HasReportees,
( 
	select 
	distinct User_Managers.Manager_Type_Id as ManagerTypeId,
	Manager_Type_Name as ManagerTypeName
	from User_Managers
	inner join Manager_Type_Definitions
	on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
	where Manager_Id = UserId
	FOR JSON PATH
) as ManagerTypesEligible
from 
(
	select * from
	(
		select Users.User_Id as UserId,
		(First_Name + '' '' + Last_Name) as UserName,
		(
			select count(distinct Skill_Id) from Skill_Users_Mapping 
			where 
			User_Id = Users.User_Id AND 
			EXISTS
			(
				SELECT Module_Id FROM Modules
				WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Modules.Module_State in (2,4,3) 
			)
		) as SkillCount,
		(
			select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			where User_Id = Users.User_Id AND Modules.Module_State in (2,4,3) 
		) as ModuleCount,
		(
			select COUNT(Module_ID) from
			(
				SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
				INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
				INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
				INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
				WHERE Modules.Module_State in (2,4,3)
				AND Modules.Module_Type = 1 and Module_Audiences.User_Id = Users.User_Id 
			
				UNION

				SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
				INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
				WHERE Modules.Module_State in (2,4,3)
				AND Modules.Module_Type IN (2,3)
				AND Module_Audiences.Completion_Percentage > 0
				AND User_Id = Users.User_Id 

				UNION

				SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
				INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
				WHERE Modules.Module_State in (2,4,3)
				AND Modules.Module_Type = 4
				AND Module_Audiences.Is_Complete = 1
				AND User_Id = Users.User_Id 
			)a
		) as ParticipationCount,'
SET @DynamicPivotQuery2 = 
N'
		(
			SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
			WHERE Modules.Module_State in (2,4,3) AND User_Id = Users.User_Id 
		) as CompletionCount,
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			where User_Id = Users.User_Id 
			and (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
		) as AssesmentCount,
		1 as AssesmentUserCount,'
	SET @DynamicPivotQuery3 =
	N'
		ISNULL
		(
		(
			SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
			INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) and ActivityScores_View.Result = ''Pass''
			AND Module_Audiences.User_Id = Users.User_Id 
		),0) as PassCount,
		ISNULL
		(
		(
			SELECT AVG(UserScorePercentage) FROM Module_Audiences
			INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) 
			AND Module_Audiences.User_Id = Users.User_Id 
		),0) as AverageScore,
		Organisation_Meta_Data_Definitions.Field_Id as fieldId,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where  User_Status in (1,3)
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
	) as PivotTable
) UserDetail left join User_Managers on UserDetail.UserId = User_Managers.User_Id
left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
  where UserId in
	(
		select user_Id from User_Managers where manager_id=' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + '
	) and User_Managers.Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + '
  order by UserName'

EXEC(@DynamicPivotQuery1 + @DynamicPivotQuery2 + @DynamicPivotQuery3)

END

GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByUserForActivity]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@activityId INT
	
AS
BEGIN

		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
		),
		cteModuleAudiences
		AS
		(
			select 
			distinct User_Id
			from Module_Audiences
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			where User_Id in
			(
				select User_Id from cteUserManager
			) AND Activity_Id = @activityId
		)

		select 
		Users.User_Id as UserId,
		(Users.First_Name + ' ' + Users.Last_Name) as UserName,
		(
			select MIN(Start_Time) from Learner_Activity_Analytics where Activity_Id = @activityId AND User_Id = Users.User_Id
		) as ActivityStartDate,
		(
			case
			when exists (select Is_Complete from Learner_Activity_Completion where Activity_Id = @activityId AND User_Id = Users.User_Id and Is_Complete = 1)
			then 
				(select MAX(End_Time) from Learner_Activity_Analytics where Activity_Id = @activityId AND User_Id = Users.User_Id)
			else
				null
			end
		) as ActivityEndDate,
		(
			select UserScorePercentage from ActivityScores_View where ActivityId = @activityId AND UserId = Users.User_Id
		) as ActivityScore,
		(
			select Result from ActivityScores_View where ActivityId = @activityId AND UserId = Users.User_Id
		) as ActivityResult,
		cast(
			(
				case
				when exists (select Is_Complete from Learner_Activity_Completion where Activity_Id = @activityId AND User_Id = Users.User_Id and Is_Complete = 1)
				then 
					1
				else
					0
				end
			)
		as bit) as IsActivityCompleted
		from Users
		where User_Id in 
		(
			select User_Id from cteModuleAudiences
		)
END


GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByUserForUDF]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@fieldId INT,
	@fieldValue INT
AS
BEGIN
	
	DECLARE @DynamicPivotQuery AS NVARCHAR(MAX)
	DECLARE @ColumnName AS NVARCHAR(MAX)

	SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
		   + QUOTENAME(Field_Id)
	FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

	SET @DynamicPivotQuery = 
	N'
	WITH cteUserManager
	AS 
	(
		select User_Id from User_Managers where Manager_Id = ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + '
		UNION ALL
		select user_managers.User_Id from User_Managers
		INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
		WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + ' and ' + cast(@reporteeType as varchar(50)) + ' = 2
	),
	tblUserDetails
	AS
	(
		select * from
		(
			select 
			First_Name,
			Last_Name,
			Users.User_Id,
			User_Name,
			Email,
			Organisation_Meta_Data_Definitions.Field_Id as fieldId,
			case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
			from Users
			left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
			left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
			left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
			where Users.user_id in 
			(
				select distinct User_Id from cteUserManager
			) and User_Status in (1,3)
		) as sourcetable
		PIVOT 
		(
			MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
		) as PivotTable
	)

	SELECT 
	tblUserDetails.User_Id as UserId,
	(tblUserDetails.First_Name + '' '' + tblUserDetails.Last_Name) as UserName,
	Module_Name as ModuleName,
	Modules.Module_Id as ModuleId,
	case when Completion_Percentage > 100 then 100 else ROUND(Completion_Percentage,0) end as CompletionPercentage,
	Published_On as PublishedOn,
	Completed_On as CompletedOn,
	(
		SELECT Activity_Name,UserScorePercentage,Result FROM Module_Audiences
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
		INNER JOIN Activities ON ActivityScores_View.activityId = Activities.Activity_Id
		WHERE Module_Audiences.Module_Id = Modules.Module_Id
		and Module_Audiences.User_Id = tblUserDetails.User_Id
		FOR JSON PATH  
	) as AssesmentDetail,
	' + @ColumnName + '
	FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN tblUserDetails on Module_Audiences.User_Id = tblUserDetails.User_Id
	WHERE Modules.Module_State in (2,4,3) AND
	Module_Audiences.User_Id in 
	(
		select distinct User_Id from User_Meta_Data 
		where Field_Id = ' + ISNULL(cast(@fieldId as varchar(100)),'0') + ' and
		Field_Value = ''' + ISNULL(cast(@fieldValue as varchar(100)),'0') + '''
	)
	'

	EXEC(@DynamicPivotQuery)

END


GO

ALTER PROCEDURE [dbo].[GetOrganisationReportCompletionDetailsForModule]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@moduleId INT,
	@skillId INT = null
AS
BEGIN

DECLARE @DynamicPivotQuery AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Id)
FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

SET @DynamicPivotQuery = 
N'
WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers 
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id = ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + '  and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + ' and ' + cast(@reporteeType as varchar(50)) + ' = 2  and User_Status in (1,3)
)

select * from
(
	SELECT 
	Users.User_Id as UserId,
	(Users.First_Name + '' '' + Users.Last_Name) as UserName,
	Modules.Module_Id as ModuleId,
	Module_Name as ModuleName,
	Module_Type as ModuleType,
	(
		case
			when Enrollment_Type = 1 then ''Push Enrollment''
			when Enrollment_Type = 2 then ''Self Enrolled''
			when Enrollment_Type = 3 then ''Manager Enrolled''
		end
	) as EnrollmentType,
	Modules.Skill_Id as SkillId,
	Skill_Name as SkillName,
	Completion_Percentage as CompletionPercentage,
	Published_On as PublishedOn,
	Completed_On as CompletedOn,
	(
		SELECT Activities.Activity_Id,Activity_Name,UserScorePercentage,Result FROM Module_Audiences
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Activities ON Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
		LEFT JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
		WHERE Module_Audiences.Module_Id = Modules.Module_Id
		and Module_Audiences.User_Id = Users.User_Id
		and (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
		FOR JSON PATH, INCLUDE_NULL_VALUES 
	) as AssesmentDetail,
	Organisation_Meta_Data_Definitions.Field_Id as fieldId,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id
	LEFT JOIN User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	INNER JOIN Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	LEFT JOIN User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	WHERE Modules.Module_State in (2,4,3) AND 
	Modules.Module_Id = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_Id') + ' AND 
	Modules.Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Modules.Skill_Id') + ' AND 
	Users.User_Id in
	(
		select User_Id from cteUserManager
	)
)as sourcetable
PIVOT
(
	MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
) as PivotTable'

EXEC(@DynamicPivotQuery)

END

GO


