DROP TABLE IF EXISTS #UserTemp;
CREATE TABLE #UserTemp (
    UserId INT,
    FirstName NVARCHAR(255),
    LastName NVARCHAR(255),
    Email NVARCHAR(300),
    Password NVARCHAR(1000),
    SaltString NVARCHAR(500),
    DBPointer NVARCHAR(50)
);

INSERT INTO #UserTemp (UserId, FirstName, LastName, Email, Password, SaltString, DBPointer)
SELECT 
    UserId,
    FirstName,
    LastName,
    Email,
    Password,
    SaltString,
    DBPointer
FROM OPENJSON(@usersJson)
WITH (
    UserId INT '$.UserId',
    FirstName NVARCHAR(255) '$.FirstName',
    LastName NVARCHAR(255) '$.LastName',
    Email NVARCHAR(300) '$.Email',
    Password NVARCHAR(1000) '$.Password',
    SaltString NVARCHAR(500) '$.SaltString',
    DBPointer NVARCHAR(50) '$.DBPointer'
);

UPDATE uc
SET 
    First_Name = ut.FirstName,
    Last_Name = ut.LastName,
    Email = CASE 
               WHEN ut.Email IS NULL OR ut.Email = '' THEN uc.Email 
               ELSE ut.Email 
            END,
    Password = CASE 
                  WHEN ut.Password IS NOT NULL AND ut.Password != '' THEN ut.Password 
                  ELSE uc.Password 
               END,
    Salt_String = CASE 
                     WHEN ut.SaltString IS NOT NULL AND ut.SaltString != '' THEN ut.SaltString 
                     ELSE uc.Salt_String 
                  END
FROM User_Collection uc
JOIN #UserTemp ut
    ON uc.User_Id = ut.UserId 
    AND uc.DB_Pointer = ut.DBPointer;

