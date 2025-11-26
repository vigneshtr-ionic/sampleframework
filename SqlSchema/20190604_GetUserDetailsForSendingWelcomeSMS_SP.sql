CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForSendingWelcomeSms]  
 @userIds NVARCHAR(MAX)  
AS  
BEGIN  
  
select   
First_Name as FirstName,  
Last_Name as LastName,  
User_Name as UserName,  
Password,  
(  
 select TOP 1 Field_Value from User_Meta_Data where User_Id = Users.User_Id and Field_Id = 8  
) as MobileNumber  
from Users where (User_Status = 1 OR User_Status = 3) and  
User_Id in (select Item from UTIL_SplitString(@userIds, ',')) and   
(  
 select TOP 1 Field_Value from User_Meta_Data where User_Id = Users.User_Id and Field_Id = 8  
) <> ''  
  
END