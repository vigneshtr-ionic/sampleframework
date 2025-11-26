BEGIN TRY
    BEGIN TRANSACTION;
    
    -- Create temp table for duplicates to keep
    CREATE TABLE #DuplicatesToKeep (
        Field_ID INT,
        List_Item_Value NVARCHAR(MAX),
        List_Item_Id_To_Keep INT
    );
    
    -- Identify the lowest List_Item_Id for each duplicate set
    INSERT INTO #DuplicatesToKeep
    SELECT 
        Field_ID,
        List_Item_Value,
        MIN(List_Item_Id) AS List_Item_Id_To_Keep
    FROM User_Defined_Fields_List_Master
    GROUP BY Field_ID, List_Item_Value
    HAVING COUNT(*) > 1;
    
    -- Create mapping table that includes Field_ID
    CREATE TABLE #IdMapping (
        Field_ID INT,
        Old_List_Item_Id INT,
        New_List_Item_Id INT
    );
    
    -- Populate the mapping table with Field_ID context
    INSERT INTO #IdMapping
    SELECT 
        udflm.Field_ID,
        udflm.List_Item_Id AS Old_List_Item_Id,
        dtk.List_Item_Id_To_Keep AS New_List_Item_Id
    FROM User_Defined_Fields_List_Master udflm
    JOIN #DuplicatesToKeep dtk 
        ON udflm.Field_ID = dtk.Field_ID 
        AND udflm.List_Item_Value = dtk.List_Item_Value
    WHERE udflm.List_Item_Id <> dtk.List_Item_Id_To_Keep;
       
    -- Update references in User_Meta_Data with Field_ID context
    UPDATE umd
    SET umd.Field_Value = CAST(im.New_List_Item_Id AS INT)
    FROM User_Meta_Data umd
    JOIN #IdMapping im 
        ON TRY_CAST(umd.Field_Value AS INT) = im.Old_List_Item_Id
        AND umd.Field_ID = im.Field_ID;
    
    -- Delete duplicate records in User_Defined_Fields_List_Master
    DELETE udflm
    FROM User_Defined_Fields_List_Master udflm
    JOIN #IdMapping im 
        ON udflm.List_Item_Id = im.Old_List_Item_Id
        AND udflm.Field_ID = im.Field_ID;

	PRINT 'Duplicate cleanup completed successfully.';
    
    -- Remove existing index on Field_ID, List_Item_Value
    DROP INDEX NclIndx_User_Defined_Fields_List_Master_List_Item_Value_Field_Id 
	ON User_Defined_Fields_List_Master;

    -- Create new index with unique constraint on Field_ID, List_Item_Value
	CREATE UNIQUE NONCLUSTERED INDEX NclIndx_User_Defined_Fields_List_Master_List_Item_Value_Field_Id
	ON User_Defined_Fields_List_Master(Field_ID, List_Item_Value);
	PRINT 'Unique constraint added successfully.';
    
    -- Clean up temp tables
    DROP TABLE #DuplicatesToKeep;
    DROP TABLE #IdMapping;
    
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    
    PRINT 'Error occurred: ' + ERROR_MESSAGE();
    THROW;
END CATCH;
GO;
