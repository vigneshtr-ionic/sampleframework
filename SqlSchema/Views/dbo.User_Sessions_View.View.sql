CREATE OR ALTER VIEW [dbo].[User_Sessions_View] AS
 select User_Id,Session_Identifier,Login_Time,Logout_Time,Performed_Logout,Browser_Details,Updated_On,Client_IP from user_sessions
 union all
 select User_Id,Session_Identifier,Login_Time,Logout_Time,Performed_Logout,Browser_Details,Updated_On,Client_IP from user_sessions_archived
Go