DECLARE @RequiredFieldCount INT = (SELECT COUNT(1) FROM OPENJSON(@config));

WITH Config AS (
    SELECT 
        cfg.fieldId,
        value AS FieldValue,
        um.User_Id
    FROM OPENJSON(@config)
    WITH (
        fieldId INT '$.fieldId',
        listItemIds NVARCHAR(MAX) '$.listItemIds' AS JSON
    ) cfg
    CROSS APPLY OPENJSON(cfg.listItemIds)
    INNER JOIN User_Meta_Data um 
        ON um.Field_Id = cfg.fieldId 
        AND um.Field_Value = value
),
MatchedUsers AS (
    SELECT User_Id
    FROM Config
    GROUP BY User_Id
    HAVING COUNT(DISTINCT fieldId) = @RequiredFieldCount
)
SELECT top 1 u.Display_Name
FROM MatchedUsers m
JOIN Users u ON u.User_Id = m.User_Id
order by u.User_Id;