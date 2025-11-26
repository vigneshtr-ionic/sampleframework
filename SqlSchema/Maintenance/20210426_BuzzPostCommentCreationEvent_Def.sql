
IF NOT EXISTS (select 1 FROM Constants_Leaderboard_Point_Definitions where Event_Name = 'buzzPostCommentCreation')
BEGIN
	PRINT 'Creating missing event buzzPostCommentCreation in Constants_Leaderboard_Point_Definitions';
	INSERT INTO Constants_Leaderboard_Point_Definitions(Event_Name,Description,Category)
	VALUES ('buzzPostCommentCreation', 'Every {term_buzz_1} post comment submission', '{term_buzz_1}');
END
GO