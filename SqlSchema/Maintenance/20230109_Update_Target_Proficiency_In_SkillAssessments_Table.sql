UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.skillAssessmentConfiguration', JSON_QUERY(N'{"isEnabled": false}'))
WHERE Setting_Id = 42
GO


DROP TABLE IF EXISTS #tblSkills

CREATE TABLE #tblSkills 
(
    rowNumber INT IDENTITY(1,1),
    skillId INT
)

INSERT INTO #tblSkills (skillId)
SELECT DISTINCT Skill_Id
FROM Skill_Assessments

DECLARE @totalSkillsCount INT = (SELECT COUNT(1) FROM #tblSkills)
DECLARE @updatedSkillsRow INT = 1

BEGIN TRAN [SkillAssessmentUpdateTrans];

BEGIN TRY

    WHILE @updatedSkillsRow <= @totalSkillsCount
    BEGIN
        DECLARE @currentSkillId int = (SELECT SkillId FROM #tblSkills WHERE rowNumber = @updatedSkillsRow)
        DECLARE @assessmentType int, @assessmentConfig NVARCHAR(max);

        SELECT 
            TOP 1
            @assessmentType = Assessment_Type,
            @assessmentConfig = Assessment_Config
        FROM Skill_Assessments
        WHERE Skill_Id = @currentSkillId AND Target_Proficiency IS NULL

        DECLARE @targetProficiency INT = 1
        WHILE @targetProficiency <= 5 AND @assessmentType IS NOT NULL
        BEGIN

            IF NOT EXISTS (SELECT 1 FROM Skill_Assessments WHERE Skill_Id = @currentSkillId AND Target_Proficiency = @targetProficiency) 
            BEGIN
                INSERT INTO Skill_Assessments 
                    (Skill_Id, Assessment_Type, Assessment_Config,Target_Proficiency,Created_On,Updated_On)
                VALUES(@currentSkillId, @assessmentType, @assessmentConfig, @targetProficiency, GETUTCDATE(), GETUTCDATE())
            END

            SET @targetProficiency = @targetProficiency + 1
        END

        DELETE FROM Skill_Assessments
        WHERE Skill_Id = @currentSkillId AND Target_Proficiency IS NULL

        SET @updatedSkillsRow = @updatedSkillsRow + 1
    END

    COMMIT TRANSACTION [SkillAssessmentUpdateTrans]
    PRINT('Skill Assessments table updated successfully')

END TRY

BEGIN CATCH
    ROLLBACK TRANSACTION [SkillAssessmentUpdateTrans]
    PRINT('Skill Assessments table update failed')
END CATCH

DROP TABLE IF EXISTS #tblSkills
GO
