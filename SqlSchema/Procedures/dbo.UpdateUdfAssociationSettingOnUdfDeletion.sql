SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[UpdateUdfAssociationSettingOnUdfDeletion]
    @fieldId INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @appSettingId INT = 34;
    DECLARE @appJson NVARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = @appSettingId);
    DECLARE @updatedJson NVARCHAR(MAX);

    IF ISJSON(JSON_QUERY(@appJson, '$.learnerLandingPage.default.widgets')) > 0
    BEGIN
        DECLARE @tblWidgets TABLE (
            widgetData NVARCHAR(MAX)
        );

        INSERT INTO @tblWidgets (widgetData)
        SELECT value
        FROM OPENJSON(@appJson, '$.learnerLandingPage.default.widgets');

        UPDATE @tblWidgets
        SET widgetData = JSON_MODIFY(widgetData, CONCAT('$.udfAssociations."', CAST(@fieldId AS NVARCHAR(MAX)), '"'), NULL);

        SET @updatedJson = (
            SELECT JSON_QUERY('[' + STRING_AGG(widgetData, ',') + ']') 
            FROM @tblWidgets
        );

        UPDATE Application_Settings
        SET Setting_Value = JSON_MODIFY(@appJson, '$.learnerLandingPage.default.widgets', JSON_QUERY(@updatedJson))
        WHERE Setting_Id = @appSettingId;
    END
END
GO
