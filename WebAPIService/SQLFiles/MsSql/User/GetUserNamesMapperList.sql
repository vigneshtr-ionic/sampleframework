DECLARE @TempUserNames TABLE ( RowId INT, UserName NVARCHAR(200));
INSERT INTO @TempUserNames ( RowId, UserName)
SELECT
    CAST(JSON_VALUE(value,'$.RowId') AS INT) RowId,
    CAST(JSON_VALUE(value,'$.UserName') AS NVARCHAR(200)) UserName
FROM OPENJSON(@excelUserNamesJson);

WITH TempUserNamesCTE AS (
    SELECT RowId, UserName,
        ROW_NUMBER() OVER (PARTITION BY [UserName] ORDER BY (SELECT NULL)) AS RowNum
    FROM @TempUserNames
),
GenerateUserNamesCTE AS (
    SELECT UserName, 1 AS Increment, RowId, RowNum, 1 occurrence
    FROM TempUserNamesCTE
    UNION ALL
    SELECT g.UserName, Increment + 1 AS Increment, t.RowId, t.RowNum,
        CASE
            WHEN EXISTS (SELECT 1 FROM Users WHERE [User_Name] = g.UserName + CAST(Increment AS VARCHAR(10)))
                THEN occurrence
            ELSE occurrence + 1
        END occurrence
    FROM GenerateUserNamesCTE g
    INNER JOIN TempUserNamesCTE t ON g.UserName = t.UserName and g.RowId = t.RowId
    WHERE
        Increment < 100
        AND (EXISTS (SELECT 1 FROM Users WHERE [User_Name] = g.UserName + CAST(Increment AS VARCHAR(10))) OR occurrence <> t.RowNum)
)
SELECT RowId,
    CASE
        WHEN MAX(Increment) >= 100
            THEN null
        ELSE UserName + CAST(MAX(Increment) AS VARCHAR(10))
    END AS UserName
FROM GenerateUserNamesCTE
GROUP BY RowId, UserName
OPTION (MAXRECURSION 100);