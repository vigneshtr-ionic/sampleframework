SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserResctrictedDevices]
@adminUserId INT,
@firstName NVARCHAR(100),
@lastName NVARCHAR(100),
@email NVARCHAR(150),
@userName NVARCHAR(150),
@offset INT = 0,
@limit INT = 25,
@totalCount INT = 0 OUTPUT
AS
BEGIN
    DECLARE
    @query NVARCHAR(max),
    @countQuery NVARCHAR(max),
    @whereQuery NVARCHAR(max) = '',
    @fetchQuery NVARCHAR(max) = '';

    IF @firstname <> '' 
    SET @whereQuery += ' AND First_Name = ''' + @firstname + ''''

    IF @lastname <> '' 
    SET @whereQuery += ' AND Last_Name = ''' + @lastname + ''''

    IF @userName <> '' 
    SET @whereQuery += ' AND User_Name = ''' + @userName + ''''

    IF  @email <> '' 
    SET @whereQuery += ' AND Email = ''' + @email + ''''

    SET @fetchQuery = ' ORDER BY userId OFFSET '+CAST(@offset AS VARCHAR(30))+' ROWS FETCH NEXT '+CAST(@limit AS VARCHAR(30))+' ROWS ONLY '
    SET @query = N'select * from (
    SELECT
        u.User_Id AS userId,
        u.User_Name AS userName,
        u.Display_Name AS userFullName,
        u.First_Name AS firstName,
        u.Last_Name AS lastName,
        u.Email AS email,
    (
            SELECT 
                urd.Device_Id AS deviceId,
                urd.Device_Restriction_Id AS deviceRestrictionId,
                urd.Device_Type AS deviceType,
                urd.User_Agent_String AS userAgent,
                urd.Updated_On AS updatedOn FROM User_Restricted_Devices urd
			    WHERE urd.User_Id = u.User_Id
            FOR JSON PATH
        ) AS restrictedDevices
    FROM dbo.GetAllowedUserIdsForAdminAccess( '+ CAST(@adminUserId AS VARCHAR(10)) +' ) au 
    INNER JOIN 
	    User_Restricted_Devices urd ON au.User_Id = urd.User_Id
    INNER JOIN 
	    Users u on  urd.User_Id = u.User_Id	
    WHERE (u.Is_Archived IS NULL OR u.Is_Archived = 0) '+@whereQuery+
    'GROUP BY 
        u.User_Id, 
        u.User_Name, 
        u.First_Name, 
        u.Last_Name,
	    u.Display_Name,
        u.Email
    UNION ALL
    SELECT 
        u.User_Id AS userId,
        u.User_Name AS userName,
        u.Display_Name AS userFullName,
        u.First_Name AS firstName,
        u.Last_Name AS lastName,
        u.Email AS email,
	    (
            SELECT 
                urd.Device_Id AS deviceId,
                urd.Device_Restriction_Id AS deviceRestrictionId,
                urd.Device_Type AS deviceType,
                urd.User_Agent_String AS userAgent,
                urd.Updated_On AS updatedOn FROM User_Restricted_Devices urd
			    WHERE urd.User_Id = u.User_Id
            FOR JSON PATH
        ) AS restrictedDevices
    FROM
        User_Restricted_Devices urd
    INNER JOIN 
        Users u on  urd.User_Id = u.User_Id 
    WHERE 
        NOT EXISTS (SELECT 1 FROM dbo.GetAllAllowedUserIdsForAdminAccess('+ CAST(@adminUserId AS VARCHAR(10)) +') WHERE User_Id IS NOT NULL) AND
	    (u.Is_Archived IS NULL OR u.Is_Archived = 0) '+@whereQuery+
	    ' GROUP BY 
        u.User_Id, 
        u.User_Name, 
        u.First_Name, 
        u.Last_Name,
	    u.Display_Name,
        u.Email ) AS finalResult';
    SET @countQuery = N'SET @totalCount  = (SELECT COUNT(1) from (' + @query + ') allRestrictedUsers)'

    SET @query += @fetchQuery;
    EXECUTE sp_executesql @countQuery, N'@totalCount int out', @totalCount OUTPUT;
    EXECUTE( @query);

END

GO