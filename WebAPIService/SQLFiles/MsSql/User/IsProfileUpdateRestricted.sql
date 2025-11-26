SELECT
CASE
    WHEN
        COUNT(CASE WHEN Setting_Id IN (3, 4, 5, 6) AND Setting_Value = 'true' THEN 1 END) = 4
        AND 
        COUNT(CASE WHEN Setting_Id = 41 AND ISJSON(Setting_Value) = 1 AND JSON_VALUE(Setting_Value, '$.disallowUserDefinedFieldsUpdate') = 'true' THEN 1 END) = 1
    THEN 1
    ELSE 0
END AS isProfileUpdateRestricted
FROM Application_Settings
WHERE Setting_Id IN (3, 4, 5, 6, 41)