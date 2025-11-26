DECLARE @cntx VARBINARY (50)
SET
    @cntx = CAST('ExcludeTrigger' AS VARBINARY(50))
SET
    CONTEXT_INFO @cntx

IF @isSensitive = 1
BEGIN
    INSERT INTO User_Sensitive_Meta_Data(User_Id, Field_Id, Field_Value, Updated_On)
    SELECT
        User_Id,
        @fieldId,
        '',
        GETUTCDATE()
    FROM Users
END
ELSE
BEGIN
    INSERT INTO User_Meta_Data(User_Id, Field_Id, Field_Value, Updated_On)
    SELECT
        User_Id,
        @fieldId,
        '',
        GETUTCDATE()
    FROM Users
END
SET
    CONTEXT_INFO 0x0;

--RESET the Context