
IF (SELECT IndexProperty(Object_Id('Journey_Users'), 'idx_Journey_Users', 'IndexId')) IS NULL
BEGIN

    BEGIN TRAN [Trans1];

    BEGIN TRY

        WITH CTE AS 
        (
            SELECT *, ROW_NUMBER() OVER (PARTITION BY Journey_Id, user_Id ORDER BY user_Id) as rankNo 
            FROM Journey_Users
        )
        DELETE FROM CTE
        WHERE rankNo > 1;

        CREATE UNIQUE INDEX idx_Journey_Users
        ON Journey_Users (journey_Id, User_Id);

        COMMIT TRANSACTION [Trans1]

        PRINT('Journey_Users table index created')
    
    END TRY

    BEGIN CATCH
        ROLLBACK TRANSACTION [Trans1]
        PRINT('Journey_Users table index creation failed')
    END CATCH

END
GO

IF (SELECT IndexProperty(Object_Id('Journey_Skills_Plan'), 'idx_Journey_Skills_Plan', 'IndexId')) IS NULL
BEGIN

    BEGIN TRAN [Trans2];

    BEGIN TRY

        WITH CTE1 AS 
        (
            SELECT *, ROW_NUMBER() OVER (PARTITION BY Journey_Id, Skill_Id ORDER BY Skill_Id) as rankNo 
            FROM Journey_Skills_Plan
        )
        DELETE FROM CTE1
        WHERE rankNo > 1;

        CREATE UNIQUE INDEX idx_Journey_Skills_Plan
        ON Journey_Skills_Plan (journey_Id, Skill_Id);

        COMMIT TRANSACTION [Trans2]

        PRINT('Journey_Skills_Plan table index created')
    END TRY

    BEGIN CATCH
        ROLLBACK TRANSACTION [Trans2]
        PRINT('Journey_Skills_Plan table index creation failed')
    END CATCH

END
GO

IF (SELECT IndexProperty(Object_Id('Journey_Skill_Enrollments'), 'idx_Journey_Skill_Enrollments', 'IndexId')) IS NULL
BEGIN

    BEGIN TRAN [Trans3];

    BEGIN TRY
        WITH CTE2 AS 
        (
            SELECT *, ROW_NUMBER() OVER (PARTITION BY Journey_Id, User_Id, Skill_Id ORDER BY User_Id, Skill_Id) as rankNo 
            FROM Journey_Skill_Enrollments
        )
        DELETE FROM CTE2
        WHERE rankNo > 1;

        CREATE UNIQUE INDEX idx_Journey_Skill_Enrollments
        ON Journey_Skill_Enrollments (journey_Id, user_Id, Skill_Id);

        COMMIT TRANSACTION [Trans3]

        PRINT('Journey_Skill_Enrollments table index created')
    END TRY

    BEGIN CATCH
        ROLLBACK TRANSACTION [Trans3]
        PRINT('Journey_Skill_Enrollments table index creation failed')
    END CATCH

END
GO

IF (SELECT IndexProperty(Object_Id('Journey_Mandatory_Learning'), 'idx_Journey_Mandatory_Learning', 'IndexId')) IS NULL
BEGIN

    BEGIN TRAN [Trans4];
    
    BEGIN TRY

        CREATE UNIQUE INDEX idx_Journey_Mandatory_Learning
        ON Journey_Mandatory_Learning (Journey_id, Learning_Item_Type, Learning_Item_Id, Skill_Id, Mandatory_Item_id);

        COMMIT TRANSACTION [Trans4]

        PRINT('Journey_Mandatory_Learning table index created')

    END TRY

    BEGIN CATCH
        ROLLBACK TRANSACTION [Trans4]
        PRINT('Journey_Mandatory_Learning table index creation failed')
    END CATCH

END
GO