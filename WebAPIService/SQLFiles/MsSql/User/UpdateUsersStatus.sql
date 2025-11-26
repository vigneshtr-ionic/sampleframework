-------------------------------------------------------------
-- 1. Load license configuration
-------------------------------------------------------------
DECLARE @SYSTEM_CONFIGURATION INT = 42;
DECLARE @userLicenseConfig NVARCHAR(MAX);

SELECT @userLicenseConfig = JSON_QUERY(Setting_Value, '$.clientDefaults.userLicenseConfig')
FROM Application_Settings
WHERE Setting_Id = @SYSTEM_CONFIGURATION;

IF @userLicenseConfig IS NULL
BEGIN
    RAISERROR('userLicenseConfig not found in Application_Settings.', 16, 1);
    RETURN;
END;

DECLARE 
    @userLicenceUdfId INT,
    @lmsUdfValue NVARCHAR(100),
    @lxpUdfValue NVARCHAR(100),
    @trialUdfValue NVARCHAR(100),
    @noLicenseValue NVARCHAR(100);

SET @userLicenceUdfId = CAST(JSON_VALUE(@userLicenseConfig, '$.userLicenceUdfId') AS INT);

SELECT @lmsUdfValue = value 
FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues') WHERE LOWER([key]) LIKE 'lms%';
SELECT @lxpUdfValue = value 
FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues') WHERE LOWER([key]) LIKE 'lxp%';
SELECT @trialUdfValue = value 
FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues') WHERE LOWER([key]) = 'trial';
SELECT @noLicenseValue = value 
FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues') WHERE LOWER([key]) LIKE 'no_license_assigned%';

-------------------------------------------------------------
-- 2. Prepare user list
-------------------------------------------------------------
DECLARE @tblUserIds TABLE ( userId INT PRIMARY KEY );

