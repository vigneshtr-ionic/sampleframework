SELECT 
    Field_Name AS fieldName, 
    List_Item_Value AS fieldValue 
FROM 
    Admin_User_Data_Access_Restrictions
INNER JOIN 
    Organisation_Meta_Data_Definitions ON Organisation_Meta_Data_Definitions.Field_ID = Admin_User_Data_Access_Restrictions.Field_Id 
                                        AND Admin_User_Id = @adminUserId
INNER JOIN 
    User_Defined_Fields_List_Master ON User_Defined_Fields_List_Master.List_Item_Id = Admin_User_Data_Access_Restrictions.List_Item_Id;