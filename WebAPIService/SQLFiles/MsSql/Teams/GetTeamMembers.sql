SELECT 
Tm.Member_Id
FROM Users U
JOIN Team_Members Tm ON U.User_Id = Tm.Member_Id
WHERE Tm.Team_Id = @teamId