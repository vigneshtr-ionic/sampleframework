SELECT 
    Field_Name AS fieldName, 
    List_Item_Value AS fieldValue 
FROM 
    Admin_User_Data_Access_Restrictions AS audar
INNER JOIN 
    Organisation_Meta_Data_Definitions AS omdd ON omdd.Field_ID = audar.Field_Id 
                                                AND audar.Admin_User_Id = @adminUserId
INNER JOIN 
    User_Defined_Fields_List_Master AS udflm ON udflm.List_Item_Id = audar.List_Item_Id;