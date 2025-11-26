WITH cteVariables AS (
    SELECT 
		6 AS CONTENT_PROVIDER_PERMISSIONS_CONTEXT_TYPE
)
SELECT 
    CASE 
        WHEN EXISTS (
            SELECT 1
            FROM Content_Provider_Permissions CP
            JOIN Entity_User_Defined_Field_Associations EUD ON CP.Rule_Id = EUD.Context_Id
			JOIN cteVariables ON 1=1
            WHERE 
                EUD.Context_Type = variables.CONTENT_PROVIDER_PERMISSIONS_CONTEXT_TYPE
                AND EUD.Field_Id = @fieldId
                AND (
                    @listItemId IS NULL
                    OR EUD.List_Item_Id = @listItemId
                )
        ) THEN TRUE
        ELSE FALSE
    END AS isExists;