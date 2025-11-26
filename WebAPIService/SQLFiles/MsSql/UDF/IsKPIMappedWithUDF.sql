DECLARE @isExists BIT = 0 
IF EXISTS(
    SELECT
        1
    FROM
        KPI_Cohorts_UDF_Mapping
    WHERE
        Field_Id = @fieldId
        AND (
            @listItemId IS NULL
            OR List_Item_Id = @listItemId
        )
) BEGIN
SET
    @isExists = 1
END
SELECT
    @isExists