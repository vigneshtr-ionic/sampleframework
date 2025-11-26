DECLARE @Query AS NVARCHAR(MAX);
DECLARE @ColumnName AS NVARCHAR(MAX);

-- Construct the @ColumnName by concatenating column names
SELECT @ColumnName = ISNULL(@ColumnName + ',', '') + columnName
FROM (
    SELECT 
        Field_Id, 
        CASE 
            WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST(Field_ID AS VARCHAR(10)) 
            ELSE 'List_Item_Value_' + CAST(Field_ID AS VARCHAR(10)) 
        END + ' AS [' + Field_Name + ']' AS columnName 
    FROM Organisation_Meta_Data_Definitions
) AS columnNames;

-- Construct the dynamic query
SET @Query = N'
SELECT 
    Users.User_Id AS UserId,
    Users.Display_Name AS UserFullName,
    Users.First_Name AS FirstName,
    Users.Last_Name AS LastName,
    Users.Email AS Email,
    Users.User_Profile_Links AS UserProfileLinks,
    ' + @ColumnName + '
FROM 
    BuzzPost_Audience
    INNER JOIN Users ON Users.User_Id = BuzzPost_Audience.User_Id
    LEFT JOIN UDF_Summary ON Users.User_Id = UDF_Summary.User_Id
WHERE 
    BuzzPost_Audience.BuzzPost_Id = @buzzPostId';

-- Execute the dynamic query
EXECUTE sp_executesql @Query, N'@buzzPostId INT', @buzzPostId;
