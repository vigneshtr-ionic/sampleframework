IF((SELECT JSON_VALUE(Setting_Value,'$.firebase.androidFallbackLink') FROM Application_Settings WHERE Setting_Id = 42) IS NULL)
BEGIN
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value,'$.firebase.androidFallbackLink','')
	FROM Application_Settings WHERE Setting_Id = 42
END

GO

IF((SELECT JSON_VALUE(Setting_Value,'$.firebase.iosIpadFallbackLink') FROM Application_Settings WHERE Setting_Id = 42) IS NULL)
BEGIN
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value,'$.firebase.iosIpadFallbackLink','')
	FROM Application_Settings WHERE Setting_Id = 42
END

GO