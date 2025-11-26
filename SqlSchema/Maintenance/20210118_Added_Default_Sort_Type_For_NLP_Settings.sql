IF EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 39 and ISJSON(Setting_Value) = 1) 
BEGIN
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.defaultSortType', 'relevance')
	WHERE Setting_Id = 39
END

GO