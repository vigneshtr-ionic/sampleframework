IF NOT EXISTS(Select 1 from Constants_Leaderboard_Point_Definitions where Event_Name = 'artifactPodcastCompletion')
BEGIN 
	insert into Constants_Leaderboard_Point_Definitions (Event_Name, Description, Category)
	values ('artifactPodcastCompletion','Completion of a podcast {term_artefact_1} by a {term_learner_1}','Learning')
END
GO

IF NOT EXISTS(Select 1 from Application_Settings where JSON_VALUE(Setting_Value, '$.pointsTable.artifactPodcastCompletion') is not null and setting_id = 18)
BEGIN
	update Application_Settings  set Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTable.artifactPodcastCompletion', 0) where setting_id = 18
END
GO