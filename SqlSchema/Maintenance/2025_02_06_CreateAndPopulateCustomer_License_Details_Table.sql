DECLARE @userLicenseId INT = 0;
DECLARE @userLicenseConfig NVARCHAR(MAX);
DECLARE @lmsUdfValue NVARCHAR(10),@lxpUdfValue NVARCHAR(10),@trialUdfValue NVARCHAR(10),@noLicenseAssignedUdfValue NVARCHAR(10);
DECLARE @lmsUsersCount INT = 0;
DECLARE @lxpUsersCount INT = 0;
DECLARE @trialUsersCount INT = 0;
DECLARE @noLicenseAssignedUsersCount INT = 0;
SET @userLicenseId = (SELECT Field_ID FROM Organisation_Meta_Data_Definitions_Collection WHERE Field_Name = 'User License')
SET @userLicenseConfig = (
SELECT JSON_QUERY(Setting_Value, '$.clientDefaults.userLicenseConfig')
FROM Application_Settings
WHERE Setting_Id = 42)
	
SELECT @lmsUdfValue = VALUE FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
WHERE LOWER([key]) LIKE 'lms%';
SELECT @lxpUdfValue = VALUE FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
WHERE LOWER([key]) LIKE 'lxp%';
SELECT @trialUdfValue = VALUE FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
WHERE LOWER([key]) = 'trial';
SELECT @noLicenseAssignedUdfValue = VALUE FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
WHERE LOWER([key]) = 'no_license_assigned';
SET @lmsUsersCount = (SELECT COUNT(1) FROM User_Meta_Data WHERE Field_Id = @userLicenseId AND Field_Value = @lmsUdfValue)
SET @lxpUsersCount = (SELECT COUNT(1) FROM User_Meta_Data WHERE Field_Id = @userLicenseId AND Field_Value = @lxpUdfValue)
SET @trialUsersCount = (SELECT COUNT(1) FROM User_Meta_Data WHERE Field_Id = @userLicenseId AND Field_Value = @trialUdfValue)
SET @noLicenseAssignedUsersCount = (SELECT COUNT(1) FROM User_Meta_Data WHERE Field_Id = @userLicenseId AND Field_Value = @noLicenseAssignedUdfValue)

IF NOT EXISTS(SELECT * FROM information_schema.tables WHERE table_name = 'Customer_License_Details')
BEGIN
	CREATE TABLE Customer_License_Details (
	License_Type NVARCHAR(100),
	License_Procured INT,
	License_Consumed INT
	);
	INSERT INTO Customer_License_Details values
	('Trial',10,@trialUsersCount),
	('LMS',9999999,@lmsUsersCount),
	('LXP',9999999,@lxpUsersCount),
	('No_License_Assigned',9999999,@noLicenseAssignedUsersCount);
END
ELSE
BEGIN
	UPDATE Customer_License_Details
    SET License_Consumed = 
    CASE 
    WHEN License_Type = 'LMS' THEN @lmsUsersCount
    WHEN License_Type = 'LXP' THEN @lxpUsersCount
    WHEN License_Type = 'Trial' THEN @trialUsersCount
    WHEN License_Type = 'No_License_Assigned' THEN @noLicenseAssignedUsersCount
    END
    WHERE License_Type IN ('LMS','LXP','Trial','No_License_Assigned');
END
GO