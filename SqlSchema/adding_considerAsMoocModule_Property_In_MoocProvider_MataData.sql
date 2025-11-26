UPDATE [MOOC_Partners] 
	SET Meta_Data = JSON_MODIFY( Meta_Data,'$.considerAsMoocModule',CAST(1 AS BIT))
	WHERE Partner_Id >= 4000 and Partner_Id < 5000
GO