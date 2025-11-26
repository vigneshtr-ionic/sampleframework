DECLARE @userLicenseUdfId VARCHAR;
SET @userLicenseUdfId = (SELECT JSON_VALUE(Setting_Value,'$.clientDefaults.userLicenceUdfId') FROM Application_Settings where Setting_Id = 42 ) 

IF ISNULL(@userLicenseUdfId ,0) > 0
BEGIN
    UPDATE Application_Settings 
    set Setting_Value = 
    JSON_MODIFY(JSON_MODIFY(
    JSON_MODIFY(Setting_Value, '$.clientDefaults.userLicenseConfig', 
                JSON_QUERY( '{}')),'$.clientDefaults.userLicenseConfig.userLicenceUdfId',CAST(@userLicenseUdfId AS INT)),
                '$.clientDefaults.userLicenseConfig.userLicenceUdfValues',
                (
                    select JSON_QUERY(CONCAT('{' , STRING_AGG( '"' + LOWER(REPLACE(List_Item_Value,' ','')) + '":"' +    CAST(List_Item_Id as nvarchar) + '"' ,',') , '}')) 
                    from User_Defined_Fields_List_Master where Field_Id = @userLicenseUdfId
                )
                )
    where Setting_Id = 42

    Update Application_Settings
    set Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.userLicenceUdfId',NULL) where Setting_Id = 42

END