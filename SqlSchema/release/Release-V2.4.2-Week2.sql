

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.skillBuilderConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.skillBuilderConfiguration', 
		JSON_QUERY(N'{ "enabled":false}')
	)
	WHERE Setting_Id = 42;
END
---- End of Script 1


ALTER TABLE User_Defined_Fields_Skills_Mapping
ALTER COLUMN [Mapping_Name] NVARCHAR(250) NULL;

ALTER TABLE User_Defined_Fields_Skills_Mapping_DELETED
ALTER COLUMN [Mapping_Name] NVARCHAR(250) NULL;
---- End of Script 2


ALTER TABLE User_Defined_Fields_Skills_Mapping
ALTER COLUMN [Mapping_Name] NVARCHAR(250) NULL;

ALTER TABLE User_Defined_Fields_Skills_Mapping_DELETED
ALTER COLUMN [Mapping_Name] NVARCHAR(250) NULL;
---- End of Script 3
