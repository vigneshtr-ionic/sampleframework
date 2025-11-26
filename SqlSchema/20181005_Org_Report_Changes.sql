
CREATE VIEW [dbo].[ActivityScores_View] AS      

select ActivityId,UserId,UserScorePercentage,Result from QuizScore_View
UNION
select ActivityId,UserId,UserScorePercentage,Result from TGAScore_View

GO

ALTER VIEW [dbo].[QuizScore_View] AS      

WITH ctePassCriteriaForActivity AS
(
	SELECT Activity_Id,
	passCriteria
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$' ) 
	WITH (passCriteria int '$.passCriteria')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuizPointsForDifficultyLevel AS
(
	SELECT Activity_Id,
	difficultyLevelId,
	positivePoints,
	negativePoints
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$.markingScheme' )
	WITH (difficultyLevelId int '$.difficultyLevelId',positivePoints decimal '$.positivePoints',negativePoints decimal '$.negativePoints')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuestionScore AS
(
	SELECT Activity_Id,
	(select positivePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
	and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level) as Score
	FROM Activities
	INNER JOIN Quiz_Question_Objects on Activities.Activity_Id = Quiz_Question_Objects.Quiz_Id
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteAggregateScore AS
(
	select Activity_Id,SUM(score) as score from cteQuestionScore group by Activity_Id
)
SELECT Activity_Id  as ActivityId,
User_Id as UserId,
SUM(Score) as UserScore,
(select score from cteAggregateScore where Activity_Id = a.Activity_Id) as QuestionTotalScore,
SUM(Score)/(select score from cteAggregateScore where Activity_Id = a.Activity_Id)*100 as UserScorePercentage,
CASE WHEN (SUM(Score)/(select score from cteAggregateScore where Activity_Id = a.Activity_Id)*100) >=
(select passCriteria from ctePassCriteriaForActivity where Activity_Id = a.Activity_Id)
THEN 'Pass' ELSE 'Fail' END as Result,
SUM(cast(Is_Correct as int)) as CorrectCount,
(select Count(Question_No) from Quiz_Question_Objects where Quiz_Id = a.Activity_Id) as QuestionCount
FROM
(
		SELECT 
		Activities.Activity_Id,
		Participant_User_Id as User_Id,
		Quiz_Participant_Answers.Question_No,
		CASE WHEN Is_Correct = 1
		THEN 
		(
		select positivePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
		and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
		)
		ELSE
		(
		select negativePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
		and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
		)
		END as score,
		Is_Correct

		FROM Activities  
		INNER JOIN Quiz_Question_Objects ON Activities.Activity_ID = Quiz_Question_Objects.Quiz_Id
		INNER JOIN Quiz_Participant_Answers ON Activities.Activity_ID = Quiz_Participant_Answers.Quiz_Id and Quiz_Question_Objects.Question_No = Quiz_Participant_Answers.Question_No 
		WHERE Activities.Activity_Type_ID = 3
)a group by Activity_Id,User_Id

GO

ALTER VIEW [dbo].[TGAScore_View] AS      

select
UserId,
ActivityId,
QuestionCount,
PercentRequired,
case when max(percentageCorrect) > 100 then 100 else max(percentageCorrect) end as UserScorePercentage,
case when max(percentageCorrect) > percentRequired then 'Pass' else 'Fail' end as Result
from
(
	select User_Id as userId,
	Learner_Activity_Completion.Activity_Id as activityId,
	questionCount,
	percentRequired,
	totalAnswered,
	totalCorrect,
	totalIncorrect,
	(cast(totalCorrect as decimal)/questionCount)*100 as percentageCorrect
	from Learner_Activity_Completion
	inner join Activities on  Learner_Activity_Completion.Activity_Id = Activities.Activity_Id
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$' )
	WITH (questionCount int '$.questionCount',percentRequired int '$.percentRequired')
	CROSS APPLY OPENJSON(Completion_Metadata, '$' ) 
	WITH (totalAnswered int '$.total_answered',totalCorrect int '$.total_correct', totalIncorrect INT '$.total_incorrect')
	where Activity_Type_Id=6 and Activity_Meta_Information like '%thetrainingarcade.com%' and Completion_Metadata != ''  
)a
group by userId,activityId,questionCount,percentRequired

GO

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
			SELECT COUNT(DISTINCT Module_Audiences.User_Id) FROM Activities 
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
		) as AssesmentUserCount,
		(
			SELECT COUNT(DISTINCT Module_Audiences.User_Id) FROM Module_Audiences
			INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) and ActivityScores_View.Result = 'Pass'
			AND Module_Audiences.User_Id in
			(
				SELECT User_Id FROM cteUserManager
			) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		) as AssesmentPassCount,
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


CREATE PROCEDURE [dbo].[GetOrganisationReportByActivitiesForModule]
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
	@skillId INT,
	@moduleId INT,
	@result NVARCHAR(10) = null
	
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
			LEFT JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
			where Modules.Module_State in (2,4,3) AND cteModuleAudiences.Module_Id =  M.Module_Id
			AND Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
			AND ISNULL(ActivityScores_View.Result,'Null') = ISNULL(ISNULL(@result,ActivityScores_View.Result),'Null')
		) as UserCount,
		(
			SELECT COUNT(distinct cteModuleAudiences.User_Id) FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id 
			AND ActivityScores_View.Result = 'Pass'
		) as PassCount,
		ISNULL(
		(
			SELECT AVG(UserScorePercentage) as UserScorePercentage FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id 
			and Module_Activities_Mapping.Activity_ID = Activities.Activity_Id
			AND ISNULL(ActivityScores_View.Result,'Null') = ISNULL(ISNULL(@result,ActivityScores_View.Result),'Null')
		),0) as Averagescore
		FROM Activities 
		inner join Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
		inner join Modules M on Module_Activities_Mapping.Module_Id = M.Module_Id
		inner join Skills on M.Skill_Id = Skills.Skill_Id
		where Activities.Activity_Id in
		(
			select Activity_Id from Module_Activities_Mapping where Module_Id in
			(
				select Module_Id from Module_Audiences where User_Id in
				(
					SELECT User_Id FROM cteUserManager
				)
			)
		) and (Activity_Type_Id IN (2,3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
		and Skills.Skill_Id = ISNULL(@skillId,Skills.Skill_Id) and M.Module_Id = ISNULL(@moduleId,M.Module_ID)
		order by Activity_Name
END

GO

CREATE PROCEDURE [dbo].[GetOrganisationReportByBatchesForModule]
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
			Is_Complete
			from Module_Audiences where User_Id in
			(
				select User_Id from cteUserManager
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
			SELECT COUNT(distinct cteModuleAudiences.User_Id) FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND cteModuleAudiences.User_ID = Learner_Activity_Analytics.User_ID
			WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id
			AND Modules.Module_Type = 1 
			)
			+
			(
			SELECT COUNT(distinct User_Id) FROM cteModuleAudiences
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_State in (2,4,3)
			AND Modules.Module_Type IN (2,3,4)
			AND Modules.Module_Id = M.Module_Id
			AND cteModuleAudiences.Completion_Percentage > 0
		) as ParticipationCount,
		(
			SELECT COUNT(distinct User_Id) FROM cteModuleAudiences
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID and Is_Complete = 1
			WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id 
		) as CompletionCount,
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN cteModuleAudiences on Module_Activities_Mapping.Module_ID = cteModuleAudiences.Module_ID
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id and 
			(Activity_Type_Id IN (2,3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
		) as AssesmentCount,
		(
			SELECT COUNT(DISTINCT cteModuleAudiences.User_Id) FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN cteModuleAudiences on Module_Activities_Mapping.Module_ID = cteModuleAudiences.Module_ID
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id and 
			(Activity_Type_Id IN (2,3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
		) as AssesmentUserCount,
		(
			SELECT COUNT(distinct cteModuleAudiences.User_Id) FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id 
			AND ActivityScores_View.Result = 'Pass'
		) as PassCount,
		ISNULL((
			SELECT AVG(UserScorePercentage) as UserScorePercentage FROM cteModuleAudiences
				INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
				INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
				INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
				WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = M.Module_Id
		),0) as averagescore
		from Modules M
		inner join Skills on M.Skill_Id = Skills.Skill_Id
		where M.Skill_Id = ISNULL(@skillId,M.Skill_Id)
		and Module_Id in (select distinct Module_Id from cteModuleAudiences) and Module_Id = ISNULL(@moduleId,Module_ID)
		Order By M.Module_Name
END

GO


ALTER PROCEDURE [dbo].[GetOrganisationReportBySkills]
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
			select user_managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2
		),
		ctemappedSkillIds
		AS
		(
			select Skill_Id,
			(
				STUFF((SELECT ',' + cast(Module_Id as varchar(50))
				   FROM Modules
				   WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id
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
			)
		) as ModuleCount,
		(
			select count(distinct User_Id) from Skills SubSkill
			INNER JOIN Modules on Skills.Skill_Id = Modules.Skill_Id
			INNER JOIN cteModuleAudiences on Modules.Module_Id = cteModuleAudiences.Module_Id
			where SubSkill.Skill_Id = Skills.Skill_Id
			and cteModuleAudiences.User_Id in
			(
				select User_Id from cteUserManager
			)
		) as UserCount,
		(
			SELECT COUNT(distinct cteModuleAudiences.User_Id) FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND cteModuleAudiences.User_ID = Learner_Activity_Analytics.User_ID
			WHERE Modules.Module_State in (2,4,3) AND Skill_Id = Skills.Skill_Id
			AND Modules.Module_Type = 1 AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
			)
			+
			(
			SELECT COUNT(distinct User_Id) FROM cteModuleAudiences
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_State in (2,4,3)
			AND Modules.Module_Type IN (2,3,4)
			AND Skill_Id = Skills.Skill_Id
			AND cteModuleAudiences.Completion_Percentage > 0
			AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		) as ParticipationCount,
		(
			SELECT COUNT(distinct User_Id) FROM cteModuleAudiences
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID and Is_Complete = 1
			WHERE Modules.Module_State in (2,4,3) AND Skill_Id = Skills.Skill_Id
			AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		) as CompletionCount,
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN cteModuleAudiences on Module_Activities_Mapping.Module_ID = cteModuleAudiences.Module_ID
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) AND Skill_Id = Skills.Skill_Id and 
			(Activity_Type_Id IN (2,3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
			AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		) as AssesmentCount,
		(
			SELECT COUNT(DISTINCT cteModuleAudiences.User_Id) FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN cteModuleAudiences on Module_Activities_Mapping.Module_ID = cteModuleAudiences.Module_ID
			INNER JOIN Modules on cteModuleAudiences.Module_ID = Modules.Module_ID
			where Modules.Module_State in (2,4,3) AND Skill_Id = Skills.Skill_Id and 
			(Activity_Type_Id IN (2,3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
			AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		) as AssesmentUserCount,
		(
			SELECT COUNT(distinct cteModuleAudiences.User_Id) FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) AND Skill_Id = Skills.Skill_Id 
			AND ActivityScores_View.Result = 'Pass'
			AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		) as PassCount,
		ISNULL
		(
		(
			SELECT AVG(UserScorePercentage) as UserScorePercentage FROM cteModuleAudiences
			INNER JOIN Modules On cteModuleAudiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND cteModuleAudiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) AND Skill_Id = Skills.Skill_Id 
			AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		),0) as averageScore
		from Skills
		inner join ctemappedSkillIds on Skills.Skill_Id = ctemappedSkillIds.Skill_Id
		where ModuleIds is not null and ctemappedSkillIds.Skill_Id = ISNULL(@skillId,ctemappedSkillIds.Skill_Id)
		order by Skill_Name
END

GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByUDF]
	@managerId INT,
	@managerTypeId INT,
	@skillId INT,
	@moduleId INT,
	@reporteeType INT,
	@fieldId INT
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
	)
	select
	FieldName,
	FieldValue,
	(
		SELECT count(distinct Item) FROM UTIL_SplitString(UserIds,',')
	) as UserCount,
	(
	select count(distinct Skill_Id) from Skill_Users_Mapping where User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		) and Skill_Id = ISNULL(@skillId,Skill_Id)
	) as SkillCount,
	(
		select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where Modules.Module_State in (2,4,3) and User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		) and Skill_Id = ISNULL(@skillId,Skill_Id) and Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
	) as ModuleCount,
	(
		SELECT COUNT(distinct Module_Audiences.User_Id) FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE Modules.Module_State in (2,4,3) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		)
		)
		+
		(
		SELECT COUNT(distinct User_Id) FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Modules.Module_State in (2,4,3)
		AND Modules.Module_Type IN (2,3,4)
		AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		AND Module_Audiences.Completion_Percentage > 0
		AND User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		)
	) as ParticipationCount,
	(
		SELECT COUNT(distinct User_Id) FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
		WHERE Modules.Module_State in (2,4,3) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID) AND User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		)
	) as CompletionCount,
	(
		SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where Modules.Module_State in (2,4,3) 
		AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID) 
		and (Activity_Type_Id IN (2,3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
		and User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		)
	) as AssesmentCount,
	(
		SELECT COUNT(DISTINCT Module_Audiences.User_Id) FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where Modules.Module_State in (2,4,3) 
		AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID) 
		and (Activity_Type_Id IN (2,3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
		and User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		)
	) as AssesmentUserCount,
	(
		SELECT COUNT(distinct Module_Audiences.User_Id) FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
		WHERE Modules.Module_State in (2,4,3) AND Skill_Id = ISNULL(@skillId,Skill_Id) AND Modules.Module_ID = ISNULL(@moduleId,Modules.Module_ID)
		AND ActivityScores_View.Result = 'Pass'
		AND Module_Audiences.User_Id in
		(
			SELECT Item FROM UTIL_SplitString(UserIds,',')
		)
	) as PassCount
	from
	cteUserDefinedFieldsWithUserIds
	where FieldId = @fieldId
