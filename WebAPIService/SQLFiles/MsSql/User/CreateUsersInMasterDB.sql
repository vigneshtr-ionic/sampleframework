DROP TABLE IF EXISTS #UserTemp;
CREATE TABLE #UserTemp (
    UserId INT,
    UserName NVARCHAR(300),
    FirstName NVARCHAR(255),
    LastName NVARCHAR(255),
    Email NVARCHAR(300),
    Password NVARCHAR(1000),
    SaltString NVARCHAR(500),
    DBPointer NVARCHAR(50),
    AuthType INT
);

INSERT INTO #UserTemp (UserId, UserName, FirstName, LastName, Email, Password, SaltString, DBPointer, AuthType)
SELECT 
    UserId,
    UserName,
    FirstName,
    LastName,
    Email,
    Password,
    SaltString,
    DBPointer,
    AuthType
FROM OPENJSON(@usersJson)
WITH (
    UserId INT '$.UserId',
    UserName NVARCHAR(300) '$.UserName',
    FirstName NVARCHAR(255) '$.FirstName',
    LastName NVARCHAR(255) '$.LastName',
    Email NVARCHAR(300) '$.Email',
    Password NVARCHAR(1000) '$.Password',
    SaltString NVARCHAR(500) '$.SaltString',
    DBPointer NVARCHAR(50) '$.DBPointer',
    AuthType INT '$.authType'
);

INSERT INTO User_Collection (User_Id, User_Name, First_Name, Last_Name, Email, Password, Salt_String, DB_Pointer, Auth_Type, Created_On)
SELECT 
    UserId,
    UserName,
    FirstName,
    LastName,
    Email,
    Password,
    SaltString,
    DBPointer,
    AuthType,
    GETUTCDATE()
FROM #UserTemp;
