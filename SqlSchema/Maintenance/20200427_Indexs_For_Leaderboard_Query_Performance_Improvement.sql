IF NOT EXISTS (SELECT name FROM sysindexes WHERE name = 'NclIndx_Leaderboard_Is_Opted_Out_User_Id')
BEGIN
	CREATE NONCLUSTERED INDEX [NclIndx_Leaderboard_Is_Opted_Out_User_Id] ON [dbo].[Leaderboard]
	(
		[Is_Opted_Out] ASC,
		[User_Id] ASC
	)
END

IF NOT EXISTS (SELECT name FROM sysindexes WHERE name = 'NonCl_Index_Leaderboard_Monthly_Summary_User_Id_Year_Month')
BEGIN
	CREATE NONCLUSTERED INDEX [NonCl_Index_Leaderboard_Monthly_Summary_User_Id_Year_Month] ON [dbo].[Leaderboard_Monthly_Summary]
	(
		[User_Id] ASC,
		[Year] ASC,
		[Month] ASC
	)
	INCLUDE ([Points_Earned])
END

IF NOT EXISTS (SELECT name FROM sysindexes WHERE name = 'NclIndx_Users_User_Status_User_Id')
BEGIN
	CREATE NONCLUSTERED INDEX [NclIndx_Users_User_Status_User_Id] ON [dbo].[Users]
	(
		[User_Status] ASC,
		[User_Id] ASC
	)
END

GO