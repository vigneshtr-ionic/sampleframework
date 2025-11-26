DROP TABLE IF EXISTS TempUserNamesTable;
CREATE TEMP TABLE TempUserNamesTable (
    RowId INTEGER,
    UserName VARCHAR(200),
    RowNum INTEGER
);

INSERT INTO TempUserNamesTable (RowId, UserName, RowNum)
SELECT 
    CAST(json_data->>'RowId' AS INTEGER) AS RowId,
    CAST(json_data->>'UserName' AS VARCHAR(200)) AS UserName,
    ROW_NUMBER() OVER (PARTITION BY json_data->>'UserName' ORDER BY NULL) AS RowNum
FROM json_array_elements(@excelUserNamesJson::json) AS j(json_data);

WITH RECURSIVE GenerateUserNamesCTE AS (
    SELECT 
        UserName, 1 AS Increment, RowId, RowNum, 1 AS occurrence
    FROM TempUserNamesTable
    UNION ALL
    SELECT 
        g.UserName, g.Increment + 1 AS Increment, t.RowId, t.RowNum,
        CASE
            WHEN EXISTS (SELECT 1 FROM Users WHERE User_Name = g.UserName || CAST(g.Increment + 1 AS VARCHAR(10)))
                THEN g.occurrence
            ELSE g.occurrence + 1
        END AS occurrence
    FROM GenerateUserNamesCTE g
    INNER JOIN TempUserNamesTable t ON g.UserName = t.UserName AND g.RowId = t.RowId
    WHERE
        g.Increment < 100
        AND (EXISTS (SELECT 1 FROM Users WHERE User_Name = g.UserName || CAST(g.Increment + 1 AS VARCHAR(10))) OR g.occurrence <> t.RowNum)
)
SELECT 
    RowId,
    CASE
        WHEN MAX(Increment) >= 100 THEN NULL
        ELSE UserName || CAST(MAX(Increment) AS VARCHAR(10))
    END AS UserName
FROM GenerateUserNamesCTE
GROUP BY RowId, UserName;