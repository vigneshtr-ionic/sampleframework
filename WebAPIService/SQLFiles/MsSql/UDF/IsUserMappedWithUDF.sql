DECLARE @isListItemUsed BIT = 0 
IF EXISTS(
    SELECT
        1
    FROM
        User_Meta_Data
    WHERE
        Field_Id = @fieldId
        AND Field_Value = @fieldValue
) BEGIN
SET
    @isListItemUsed = 1
END
SELECT
    @isListItemUsed