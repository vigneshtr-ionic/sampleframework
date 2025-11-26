DECLARE @CONTENT_PROVIDER_PERMISSIONS_CONTEXT_TYPE INT = 6;
DECLARE @isExists BIT = 0

IF EXISTS(
    SELECT
        Top 1 1
    FROM
        Content_Provider_Permissions CP
        INNER JOIN Entity_User_Defined_Field_Associations EUD ON CP.Rule_Id = EUD.Context_Id
    WHERE
        EUD.Context_Type = @CONTENT_PROVIDER_PERMISSIONS_CONTEXT_TYPE
        AND EUD.Field_Id = @fieldId
        AND (
            @listItemId IS NULL
            OR EUD.List_Item_Id = @listItemId
        )
) BEGIN
SET
    @isExists = 1
END

SELECT
    @isExists