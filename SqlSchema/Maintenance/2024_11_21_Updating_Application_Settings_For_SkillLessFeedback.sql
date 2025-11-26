BEGIN TRANSACTION
BEGIN TRY
    IF NOT EXISTS (
        SELECT 1
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts') CP
        WHERE Setting_Id = 42
        AND CP.value IN ('lxp', 'lxppro', 'lmslite')
    )
    BEGIN
    UPDATE Application_Settings
    set Setting_Value =  JSON_MODIFY(
                JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration.skillBasedAssessmentsEnabled', cast(1 as bit)),
                '$.peopleEvaluationConfiguration.allowSkillBasedFeebackCreation', cast(0 as bit)
            )
        WHERE
            Setting_Id = 42;
    END;
    COMMIT TRANSACTION
END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION
END CATCH
GO