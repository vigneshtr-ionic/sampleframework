/****** Object:  StoredProcedure [dbo].[SkillScoring_CheckAndUpdateSkillScoreForUser]    Script Date: 19/12/20 12:07:10 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE  OR ALTER  PROCEDURE [dbo].[SkillScoring_CheckAndUpdateSkillScoreForUser] 
	@UserId INT,
	@SkillId INT,
	@DEBUG INT = 0,
	@DEG_360_Score DECIMAL(18, 2) = NULL
AS
BEGIN

	DECLARE @CountOfModulesEnrolledUnderSkill INT = 
		(SELECT COUNT(MA.Module_ID) FROM Module_Audiences MA
		INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
		WHERE MA.User_Id = @UserId AND M.Skill_ID = @SkillId);

	-- Compute each individual Score - Deg_360_Assessments_Score, 
	-- Learning_Discipline_Score, Learning_Curiosity_Score, Learning_Effectiveness_Score
	DECLARE @New360AssessmentsScore DECIMAL(18,2) = 
	ISNULL(
        @DEG_360_Score,
        dbo.SkillScoring_Get360AssessmentsScoreForUserSkill(@UserId, @SkillId, DEFAULT, DEFAULT)
    );
	DECLARE @NewLearningDisciplineScore DECIMAL(18,2) = 0;
	DECLARE @NewLearningCuriosityScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetLearningCuriosityScoreForUserSkill(@UserId, @SkillId);
	DECLARE @NewLearningEffectivenessScore DECIMAL(18,2) = 
		(SELECT ISNULL(CAST (AVG(V.UserScorePercentage) AS DECIMAL(18,2)), 0)
		FROM ActivityScores_View V
		INNER JOIN Module_Activities_Mapping MAM ON MAM.Activity_ID = V.ActivityId
		INNER JOIN Modules M on M.Module_ID = MAM.Module_ID
		WHERE V.UserId = @UserId AND M.Skill_ID = @SkillId);

	IF @CountOfModulesEnrolledUnderSkill > 0 
	BEGIN
		-- @NewLearningDisciplineScore = coursescompleted / @CountOfModulesEnrolledUnderSkill
		SELECT @NewLearningDisciplineScore = CAST(COUNT(MA.Module_ID) AS DECIMAL(18,2)) * 100 / @CountOfModulesEnrolledUnderSkill
		FROM Module_Audiences MA INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
		WHERE MA.User_Id = @UserId AND M.Skill_ID = @SkillId AND MA.Is_Complete = 1;
	END

	IF @DEBUG = 1
	BEGIN
		PRINT CONCAT('@New360AssessmentsScore = ', @New360AssessmentsScore);
		PRINT CONCAT('@NewLearningDisciplineScore = ', @NewLearningDisciplineScore);
		PRINT CONCAT('@NewLearningCuriosityScore = ', @NewLearningCuriosityScore);
		PRINT CONCAT('@NewLearningEffectivenessScore = ', @NewLearningEffectivenessScore);
	END

	DECLARE @json NVARCHAR(4000) = 
		(SELECT TOP 1 Setting_Value FROM Application_Settings WHERE Setting_Id = 47);

	-- Compute @NewLearningAgilityScore 
	DECLARE @LearningDisciplineWeights DECIMAL(5,2) = CAST(JSON_VALUE(@json, '$.weightsForLearningAgilityScore.learningDiscipline') AS DECIMAL(5,2));
	DECLARE @LearningCuriosityWeights DECIMAL(5,2) = CAST(JSON_VALUE(@json, '$.weightsForLearningAgilityScore.learningCuriosity') AS DECIMAL(5,2));
	DECLARE @learningEffectivenessWeights DECIMAL(5,2) = CAST(JSON_VALUE(@json, '$.weightsForLearningAgilityScore.learningEffectiveness') AS DECIMAL(5,2));
	
	DECLARE @NewLearningAgilityScore DECIMAL(18,2) = (
		(@NewLearningDisciplineScore * @LearningDisciplineWeights) + 
		(@NewLearningCuriosityScore * @LearningCuriosityWeights) +
		(@NewLearningEffectivenessScore * @learningEffectivenessWeights)
 	);
	DECLARE @assessmentCount INT = (SELECT COUNT(V.UserScorePercentage)
                                                            FROM ActivityScores_View V
                                                            INNER JOIN Module_Activities_Mapping MAM ON MAM.Activity_ID = V.ActivityId
                                                            INNER JOIN Modules M on M.Module_ID = MAM.Module_ID
                                                            WHERE V.UserId = @UserId AND M.Skill_ID = @SkillId);
	IF @assessmentCount = 0
	BEGIN
		SET @NewLearningAgilityScore = (
			((@NewLearningDisciplineScore * @LearningDisciplineWeights) + (@NewLearningCuriosityScore * @LearningCuriosityWeights))/
			 (@LearningDisciplineWeights + @LearningCuriosityWeights)
		)
	END
	-- Compute @NewSkillScore
	DECLARE @NewSkillScore DECIMAL(18,2) = (
		(@NewLearningAgilityScore * CAST (JSON_VALUE(@json, '$.weightsForSkillScore.learningAgility') AS DECIMAL(5,2))) + 
		(@New360AssessmentsScore * CAST (JSON_VALUE(@json, '$.weightsForSkillScore.feedback360Degree') AS DECIMAL(5,2))) 
	);

	IF @DEBUG = 1
	BEGIN
		PRINT CONCAT('@NewLearningAgilityScore = ', @NewLearningAgilityScore);
		PRINT CONCAT('@NewSkillScore = ', @NewSkillScore);
	END

	-- Check if record exists in User_Skill_Scoring_Components 
	IF EXISTS (SELECT 1 FROM User_Skill_Scoring_Components 
			   WHERE USER_Id = @UserId AND SKill_Id = @SkillId)
	BEGIN
		-- check if the new computed scores are different and if so update
		IF NOT EXISTS (SELECT 1 FROM User_Skill_Scoring_Components 
			   WHERE USER_Id = @UserId AND SKill_Id = @SkillId 
			   AND Deg_360_Assessments_Score = @New360AssessmentsScore 
			   AND Learning_Discipline_Score = @NewLearningDisciplineScore 
			   AND Learning_Curiosity_Score = @NewLearningCuriosityScore 
			   AND Learning_Effectiveness_Score = @NewLearningEffectivenessScore
			   AND Learning_Agility_Score = @NewLearningAgilityScore)
		BEGIN
			-- Update User_Skill_Scoring_Components with new values
			UPDATE User_Skill_Scoring_Components 
			SET    Deg_360_Assessments_Score = @New360AssessmentsScore,
				   Learning_Discipline_Score = @NewLearningDisciplineScore,
				   Learning_Curiosity_Score = @NewLearningCuriosityScore,
				   Learning_Effectiveness_Score = @NewLearningEffectivenessScore,
				   Learning_Agility_Score = @NewLearningAgilityScore,
				   Updated_On = GETUTCDATE()
			WHERE  USER_Id = @UserId AND SKill_Id = @SkillId;

			-- update Skill_Users_Mapping with new Skill Score
			UPDATE Skill_Users_Mapping
			SET    Current_Skill_Score = @NewSkillScore,
			       Previous_Skill_Score = Current_Skill_Score,
				   Skill_Score_Updated_On = GETUTCDATE()
			WHERE Skill_ID = @SkillId AND User_Id = @UserId
			AND   User_Context_Id = 2 -- LEARNER Context record;
		END
	END
	ELSE -- Else if no User_Skill_Scoring_Components record exists
	BEGIN
		-- INSERT INTO User_Skill_Scoring_Components
		INSERT INTO [dbo].[User_Skill_Scoring_Components]
				   ([User_Id]
				   ,[Skill_Id]
				   ,[Deg_360_Assessments_Score]
				   ,[Learning_Discipline_Score]
				   ,[Learning_Curiosity_Score]
				   ,[Learning_Effectiveness_Score]
				   ,[Learning_Agility_Score]
				   ,[Updated_On])
			 VALUES
				   (@UserId
				   ,@SkillId
				   ,@New360AssessmentsScore
				   ,@NewLearningDisciplineScore
				   ,@NewLearningCuriosityScore
				   ,@NewLearningEffectivenessScore
				   ,@NewLearningAgilityScore
				   ,GETUTCDATE())

		-- update Skill_Users_Mapping with new Skill Score
			UPDATE Skill_Users_Mapping
			SET    Current_Skill_Score = @NewSkillScore,
			       Skill_Score_Updated_On = GETUTCDATE()
			WHERE Skill_ID = @SkillId AND User_Id = @UserId
			AND   User_Context_Id = 2 -- LEARNER Context record;
	END

END
GO