INSERT INTO @tblUserIds (userId)
SELECT TRY_CAST(value AS INT)
FROM STRING_SPLIT(@userIds, ',')
WHERE TRY_CAST(value AS INT) IS NOT NULL;
-------------------------------------------------------------
-- 3. Transaction for update
-------------------------------------------------------------
BEGIN TRY
    BEGIN TRANSACTION;

    ---------------------------------------------------------
    -- CASE 1: Deactivation (userStatus = 2)
    ---------------------------------------------------------
    IF @userStatus = 2
    BEGIN
        -----------------------------------------------------
        -- Step 1: Update Users table first
        -----------------------------------------------------
        UPDATE u
        SET u.User_Status = 2,
            u.Updated_On = GETDATE()
        FROM Users u
        JOIN @tblUserIds t ON u.User_Id = t.userId;
		print 'status 2 uodated' 
        -----------------------------------------------------
        -- Step 2: Count existing licenses before updating User_Meta_Data
        -----------------------------------------------------
        DROP TABLE IF EXISTS #licenseCount;
        SELECT umd.Field_Value, COUNT(*) AS userCount
        INTO #licenseCount
        FROM User_Meta_Data umd
        JOIN @tblUserIds t ON umd.User_Id = t.userId
        WHERE umd.Field_Id = @userLicenceUdfId
        GROUP BY umd.Field_Value;

        -----------------------------------------------------
        -- Step 3: Update User_Meta_Data to No License
        -----------------------------------------------------
        UPDATE umd
        SET Field_Value = @noLicenseValue
        FROM User_Meta_Data umd
        JOIN @tblUserIds t ON umd.User_Id = t.userId
        WHERE umd.Field_Id = @userLicenceUdfId;

        -----------------------------------------------------
        -- Step 4: Calculate counts to decrement
        -----------------------------------------------------
        DECLARE 
            @lmsDeactivated INT = 0,
            @lxpDeactivated INT = 0,
            @trialDeactivated INT = 0;

        SELECT 
            @lmsDeactivated = ISNULL(SUM(CASE WHEN Field_Value = @lmsUdfValue THEN userCount ELSE 0 END), 0),
            @lxpDeactivated = ISNULL(SUM(CASE WHEN Field_Value = @lxpUdfValue THEN userCount ELSE 0 END), 0),
            @trialDeactivated = ISNULL(SUM(CASE WHEN Field_Value = @trialUdfValue THEN userCount ELSE 0 END), 0)
        FROM #licenseCount;

        -----------------------------------------------------
        -- Step 5: Update Customer_License_Details
        -----------------------------------------------------
        UPDATE cld
        SET License_Consumed = License_Consumed - 
            CASE 
                WHEN cld.License_Type = 'LMS' THEN @lmsDeactivated
                WHEN cld.License_Type = 'LXP' THEN @lxpDeactivated
                WHEN cld.License_Type = 'Trial' THEN @trialDeactivated
                ELSE 0
            END
        FROM Customer_License_Details cld
        WITH (ROWLOCK, UPDLOCK, HOLDLOCK)
        WHERE cld.License_Type IN ('LMS','LXP','Trial');
    END;

    ---------------------------------------------------------
    -- CASE 2: Reactivation (userStatus = 1)
    ---------------------------------------------------------
    IF @userStatus = 1
    BEGIN
        -----------------------------------------------------
        -- Step 1: Get available licenses
        -----------------------------------------------------
        DECLARE 
            @lmsAvailable INT,
            @lxpAvailable INT,
            @trialAvailable INT;

        SELECT 
            @lmsAvailable = ISNULL(SUM(CASE WHEN License_Type='LMS' THEN License_Procured - License_Consumed END), 0),
            @lxpAvailable = ISNULL(SUM(CASE WHEN License_Type='LXP' THEN License_Procured - License_Consumed END), 0),
            @trialAvailable = ISNULL(SUM(CASE WHEN License_Type='Trial' THEN License_Procured - License_Consumed END), 0)
        FROM Customer_License_Details;

        -----------------------------------------------------
        -- Step 2: Fetch previous licenses from Users_Status_Log
        -----------------------------------------------------
        DROP TABLE IF EXISTS #userPrevLicense;
        CREATE TABLE #userPrevLicense (
            User_Id INT PRIMARY KEY,
            PrevLicense NVARCHAR(100),
            PrevChangedOn DATETIME2
        );

        INSERT INTO #userPrevLicense (User_Id, PrevLicense, PrevChangedOn)
        SELECT User_Id, 
        ISNULL(License_Field_Value, @lmsUdfValue), -- fallback if License_Field_Value is null
        Changed_On
        FROM (
            SELECT 
                usl.User_Id,
                usl.License_Field_Value,
                usl.Changed_On,
                ROW_NUMBER() OVER (
                    PARTITION BY usl.User_Id 
                    ORDER BY usl.Changed_On DESC
                ) AS rn
            FROM Users_Status_Log usl
            INNER JOIN @tblUserIds t 
            ON t.userId = usl.User_Id
            INNER JOIN Users u 
            ON u.User_Id = usl.User_Id AND u.User_Status = 2              --only include currently inactive users
            WHERE usl.New_User_Status = 2
        ) AS ranked
        WHERE ranked.rn = 1;

        -----------------------------------------------------
        -- Step 3: Rank users to handle license availability
        -----------------------------------------------------
        DROP TABLE iF EXISTS #RankedUsers;
        SELECT 
            upl.User_Id,
            upl.PrevLicense,
            ROW_NUMBER() OVER (
                PARTITION BY upl.PrevLicense 
                ORDER BY upl.PrevChangedOn ASC, upl.User_Id ASC
            ) AS rn
        INTO #RankedUsers
        FROM #userPrevLicense upl;

        -----------------------------------------------------
        -- Step 4: Assign licenses based on availability
        -----------------------------------------------------
        DROP TABLE iF EXISTS #FinalAssignment;
        CREATE TABLE #FinalAssignment (
            User_Id INT PRIMARY KEY,
            PrevLicense NVARCHAR(100),
            AssignedLicense NVARCHAR(100)
        );

        INSERT INTO #FinalAssignment (User_Id, PrevLicense, AssignedLicense)
        SELECT
            r.User_Id,
            r.PrevLicense,
            CASE
                WHEN r.PrevLicense = @lmsUdfValue AND r.rn <= @lmsAvailable THEN @lmsUdfValue
                WHEN r.PrevLicense = @lxpUdfValue AND r.rn <= @lxpAvailable THEN @lxpUdfValue
                WHEN r.PrevLicense = @trialUdfValue AND r.rn <= @trialAvailable THEN @trialUdfValue
                ELSE @noLicenseValue
            END AS AssignedLicense
        FROM #RankedUsers r;

        -----------------------------------------------------
        -- Step 5: Update User_Meta_Data with assigned licenses
        -----------------------------------------------------
        UPDATE umd
        SET Field_Value = fa.AssignedLicense
        FROM User_Meta_Data umd
        JOIN #FinalAssignment fa ON umd.User_Id = fa.User_Id
        WHERE umd.Field_Id = @userLicenceUdfId;

        -----------------------------------------------------
        -- Step 6: Calculate assigned counts
        -----------------------------------------------------
        DECLARE 
            @lmsAssigned INT = 0,
            @lxpAssigned INT = 0,
            @trialAssigned INT = 0,
            @noLicenseReleased INT = 0;

        SELECT 
            @lmsAssigned = SUM(CASE WHEN AssignedLicense = @lmsUdfValue THEN 1 ELSE 0 END),
            @lxpAssigned = SUM(CASE WHEN AssignedLicense = @lxpUdfValue THEN 1 ELSE 0 END),
            @trialAssigned = SUM(CASE WHEN AssignedLicense = @trialUdfValue THEN 1 ELSE 0 END)
        FROM #FinalAssignment;
        SET @noLicenseReleased = ((SELECT count(1) from #FinalAssignment) - (SELECT count(1) from #FinalAssignment where PrevLicense=@noLicenseValue and AssignedLicense=@noLicenseValue));

        -----------------------------------------------------
        -- Step 7: Update Customer_License_Details
        -----------------------------------------------------
        UPDATE cld
        SET License_Consumed = License_Consumed + 
            CASE 
                WHEN cld.License_Type = 'LMS' THEN @lmsAssigned
                WHEN cld.License_Type = 'LXP' THEN @lxpAssigned
                WHEN cld.License_Type = 'Trial' THEN @trialAssigned
                ELSE 0
            END
        FROM Customer_License_Details cld
        WITH (ROWLOCK, UPDLOCK, HOLDLOCK)
        WHERE cld.License_Type IN ('LMS','LXP','Trial');

        -----------------------------------------------------
        -- Step 8: Update Users table
        -----------------------------------------------------
        UPDATE u
        SET u.User_Status = 1,
            u.Updated_On = GETDATE()
        FROM Users u
        JOIN @tblUserIds t ON u.User_Id = t.userId;

        -----------------------------------------------------
        -- Step 9: Optional output for verification
        -----------------------------------------------------
        SELECT User_Id, PrevLicense, AssignedLicense
        FROM #FinalAssignment
        ORDER BY AssignedLicense DESC, User_Id;
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
    RAISERROR('User status update failed: %s', 16, 1, @ErrMsg);
END CATCH;
