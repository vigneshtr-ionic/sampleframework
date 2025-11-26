CREATE OR ALTER TRIGGER [TrgAfterUpdate_Users] ON [dbo].[Users]
FOR UPDATE  
AS  

DECLARE @userLicenseUdfId INT = 0;
-- Get User License Id
SELECT @userLicenseUdfId = JSON_VALUE(Setting_Value, '$.clientDefaults.userLicenseConfig.userLicenceUdfId')
FROM Application_Settings
WHERE Setting_Id = 42;
-- Temp table for saving License of Users getting inactivated
DROP TABLE IF EXISTS #UserLicense;
CREATE TABLE #UserLicense
(
    User_Id INT,
    License NVARCHAR(200)
);
-- Populate with users whose status changed to 2 (inactive)
INSERT INTO #UserLicense (User_Id, License)
SELECT 
    i.User_Id,
    umd.Field_Value AS License
FROM inserted i
INNER JOIN deleted d ON i.User_Id = d.User_Id
LEFT JOIN User_Meta_Data umd 
    ON umd.User_Id = i.User_Id 
    AND umd.Field_Id = @userLicenseUdfId
WHERE i.User_Status = 2
    AND i.User_Status <> d.User_Status;

INSERT INTO Users_Status_Log
(
User_Id,
Old_User_Status,
New_User_Status,
Changed_On,
Updated_On,
License_Field_Value
)
SELECT
i.User_Id,
d.User_Status,
i.User_Status,
GETUTCDATE(),
GETUTCDATE(),
ul.License
FROM inserted i
INNER JOIN deleted d ON i.User_Id = d.User_Id
LEFT JOIN #UserLicense ul ON i.User_Id = ul.User_Id
WHERE i.User_Status <> d.User_Status;

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF (('true' <> @ColumnEncrytpionEnabled) AND (select cast(JSON_VALUE(Setting_Value,'$.maskInActiveUsers') as BIT) from Application_Settings where Setting_Id = 41) = 1)
	BEGIN
		DROP TABLE IF EXISTS #tblUserIds
		CREATE TABLE #tblUserIds
			(
				User_Id INT
			)

		INSERT INTO #tblUserIds
		SELECT
		User_Id
		FROM inserted
		WHERE User_Status = 2

		DECLARE @Query AS NVARCHAR (MAX);
		SET @Query = 'Update
		Users
		SET 
		First_Name = dbo.MaskString(First_Name,''X'', DEFAULT),
		Last_Name = dbo.MaskString(Last_Name,''X'', DEFAULT),
		Email = dbo.MaskString(Email,''X'', DEFAULT),
		Mobile_Number = dbo.MaskString(Mobile_Number,''X'', 1)
		WHERE User_Id IN
			(
				SELECT
				User_Id
				FROM #tblUserIds
			)';
		EXECUTE (@Query);
	END


GO

ALTER TABLE [dbo].[Users] ENABLE TRIGGER [TrgAfterUpdate_Users]
GO