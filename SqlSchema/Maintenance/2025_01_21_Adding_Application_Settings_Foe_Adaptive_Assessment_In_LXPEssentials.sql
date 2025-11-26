UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(
                        JSON_MODIFY(
                            Setting_Value,
                            '$.lxpConfigurations.defaults.enableAdaptiveAssessmentForSelfAssignedSkills',
                            CAST(1 AS BIT)
                        ),
                        '$.lxpConfigurations.defaults.enableAdaptiveAssessmentForCompanyAssignedSkills',
                        CAST(1 AS BIT)
                    )
WHERE Setting_Id = 42;
GO
