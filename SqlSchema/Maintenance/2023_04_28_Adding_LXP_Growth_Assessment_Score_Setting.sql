DECLARE @isLxpGrowthClient BIT = (
    CASE 
        WHEN EXISTS (
            SELECT 
                1
            FROM application_settings 
            CROSS APPLY openjson(JSON_QUERY(setting_value, '$.clientProducts'))
            WHERE setting_id = 42 AND [value] = 'lxpgrowth'
        )
        THEN 1
        ELSE 0
    END
)

IF @isLxpGrowthClient = 1
BEGIN
    INSERT INTO Skill_Assessments
    SELECT S.Skill_Id, 8, N'{}', 5, GETUTCDATE(), GETUTCDATE()
    FROM Skills S
    LEFT JOIN Skill_Assessments SA
        ON SA.Skill_Id = S.Skill_Id
    WHERE SA.Skill_Id IS NULL AND ISNULL(Disprz_Skill_Id, 0) > 0
END


IF NOT EXISTS
(
    SELECT 
        1
    FROM Application_Settings
    WHERE Setting_Id = 47 AND JSON_QUERY(Setting_Value, '$.assessmentScoreToPLMap') IS NOT NULL
) AND @isLxpGrowthClient = 1
UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.assessmentScoreToPLMap', JSON_QUERY(N'{
    "1": {
        "minScore": 0,
        "maxScore": 20
    },
    "2": {
        "minScore": 21,
        "maxScore": 40
    },
    "3": {
        "minScore": 41,
        "maxScore": 60
    },
    "4": {
        "minScore": 61,
        "maxScore": 80
    },
    "5": {
        "minScore": 81,
        "maxScore": 100
    }
}'))
WHERE Setting_Id = 47

GO