END

GO

ALTER PROCEDURE [dbo].[GetOrganisationReportByUser]
	@managerId INT,
	@managerTypeId INT,
	@skillId INT,
	@moduleId INT
AS
BEGIN

DECLARE @DynamicPivotQuery1 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery2 AS NVARCHAR(MAX)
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
			select count(distinct Skill_Id) from Skill_Users_Mapping where User_Id = Users.User_Id and Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Skill_Id') + '
		) as SkillCount,
		(
			select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			where User_Id = Users.User_Id AND Modules.Module_State in (2,4,3) and Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Skill_Id') + ' and Modules.Module_ID = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_ID') + '
		) as ModuleCount,
		(
			SELECT COUNT(distinct Module_Audiences.User_Id) FROM Module_Audiences
			INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
			WHERE Modules.Module_State in (2,4,3)
			AND Modules.Module_Type = 1 and Module_Audiences.User_Id = Users.User_Id and Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Skill_Id') + ' and Modules.Module_ID = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_ID') + '
			)
			+
			(
			SELECT COUNT(distinct User_Id) FROM Module_Audiences
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_State in (2,4,3)
			AND Modules.Module_Type IN (2,3,4)
			AND Module_Audiences.Completion_Percentage > 0
			AND User_Id = Users.User_Id and Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Skill_Id') + ' and Modules.Module_ID = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_ID') + '
		) as ParticipationCount,'
