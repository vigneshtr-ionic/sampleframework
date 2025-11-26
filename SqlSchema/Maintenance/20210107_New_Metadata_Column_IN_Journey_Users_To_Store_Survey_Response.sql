IF COL_LENGTH('Journey_Users', 'Journey_User_Meta') IS NULL
BEGIN
Alter Table Journey_Users
Add Journey_User_Meta VARCHAR(MAX);
END
GO

IF COL_LENGTH('Journey_Users_DELETED', 'Journey_User_Meta') IS NULL
BEGIN
Alter Table Journey_Users_DELETED
Add Journey_User_Meta VARCHAR(MAX);
END
GO