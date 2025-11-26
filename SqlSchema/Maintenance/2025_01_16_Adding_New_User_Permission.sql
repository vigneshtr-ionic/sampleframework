BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                   WHERE User_Role_Permission_Id in (149,150,151))
    BEGIN
    SET IDENTITY_INSERT Constants_Role_Permissions ON

        INSERT INTO Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            149,
            '{term_administrator_1} Access',
            'Corporate',
            'Product',
            3
        ),
		(
            150,
            '{term_skillmaster_1} Access',
            'Corporate',
            'Product',
            3
        ),
		(
            151,
            '{term_learner_1} Access',
            'Corporate',
            'Product',
            3
        )

    SET IDENTITY_INSERT Constants_Role_Permissions OFF
   END
END
GO