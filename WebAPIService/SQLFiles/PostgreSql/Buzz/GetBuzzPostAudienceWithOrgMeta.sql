DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS buzzPostAudience;

CREATE TEMP TABLE tblParams AS
    SELECT
        @buzzPostId AS buzzPostId,
        @columnName AS columnName;

DO $$
DECLARE
    v_buzzPostId INT;
    v_columnName TEXT;
    column_definitions TEXT;
    column_names TEXT;
    select_columns TEXT;
    sql_query TEXT;
BEGIN
    SELECT buzzPostId, columnName INTO v_buzzPostId, v_columnName FROM tblParams LIMIT 1;

    SELECT 
        string_agg(
            CASE 
                WHEN Field_Type = 'String' THEN 'Field_Value_' || Field_ID::text || ' TEXT'
                ELSE 'List_Item_Value_' || Field_ID::text || ' TEXT'
            END, ', '
        ) 
    INTO column_definitions
    FROM Organisation_Meta_Data_Definitions;

    SELECT 
        string_agg(
            CASE 
                WHEN Field_Type = 'String' THEN 'Field_Value_' || Field_ID::text
                ELSE 'List_Item_Value_' || Field_ID::text
            END || ' AS "' || Field_Name || '"', ', '
        ) 
    INTO select_columns
    FROM Organisation_Meta_Data_Definitions;

    SELECT 
        string_agg(
            CASE 
                WHEN Field_Type = 'String' THEN 'Field_Value_' || Field_ID::text
                ELSE 'List_Item_Value_' || Field_ID::text
            END, ', '
        ) 
    INTO column_names
    FROM Organisation_Meta_Data_Definitions;

    EXECUTE 'CREATE TEMP TABLE buzzPostAudience (
                UserId INT,
                UserFullName TEXT,
                FirstName TEXT,
                LastName TEXT,
                Email TEXT,
                UserProfileLinks TEXT, 
                ' || column_definitions || '
             )';

    sql_query := '
        INSERT INTO buzzPostAudience (UserId, UserFullName, FirstName, LastName, Email, UserProfileLinks, ' || column_names || ')
        SELECT 
            Users.User_Id AS UserId,
            Users.Display_Name AS UserFullName,
            Users.First_Name AS FirstName,
            Users.Last_Name AS LastName,
            Users.Email AS Email,
            Users.User_Profile_Links AS UserProfileLinks,
            ' || select_columns || '
        FROM 
            BuzzPost_Audience
        INNER JOIN Users ON Users.User_Id = BuzzPost_Audience.User_Id
        LEFT JOIN UDF_Summary ON Users.User_Id = UDF_Summary.User_Id
        WHERE 
            BuzzPost_Audience.BuzzPost_Id = ' || v_buzzPostId;

    EXECUTE sql_query;
END $$;

SELECT * FROM buzzPostAudience;