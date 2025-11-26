IF (Select JSON_VALUE(Setting_Value,'$.toDisableLeaderboardView') from Application_Settings where Setting_Id = 18) IS NULL
	And (Select JSON_VALUE(Setting_Value,'$.defaultViewState') from Application_Settings where Setting_Id = 18) IS NULL 
BEGIN
    PRINT 'Adding new setting toDisableLeaderboardView and defaultViewState under Setting_Id = 18'
    UPDATE Application_Settings set Setting_Value = JSON_MODIFY(JSON_MODIFY(Setting_Value,'$.defaultViewState','badges'), '$.toDisableLeaderboardView', CAST(0 AS BIT)) where Setting_Id = 18
END
ELSE
    PRINT 'toDisableLeaderboardView and defaultViewState is already exists under Setting_Id = 18'
GO

