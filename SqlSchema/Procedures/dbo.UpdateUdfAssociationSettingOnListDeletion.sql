SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER  PROCEDURE [dbo].[UpdateUdfAssociationSettingForListDeletion]    
 @elementToRemove INT

AS  
      
BEGIN     

DECLARE @appSettingId INT = 34;
DECLARE @appJson NVARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = @appSettingId);
DECLARE @updatedJson NVARCHAR(MAX);
DECLARE @fieldId INT;

IF ISJSON(JSON_QUERY(@appJson, '$.learnerLandingPage.default.widgets')) > 0
BEGIN
    DROP TABLE IF EXISTS #tblWidgets;
	DROP TABLE IF EXISTS #tbludfmapping;
	
	SELECT @fieldId = Field_Id from User_Defined_Fields_List_Master where List_Item_Id = @elementToRemove

    SELECT value AS widgetData
    INTO #tblWidgets
    FROM OPENJSON(@appJson, '$.learnerLandingPage.default.widgets');

	SELECT JSON_Value(widgetData, '$.componentId') as Id, JSON_QUERY(widgetData, CONCAT('$.udfAssociations."', @fieldId ,'"')) as udfAssociations into #tbludfmapping FROM #tblWidgets

	-- Update the table to remove specified list item from all arrays in the udfAssociations column
	UPDATE #tbludfmapping
	SET udfAssociations = (
		SELECT JSON_QUERY('[' + STRING_AGG(CONCAT('"',value, '"'), ',') + ']')
		FROM OPENJSON(udfAssociations)
		WHERE value <> CAST(@elementToRemove as NVARCHAR)
	)
	WHERE CHARINDEX(CAST(@elementToRemove as NVARCHAR), udfAssociations) > 0;

	-- Update the widget json
	update t
	SET widgetData = JSON_MODIFY(widgetData, CONCAT('$.udfAssociations."', @fieldId ,'"'), JSON_QUERY(m.udfAssociations))
	FROM #tblWidgets t JOIN #tbludfmapping m on JSON_VALUE(t.widgetData, '$.componentId') = m.Id
	Where CHARINDEX(CAST(@fieldId as VARCHAR(MAX)), t.widgetData) > 0;

	SET @updatedJson = (SELECT JSON_QUERY('['+ STRING_AGG(widgetData,',')+']') FROM #tblWidgets)

	-- Update Application setting
	UPDATE Application_Settings
	SET Setting_Value = JSON_MODIFY(@appJson, '$.learnerLandingPage.default.widgets', JSON_QUERY(@updatedJson))
	WHERE Setting_Id = @appSettingId

END

END