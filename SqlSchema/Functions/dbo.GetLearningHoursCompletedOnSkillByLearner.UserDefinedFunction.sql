CREATE OR ALTER           FUNCTION [dbo].[GetLearningHoursCompletedOnSkillByLearner]
 ( @userId INT, @skillId INT, @dueDate DATETIME, @isModuleAllowed BIT  = 0,@isArtifactAllowed BIT = 0 ) 
RETURNS DECIMAL(18,2)
AS
BEGIN
DECLARE @learninghoursCompleted DECIMAL(18,2) = 0;
DECLARE @learninghoursCompletedOnAllModules DECIMAL(18,2) = 0;
DECLARE @learninghoursCompletedOnAllArtefacts DECIMAL(18,2) = 0;
DECLARE @DisprzSkillId INT = (
		select Disprz_Skill_Id FROM Skills where Skill_ID = @SkillId);

IF @isModuleAllowed = 1
BEGIN

	DECLARE @UsersLearninghoursCompleted TABLE (
			Module_ID int, LearninghoursCompleted DECIMAL(18,2), Enrollment_Type INT
		);

	IF @DisprzSkillId IS NULL OR @DisprzSkillId = 0
	BEGIN
		INSERT INTO @UsersLearninghoursCompleted
		SELECT MA.Module_ID, 
				dbo.GetLearningHoursCompletedOnModuleByLearner(@UserId, MA.Module_ID), -- Mins
				MA.Enrollment_Type
		FROM Module_Audiences MA
		INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
		WHERE MA.User_Id = @UserId AND M.Skill_ID = @SkillId  and (@dueDate IS NULL OR MA.Published_On > @dueDate) AND MA.Is_Complete = 1
	END
	ELSE -- @DisprzSkillId has valid value
	BEGIN
		INSERT INTO @UsersLearninghoursCompleted
		SELECT MA.Module_ID, 
				dbo.GetLearningHoursCompletedOnModuleByLearner(@UserId, MA.Module_ID), -- Mins
				MA.Enrollment_Type
		FROM Module_Audiences MA
		INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
		WHERE MA.User_Id = @UserId  AND MA.Is_Complete = 1 and (@dueDate IS NULL OR MA.Published_On > @dueDate) AND (
			(M.Skill_ID = @SkillId)
			OR
			(M.All_Skill_Ids IS NOT NULL AND LEN(M.All_Skill_Ids) > 0 
				AND EXISTS(SELECT Value from OPENJSON(M.All_Skill_IDS,'$') where value = @DisprzSkillId))
		);
	END

	SET @learninghoursCompletedOnAllModules = (
		SELECT ISNULL(SUM(LearninghoursCompleted), 0) FROM @UsersLearninghoursCompleted
	);

END

IF @isArtifactAllowed = 1
BEGIN 
	SELECT @learninghoursCompletedOnAllArtefacts = ISNULL(SUM(a.Estimated_Duration_Seconds), 0)
	FROM Artifact_Audiences AA 
	INNER JOIN Artifacts A on AA.Artifact_Id = a.Artifact_Id
	WHERE User_Id = @UserId AND AA.Is_Complete = 1 AND (
		(((Associated_Disprz_Skills IS NULL OR LEN(Associated_Disprz_Skills) = 0) AND Client_Skill_Id = @SkillId))
		OR
		(Associated_Disprz_Skills IS NOT NULL AND LEN(Associated_Disprz_Skills) > 0 AND EXISTS(SELECT Value from OPENJSON(Associated_Disprz_Skills,'$') where value = @DisprzSkillId))
	) AND (@dueDate IS NULL OR Enrolled_On > @dueDate)
	SET @learninghoursCompletedOnAllArtefacts = CAST(@learninghoursCompletedOnAllArtefacts/60 as decimal(18,2))
END


SET @learninghoursCompleted = @learninghoursCompletedOnAllModules + @learninghoursCompletedOnAllArtefacts

return @learninghoursCompleted
END
GO
