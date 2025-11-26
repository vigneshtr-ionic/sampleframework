CREATE OR ALTER VIEW Leaderboard_View

AS

select 
Leaderboard.User_Id,
Score,
DENSE_RANK () OVER (ORDER BY Score DESC) AS User_Rank,
User_Contexts,
First_Name,
Last_Name,
Profile_Pic,
User_Status
from Leaderboard 
inner join Users on Leaderboard.User_Id = Users.User_Id
where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4 

GO