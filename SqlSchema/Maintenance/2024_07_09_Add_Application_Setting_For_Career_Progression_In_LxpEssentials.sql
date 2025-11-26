Update Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.lxpConfigurations.defaults.roleReadinessConfig', JSON_QUERY(N'{
    "isEnabled": false,
    "departmentUdfId": 2,
    "designationUdfId": 1
}'))
WHERE Setting_Id = 42
GO

Update Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.lxpConfigurations.defaults.skillCategoryIds', JSON_QUERY(N'{
    "functional": 1,
    "leadership": 3,
    "mindset": 4,
    "digital": 2
}'))
WHERE Setting_Id = 42
GO