SET @DynamicPivotQuery2 = 
N'
		(
			SELECT COUNT(distinct User_Id) FROM Module_Audiences
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
			WHERE Modules.Module_State in (2,4,3) AND User_Id = Users.User_Id and Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Skill_Id') + ' and Modules.Module_ID = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_ID') + '
		) as CompletionCount,
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			where User_Id = Users.User_Id and Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Skill_Id') + ' and Modules.Module_ID = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_ID') + '
			and (Activity_Type_Id IN (2,3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
		) as AssesmentCount,
		(
			SELECT COUNT(DISTINCT Module_Audiences.User_Id) FROM Activities 
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			where User_Id = Users.User_Id and Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Skill_Id') + ' and Modules.Module_ID = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_ID') + '
			and (Activity_Type_Id IN (2,3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
		) as AssesmentUserCount,
		(
			SELECT COUNT(distinct Module_Audiences.User_Id) FROM Module_Audiences
			INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
			WHERE Modules.Module_State in (2,4,3) and ActivityScores_View.Result = ''Pass''
			AND Module_Audiences.User_Id = Users.User_Id and Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Skill_Id') + ' and Modules.Module_ID = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_ID') + '
		) as PassCount,
		Organisation_Meta_Data_Definitions.Field_Id as fieldId,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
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

EXEC(@DynamicPivotQuery1 + @DynamicPivotQuery2)

END

GO

CREATE PROCEDURE [dbo].[GetOrganisationReportByUserForActivity]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@activityId INT
	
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

CREATE PROCEDURE [dbo].[GetOrganisationReportByUserForUDF]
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
	cteUserMetaDataUsers
	AS
	(
		select distinct User_Id from User_Meta_Data where user_id in 
		(
			select User_Id from cteUserManager
		) and Field_Id =' + cast(@fieldId as varchar(50)) + ' and Field_Value =''' + cast(@fieldValue as varchar(50)) + '''
	)

	select * from
	(
		SELECT 
		Users.User_Id as UserId,
		(Users.First_Name + '' '' + Users.Last_Name) as UserName,
		Module_Name as ModuleName,
		Modules.Module_Id as ModuleId,
		Completion_Percentage as CompletionPercentage,
		Published_On as PublishedOn,
		Completed_On as CompletedOn,
		(
			SELECT Activity_Name,UserScorePercentage,Result FROM Module_Audiences
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
			INNER JOIN Activities ON ActivityScores_View.activityId = Activities.Activity_Id
			WHERE Module_Audiences.Module_Id = Modules.Module_Id
			and Module_Audiences.User_Id = Users.User_Id
			FOR JSON PATH  
		) as AssesmentDetail,
		Organisation_Meta_Data_Definitions.Field_Id as fieldId,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id
		LEFT JOIN User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		INNER JOIN Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		LEFT JOIN User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		WHERE Modules.Module_State in (2,4,3)  AND Users.User_Id in
		(
			select User_Id from cteUserMetaDataUsers
		)
	)as sourcetable
	PIVOT
	(
		MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
	) as PivotTable'


	EXEC(@DynamicPivotQuery)

END

GO

ALTER PROCEDURE [dbo].[GetOrganisationReportCompletionDetailsForModule]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@moduleId INT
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
)

select * from
(
	SELECT 
	Users.User_Id as UserId,
	(Users.First_Name + '' '' + Users.Last_Name) as UserName,
	Completion_Percentage as CompletionPercentage,
	Published_On as PublishedOn,
	Completed_On as CompletedOn,
	(
		SELECT Activity_Name,UserScorePercentage,Result FROM Module_Audiences
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
		INNER JOIN Activities ON ActivityScores_View.activityId = Activities.Activity_Id
		WHERE Module_Audiences.Module_Id = Modules.Module_Id
		and Module_Audiences.User_Id = Users.User_Id
		FOR JSON PATH  
	) as AssesmentDetail,
	Organisation_Meta_Data_Definitions.Field_Id as fieldId,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id
	LEFT JOIN User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	INNER JOIN Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	LEFT JOIN User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	WHERE Modules.Module_State in (2,4,3) AND Modules.Module_Id = ' + cast(@moduleId as varchar(50)) + ' AND Users.User_Id in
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
