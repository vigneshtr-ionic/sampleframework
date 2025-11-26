-- Declare constants and variables
DECLARE @SYSTEM_CONFIGURATION INT = 42;
DECLARE @SKILL_SCORING_CONFIGURATION INT = 47;
DECLARE @USER_CONTEXT_TYPES__LEARNER INT = 2;
DECLARE @isLxpGrowth BIT = 
    IIF(
        EXISTS (
            SELECT 1
            FROM application_settings
            CROSS APPLY OPENJSON(JSON_QUERY(setting_value, '$.clientProducts'))
            WHERE setting_id = @SYSTEM_CONFIGURATION
                AND [value] = 'lxpgrowth'
        ), 1, 0
    );

DECLARE @PersonaFieldId INT = (
    SELECT ISNULL(
        JSON_VALUE(Setting_Value, '$.userPersonaUDFId'), 
        0
    )
    FROM Application_Settings
    WHERE Setting_Id = @SKILL_SCORING_CONFIGURATION
);

DECLARE @mappingIds NVARCHAR(MAX) = (
    SELECT STRING_AGG(Mapping_Id, ',') 
    FROM (
        SELECT Mapping_Id
        FROM Udfs_mapping_Field_Value_Associations umfva
        INNER JOIN Organisation_Meta_Data_Definitions omdd 
            ON umfva.Field_Id = omdd.Field_Id 
            AND omdd.Field_Type = 'List'
        INNER JOIN user_meta_data umd 
            ON umd.Field_id = umfva.Field_Id 
            AND TRY_CAST(umd.Field_Value AS INT) IS NOT NULL 
            AND umd.Field_Value = umfva.List_Item_Id 
            AND umd.User_Id = @userId 
        GROUP BY Mapping_Id
        HAVING (COUNT(DISTINCT umfva.Field_Id)) = (
            SELECT COUNT(DISTINCT umfva1.Field_Id) 
            FROM Udfs_mapping_Field_Value_Associations AS umfva1 
            WHERE umfva1.mapping_id = umfva.mapping_id
        )
        AND (STRING_AGG(CONCAT(CAST(umfva.Field_Id AS NVARCHAR(50)), ':', CAST(umfva.List_Item_Id AS NVARCHAR(50))), '#') WITHIN GROUP (ORDER BY umfva.Field_Id, umfva.List_Item_Id)) = 
            (STRING_AGG(CONCAT(CAST(umd.Field_Id AS NVARCHAR(50)), ':', CAST(umd.Field_Value AS NVARCHAR(50))), '#') WITHIN GROUP (ORDER BY umfva.Field_Id, umfva.List_Item_Id))
        AND EXISTS (
            SELECT 1 
            FROM UDFS_Mapping_Field_Value_Associations 
            WHERE Field_Id = @PersonaFieldId 
            AND Mapping_Id = umfva.Mapping_Id
        )
    ) AS result
);

-- Create and populate temporary table
CREATE TABLE #tblMappingWithSkillIds (
    rowNum INT,
    Mapping_Id INT,
    Skill_Id INT
);

INSERT INTO #tblMappingWithSkillIds
SELECT ROW_NUMBER() OVER (PARTITION BY SA.Skill_Id ORDER BY SA.Updated_On DESC) AS rowNum,
       SA.Mapping_Id,
       SA.Skill_Id
FROM UDFS_Mapping_Skill_Associations SA 
WHERE Mapping_Id IN (SELECT [Value] FROM STRING_SPLIT(@mappingIds, ','));

-- Select skill data
SELECT
    SU.Skill_Id AS skillId,
    S.Disprz_Skill_Id AS disprzSkillId,
    CASE 
        WHEN @isLxpGrowth = 0 THEN ROUND(
            IIF(ISNULL(SA.Target_Competency_Level, 0) > 0, dbo.GetCurrentSkillProficiency(ISNULL(SA.Target_Competency_Level, 0), SU.Current_Skill_Score), 0), 
            0
        )
        ELSE SU.Current_Competency_Level 
    END AS currentProficiencyLevel,
    IIF(SM.Deg_360_Assessments_Score > 100, 100, SM.Deg_360_Assessments_Score) AS skillFeedbackScore,
    CASE
        WHEN @isLxpGrowth = 1 THEN 5
        ELSE ISNULL(SA.Target_Competency_Level, 0)
    END AS targetProficiencyLevel
FROM Skill_Users_Mapping SU
INNER JOIN Skills S ON S.Skill_ID = SU.Skill_ID
LEFT JOIN User_Skill_Scoring_Components AS SM ON SU.Skill_Id = SM.Skill_Id 
    AND SM.User_Id = @userId
    AND @isLxpGrowth = 0 
LEFT JOIN #tblMappingWithSkillIds MS ON MS.Skill_Id = SM.Skill_Id
    AND MS.rowNum = 1
    AND @isLxpGrowth = 0
LEFT JOIN UDFS_Mapping_Skill_Associations AS SA ON SA.Skill_Id = S.Skill_ID
    AND MS.Mapping_Id = SA.Mapping_Id
    AND @isLxpGrowth = 0
WHERE SU.User_Id = @userId
  AND S.Disprz_Skill_Id > 0
  AND User_Context_Id = @USER_CONTEXT_TYPES__LEARNER
  AND (
    (@isLxpGrowth = 1 AND SU.Current_Competency_Level > 0)
    OR (@isLxpGrowth = 0 AND SU.Is_User_Self_Enrolled = 0 AND SU.Current_Skill_Score IS NOT NULL)
);

-- Drop temporary table
DROP TABLE #tblMappingWithSkillIds;
