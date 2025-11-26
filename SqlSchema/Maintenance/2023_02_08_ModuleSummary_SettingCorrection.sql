DECLARE @default NVARCHAR(max) = N'{
    "timerConfig": "* * * * *",
    "toCopyManager": false,
    "category": "{term_module_1} Reminders",
    "categoryOrder": 5,
    "moduleTypes": [],    
    "enrollmentTypes": [],
    "managerTypesToCc": [],
    "toIncludeMandatoryModules": false,
    "specificSelfpacedModules": [],
    "specificILTModules": [],
    "specificLiveModules": [],
    "isSpecificSelfpacedModule": false,
    "isSpecificILTModule": false,
    "isSpecificLiveModule": false
}'

DECLARE @metaData NVARCHAR(max) = (SELECT Configuration_MetaData FROM Constants_Email_Types WHERE Email_Type_Id = 33)

IF @metaData IS NULL OR @metaData = ''
BEGIN
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = @default
    WHERE Email_Type_Id = 33
END
ELSE
BEGIN
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.moduleTypes')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.moduleTypes',JSON_QUERY(Configuration_MetaData,'$.moduleTypes')) ELSE JSON_MODIFY(Configuration_MetaData,'$.moduleTypes',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.managerTypesToCc')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.managerTypesToCc',JSON_QUERY(Configuration_MetaData,'$.managerTypesToCc')) ELSE JSON_MODIFY(Configuration_MetaData,'$.managerTypesToCc',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.enrollmentTypes')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.enrollmentTypes',JSON_QUERY(Configuration_MetaData,'$.enrollmentTypes')) ELSE JSON_MODIFY(Configuration_MetaData,'$.enrollmentTypes',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.toIncludeMandatoryModules',ISNULL(JSON_VALUE(Configuration_MetaData, '$.toIncludeMandatoryModules'), JSON_VALUE(@default, '$.toIncludeMandatoryModules')))
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.specificSelfpacedModules')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.specificSelfpacedModules',JSON_QUERY(Configuration_MetaData,'$.specificSelfpacedModules')) ELSE JSON_MODIFY(Configuration_MetaData,'$.specificSelfpacedModules',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.specificILTModules')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.specificILTModules',JSON_QUERY(Configuration_MetaData,'$.specificILTModules')) ELSE JSON_MODIFY(Configuration_MetaData,'$.specificILTModules',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = (SELECT CASE WHEN ISJSON(JSON_QUERY(Configuration_MetaData,'$.specificLiveModules')) = 1 THEN JSON_MODIFY(Configuration_MetaData,'$.specificLiveModules',JSON_QUERY(Configuration_MetaData,'$.specificLiveModules')) ELSE JSON_MODIFY(Configuration_MetaData,'$.specificLiveModules',JSON_QUERY('[]')) END)
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.isSpecificSelfpacedModule',ISNULL(JSON_VALUE(Configuration_MetaData, '$.isSpecificSelfpacedModule'), JSON_VALUE(@default, '$.isSpecificSelfpacedModule')))
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.isSpecificILTModule',ISNULL(JSON_VALUE(Configuration_MetaData, '$.isSpecificILTModule'), JSON_VALUE(@default, '$.isSpecificILTModule')))
    WHERE Email_Type_Id = 33
    
    UPDATE Constants_Email_Types
    SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.isSpecificLiveModule',ISNULL(JSON_VALUE(Configuration_MetaData, '$.isSpecificLiveModule'), JSON_VALUE(@default, '$.isSpecificLiveModule')))
    WHERE Email_Type_Id = 33
END
GO
