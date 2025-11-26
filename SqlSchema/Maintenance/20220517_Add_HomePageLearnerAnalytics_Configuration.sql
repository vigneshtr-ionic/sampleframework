IF NOT EXISTS(SELECT 1 FROM Application_settings WHERE Setting_Id = 49)
BEGIN

	INSERT INTO Application_settings (Setting_Id, Setting_Name, Setting_Value, Updated_On)
	VALUES (49, 'Home Page Learner Analytics Configuration', '{"isBuzzPostCountEnabled":false,"isCertificateEarnedEnabled":false,"isLearnersAnalyticsEnabled":false,"isModuleAnalyticsEnabled":false,"isSkillAnalyticsEnabled":false,"isTeamCountEnabled": false,"isUserRankEnabled":false}', GETUTCDATE());

END

GO