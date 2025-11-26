Select Updated_On from User_Password_History
Where User_Id = @userId
Order by Updated_On desc
limit 1