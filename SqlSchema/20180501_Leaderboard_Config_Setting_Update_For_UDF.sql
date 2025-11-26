UPDATE Application_Settings
SET 
Setting_Name = 'Leaderboard Configuration',
Setting_Value = N'{"pointsTable":' + Setting_Value + ', "leaderboardFields": []}'
where Setting_Id = 18
GO