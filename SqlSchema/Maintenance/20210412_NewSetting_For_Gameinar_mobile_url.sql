update Application_Settings  
		SET setting_value = JSON_MODIFY(setting_value, '$.appEntitlements.gameinarWebUrl', N'https://gameinar.disprz.com/') 
		WHERE Setting_Id = 33

GO