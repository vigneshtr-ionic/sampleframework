IF NOT EXISTS(Select User_Role_Permission_Id From Constants_Role_Permissions where User_Role_Permission_Id in (33,34,35,36,37))
BEGIN
    SET IDENTITY_INSERT Constants_Role_Permissions ON
    Insert Into Constants_Role_Permissions(User_Role_Permission_Id,User_Role_Permission_Name, User_Role_Permission_Segment,User_Role_Permission_Level,User_Role_Permission_Context_Id,Locale_Settings) 
    Values 
    (
        33,
        'Create a Standard {term_journey_1}',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    ), 
    (
        34,
        'Configure and Sequence',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    ),
    (
        35,
        'Manage {term_learner_n}',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    ),
    (
        36,
        'View or Download Analytics',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    ),
    (
        37,
        'Delete',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    )

    SET IDENTITY_INSERT Constants_Role_Permissions OFF

END
GO

Drop Table if exists #tblTrainers
Drop Table if exists #tblSubAdmins
Drop Table if exists #tblSuperAdmins

Create Table #tblTrainers (UserId INT)
Create Table #tblSubAdmins (UserId INT)
Create Table #tblSuperAdmins (UserId INT)

Insert Into #tblTrainers
Select User_Id From users Where user_Contexts = '[1]' or User_Contexts = '[1,2]'

Insert Into #tblSuperAdmins
Select User_Id from users 
LEFT JOIN Admin_User_Data_Access_Restrictions on Users.User_Id = Admin_User_Data_Access_Restrictions.Admin_User_Id
Where user_Contexts LIKE '%3%' AND User_Contexts LIKE '%1%' AND Admin_User_Data_Access_Restrictions.Admin_User_Id IS NULL
Order by user_Id

Insert Into #tblSubAdmins
Select User_Id From Users
Inner Join Admin_User_Data_Access_Restrictions on Users.User_Id = Admin_User_Data_Access_Restrictions.Admin_User_Id
Where user_Contexts LIKE '%3%' AND User_Contexts LIKE '%1%'

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,33,GETUTCDATE() from #tblTrainers where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 33)
union all
Select UserId,33,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 33)
union all
Select UserId,33,GETUTCDATE() from #tblSubAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 33)

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,34,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 34)

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,35,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 35)
union all
Select UserId,35,GETUTCDATE() from #tblSubAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 35)

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,36,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 36)
union all
Select UserId,36,GETUTCDATE() from #tblSubAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 36)

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,37,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 37)
GO
