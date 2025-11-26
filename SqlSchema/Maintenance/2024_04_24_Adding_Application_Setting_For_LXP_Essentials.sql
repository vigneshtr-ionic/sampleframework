
IF EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 42 AND ISJSON(Setting_Value) = 1 AND JSON_QUERY(Setting_Value, '$.lxpConfigurations') IS NULL)
BEGIN
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.lxpConfigurations', JSON_QUERY(N'{
        "isEnabled": false,
        "defaults": {
            "baseLearningHours": 10,
            "isAssessmentsEnabled": true,
            "recommendationConfig": {
                "artifactCount": 10,
                "moduleCount": 10
            }
        },
        "addOns": {
            "skillsArchitect": {
                "isEnabled": false
            }
        }
    }'))
    WHERE Setting_Id = 42
END
GO


ALTER TABLE User_Skill_Progress
ADD CONSTRAINT DF_User_Skill_Progress_Id
DEFAULT NEWID() FOR Id;
GO

ALTER TABLE User_Skill_Progress
DROP CONSTRAINT UC_Skill_User_Proficiency
GO