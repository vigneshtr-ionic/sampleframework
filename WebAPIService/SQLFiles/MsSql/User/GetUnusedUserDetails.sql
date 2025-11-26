Declare @activeUserCount int
Set @activeUserCount = (
    Select Count(1) 
    From Users 
    Where User_Status = @userStatusActive
)

Declare @appConfigJson nvarchar(MAX)
Set @appConfigJson = (
    Select Native_Apps 
    From Organization_Information
)

Declare @clientAndroidAppUrl nvarchar(MAX)
Set @clientAndroidAppUrl = CASE 
                                WHEN (ISJSON(JSON_QUERY(@appConfigJson, '$.appConfig')) > 0) 
                                THEN 
                                    (
                                        Select ISNULL(appUrl,'') 
                                        From Organization_Information
                                        CROSS APPLY OPENJSON(Native_Apps,'$.appConfig') with
                                        (
                                            appType nvarchar(max) '$.appType',
                                            appUrl nvarchar(max) '$.appStoreUrl'
                                        ) 
                                        where appType = 'Android'
                                    )
                                ELSE 
                                    ''
                            END

DECLARE @tblUserIds TABLE  ( userId INT )
INSERT INTO @tblUserIds 
Select value 
from string_split(@userIds,',')

Select 
    User_Id as userId ,
    First_Name as firstName,
    Last_Name as lastName, 
    User_Name as userName,
    ISNULL(User_Preferred_Language,'en') as userPreferredLanguage, 
    @activeUserCount as activeUserCount, 
    Email as email, 
    @clientAndroidAppUrl as clientAndroidAppUrl
From 
    Users
Inner Join 
    @tblUserIds as UIds on Users.User_Id = UIds.userId
Where 
    Email is not NULL 
    and Email <> @emptyEmail