IF COL_LENGTH('Journey_Modules', 'Added_On') IS NULL
BEGIN
	ALTER TABLE Journey_Modules 
    ADD Added_On DATETIME NULL
END

IF COL_LENGTH('Journey_Modules_DELETED', 'Added_On') IS NULL
BEGIN
	ALTER TABLE Journey_Modules_DELETED 
    ADD Added_On DATETIME NULL
END
GO

UPDATE Journey_Modules
SET Added_On = 
    (
        SELECT TOP 1 Updated_On
        FROM Journey_Users
        WHERE Journey_Id = Journey_Modules.Journey_Id
        ORDER BY Updated_On ASC
    )
WHERE Added_On IS NULL
    AND EXISTS 
        (
            SELECT TOP 1 *
            FROM Journey_Users
            WHERE Journey_Id = Journey_Modules.Journey_Id
        )

GO