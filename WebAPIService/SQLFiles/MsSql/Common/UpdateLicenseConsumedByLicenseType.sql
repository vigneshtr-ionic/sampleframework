BEGIN TRANSACTION;

UPDATE cld
SET License_Consumed =
    CASE 
        WHEN License_Type = @licenseToIncrement THEN License_Consumed + 1
        WHEN License_Type = @licenseToDecrement THEN License_Consumed - 1
    END
FROM Customer_License_Details cld
WITH (ROWLOCK, UPDLOCK, HOLDLOCK)
WHERE License_Type IN (@licenseToIncrement, @licenseToDecrement);

COMMIT TRANSACTION;