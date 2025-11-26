SELECT 
CASE
	WHEN COUNT(CASE WHEN Setting_Id IN ( 3, 5 )AND Setting_Value = 'true' THEN 1 END) = 2 
	THEN 1
	ELSE 0
END AS IsPasswordUpdateRestricted,
CASE
	WHEN COUNT(CASE WHEN Setting_Id IN ( 4, 6 ) AND Setting_Value = 'true' THEN 1 END) = 2
	AND COUNT(CASE WHEN Setting_Id = 41 AND Isjson(Setting_Value) = 1 AND Json_value(Setting_Value, '$.disallowUserFirstClassFieldsUpdate') = 'true' 
	THEN 1
	END) = 1 
	THEN 1
	ELSE 0
END AS IsBasicProfileUpdateRestricted,
CASE
	WHEN COUNT(CASE WHEN Setting_Id = 41 AND Isjson(Setting_Value) = 1 AND Json_value(Setting_Value,'$.disallowUserDefinedFieldsUpdate') = 'true' THEN 1 END) = 1 
	THEN 1
	ELSE 0
END AS IsUdfUpdateRestricted
FROM   application_settings
WHERE  Setting_Id IN ( 3, 4, 5, 6, 41 )