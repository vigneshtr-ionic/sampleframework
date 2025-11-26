DECLARE 
    @userLicenseUdfId INT = 0,
    @insertedLMSListItemId INT,
    @insertedLXPListItemId INT,
    @insertedTrialListItemId INT,
    @insertedNoLicenseListItemId INT,
    @userLicenseConfig NVARCHAR(MAX),
    @startTime DATETIME,
    @endTime DATETIME,
    @logMsg NVARCHAR(4000);

-- Table variable for list item inserts
DECLARE @ListItemIds TABLE (List_Item_Id INT, List_Item_Value NVARCHAR(50));

-- Table variable for capturing Field_ID insert
DECLARE @TempField TABLE (Field_ID INT);

BEGIN TRANSACTION;
BEGIN TRY
    -- Start time logging
    SET @startTime = GETDATE();
    SET @logMsg = '--- Process Started at ' + CONVERT(NVARCHAR, @startTime, 121) + ' ---';
    ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

	-- Get current config
    SELECT @userLicenseConfig = JSON_QUERY(Setting_Value, '$.clientDefaults.userLicenseConfig')
    FROM Application_Settings
    WHERE Setting_Id = 42;

	SET @userLicenseUdfId = CAST(JSON_VALUE(@userLicenseConfig, '$.userLicenceUdfId') AS INT);

    -- Check if UDF exists
    IF (@userLicenseUdfId IS NOT NULL AND EXISTS (SELECT 1 FROM Organisation_Meta_Data_Definitions_Collection WHERE Field_Name = 'User License' OR Field_Name = 'User Licence'))
    BEGIN
        -- Extract existing values
        DECLARE @lmsUdfValue NVARCHAR(10), @lxpUdfValue NVARCHAR(10), @trialUdfValue NVARCHAR(10),@noLicenseAssignedUdfValue NVARCHAR(10);

		SELECT @lmsUdfValue = value
        FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
        WHERE LOWER([key]) LIKE 'lms%';

        SELECT @lxpUdfValue = value
        FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
        WHERE LOWER([key]) LIKE 'lxp%';

		-- Insert Trial if not exists
		IF NOT EXISTS (
			SELECT 1 FROM User_Defined_Fields_List_Master 
			WHERE Field_Id = @userLicenseUdfId AND List_Item_Value = 'Trial'
		)
		BEGIN
			INSERT INTO User_Defined_Fields_List_Master (Field_Id, List_Item_Value)
			OUTPUT INSERTED.List_Item_Id, INSERTED.List_Item_Value INTO @ListItemIds
			VALUES (@userLicenseUdfId, 'Trial');
		END
		ELSE
		BEGIN
			INSERT INTO @ListItemIds 
			SELECT List_Item_Id, List_Item_Value 
			FROM User_Defined_Fields_List_Master 
			WHERE Field_Id = @userLicenseUdfId AND List_Item_Value = 'Trial';
		END

		-- Insert No_License_Assigned if not exists
		IF NOT EXISTS (
			SELECT 1 FROM User_Defined_Fields_List_Master 
			WHERE Field_Id = @userLicenseUdfId AND List_Item_Value = 'No_License_Assigned'
		)
		BEGIN
			INSERT INTO User_Defined_Fields_List_Master (Field_Id, List_Item_Value)
			OUTPUT INSERTED.List_Item_Id, INSERTED.List_Item_Value INTO @ListItemIds
			VALUES (@userLicenseUdfId, 'No_License_Assigned');
		END
		ELSE
		BEGIN
			INSERT INTO @ListItemIds 
			SELECT List_Item_Id, List_Item_Value 
			FROM User_Defined_Fields_List_Master 
			WHERE Field_Id = @userLicenseUdfId AND List_Item_Value = 'No_License_Assigned';
		END


        -- Update List_Master items
        UPDATE User_Defined_Fields_List_Master
        SET List_Item_Condition = CASE
            WHEN List_Item_Id = @lmsUdfValue THEN '{"licenseType":"LMS"}'
            WHEN List_Item_Id = @lxpUdfValue THEN '{"licenseType":"LXP"}'
            ELSE List_Item_Condition
        END
        WHERE Field_Id = @userLicenseUdfId;

        SET @logMsg = 'List_Master updated';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        SELECT @trialUdfValue = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'Trial';
        SELECT @noLicenseAssignedUdfValue = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'No_License_Assigned';

        SET @logMsg = 'Inserted Trial & No_License_Assigned List_Items';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Update Application_Settings JSON
        UPDATE Application_Settings
        SET Setting_Value = JSON_MODIFY(
            JSON_MODIFY(Setting_Value, '$.clientDefaults.userLicenseConfig.userLicenceUdfValues.Trial', CAST(@trialUdfValue AS NVARCHAR(10))),
            '$.clientDefaults.userLicenseConfig.userLicenceUdfValues.No_License_Assigned', CAST(@noLicenseAssignedUdfValue AS NVARCHAR(10))
        )
        WHERE Setting_Id = 42;

        SET @logMsg = 'Application Settings JSON updated';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Batch update inactive users
        DECLARE @BatchSize INT = 5000;
        DECLARE @RowsAffected INT = 1;

        WHILE @RowsAffected > 0
        BEGIN
            UPDATE TOP(@BatchSize) umd
            SET umd.Field_Value = CAST(@noLicenseAssignedUdfValue AS NVARCHAR(150))
            FROM User_Meta_Data umd
            INNER JOIN Users u ON umd.User_Id = u.User_Id
            WHERE u.User_Status = 2 AND umd.Field_Id = @userLicenseUdfId
			and umd.Field_Value <> CAST(@noLicenseAssignedUdfValue AS NVARCHAR(150));

            SET @RowsAffected = @@ROWCOUNT;
            SET @logMsg = FORMATMESSAGE('Batch of %d inactive users updated', @RowsAffected);
            ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
        END

		--Update Users with empty License
		UPDATE User_Meta_Data
		SET Field_Value = @lmsUdfValue
		WHERE Field_Id = @userLicenseUdfId AND Field_Value = ''
    END
    ELSE
    BEGIN
        -- Create UDF
        INSERT INTO Organisation_Meta_Data_Definitions_Collection(Field_Name, Field_Type, Is_Mandatory, Is_System_Defined)
        OUTPUT INSERTED.Field_ID INTO @TempField
        VALUES ('User License', 'List', 1, 1);

        SELECT @userLicenseUdfId = Field_ID FROM @TempField;

        SET @logMsg = FORMATMESSAGE('User License UDF created: %d', @userLicenseUdfId);
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Batch insert license types
        INSERT INTO User_Defined_Fields_List_Master (Field_Id, List_Item_Value, List_Item_Condition)
        OUTPUT INSERTED.List_Item_Id, INSERTED.List_Item_Value INTO @ListItemIds
        VALUES
            (@userLicenseUdfId, 'LMS', '{"licenseType":"LMS"}'),
            (@userLicenseUdfId, 'LXP', '{"licenseType":"LXP"}'),
            (@userLicenseUdfId, 'Trial', NULL),
            (@userLicenseUdfId, 'No_License_Assigned', NULL);

        SELECT @insertedLMSListItemId = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'LMS';
        SELECT @insertedLXPListItemId = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'LXP';
        SELECT @insertedTrialListItemId = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'Trial';
        SELECT @insertedNoLicenseListItemId = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'No_License_Assigned';

        SET @logMsg = FORMATMESSAGE('List_Items created: LMS=%d, LXP=%d, Trial=%d, No=%d', 
                                     @insertedLMSListItemId, @insertedLXPListItemId, @insertedTrialListItemId, @insertedNoLicenseListItemId);
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Update Application_Settings JSON
        SET @userLicenseConfig = FORMATMESSAGE(
            '{"userLicenceUdfId":%d,"userLicenceUdfValues": { "LMS": "%d","LXP": "%d","Trial":"%d","No_License_Assigned":"%d"}}',
            @userLicenseUdfId, @insertedLMSListItemId, @insertedLXPListItemId, @insertedTrialListItemId, @insertedNoLicenseListItemId
        );

        UPDATE Application_Settings
        SET Setting_Value = JSON_MODIFY(Setting_Value, '$.clientDefaults.userLicenseConfig', JSON_QUERY(@userLicenseConfig))
        WHERE Setting_Id = 42;

        SET @logMsg = 'Application Settings JSON created';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Batch insert user metadata
        DECLARE @UserBatchSize INT = 5000;
        DECLARE @Processed INT = 1;

        WHILE @Processed > 0
        BEGIN
            INSERT INTO User_Meta_Data (User_Id, Field_Id, Field_Value, Updated_On)
            SELECT TOP (@UserBatchSize) u.User_Id, @userLicenseUdfId,
                   CASE WHEN u.User_Status = 2 THEN CAST(@insertedNoLicenseListItemId AS NVARCHAR(150))
                        ELSE CAST(@insertedLMSListItemId AS NVARCHAR(150))
                   END, GETDATE()
            FROM Users u
            WHERE NOT EXISTS (
                SELECT 1 FROM User_Meta_Data umd
                WHERE umd.User_Id = u.User_Id AND umd.Field_Id = @userLicenseUdfId
            )
			ORDER BY u.User_Id;

            SET @Processed = @@ROWCOUNT;
            SET @logMsg = FORMATMESSAGE('Batch of %d users metadata inserted', @Processed);
            ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
        END
    END

    COMMIT TRANSACTION;

    -- End time logging
    SET @endTime = GETDATE();
    SET @logMsg = FORMATMESSAGE('--- Process Completed at %s, Duration: %d seconds ---', 
                                CONVERT(NVARCHAR, @endTime, 121), DATEDIFF(SECOND, @startTime, @endTime));
    ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    DECLARE @errMsg NVARCHAR(4000) = ERROR_MESSAGE();
    ;RAISERROR('%s', 16, 1, @errMsg) WITH NOWAIT;
END CATCH;
GO;