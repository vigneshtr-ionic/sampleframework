update Application_Settings
set setting_value = IIF(
		JSON_QUERY(setting_value, '$.clientDefaults.userSearchConfig') is null,
		JSON_MODIFY(setting_value, '$.clientDefaults.userSearchConfig', JSON_QUERY('{ "includeSkillScore": false }')),
		JSON_MODIFY(setting_value, '$.clientDefaults.userSearchConfig.includeSkillScore', cast(0 as bit))
	)
where setting_id = 42

GO