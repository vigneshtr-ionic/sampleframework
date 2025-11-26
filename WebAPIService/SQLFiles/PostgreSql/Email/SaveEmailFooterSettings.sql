WITH Constants AS (
	SELECT 
		42 AS systemConfigId
),
UpdatedSettings AS (
	SELECT 
		AS1.Setting_Id,
		AS1.Setting_Value::jsonb AS setting_jsonb,
		@imageAlignment AS imageAlignment
	FROM Application_Settings AS AS1
	WHERE AS1.Setting_Id = (SELECT systemConfigId FROM Constants)
)

UPDATE Application_Settings AS AS1
SET Setting_Value = (
	SELECT jsonb_set(
		setting_jsonb, 
		'{emailServiceConfiguration, footerImageAlignment}', 
		to_jsonb(@imageAlignment::text)
	)::text
	FROM UpdatedSettings
	WHERE AS1.Setting_Id = UpdatedSettings.Setting_Id
)
FROM Constants
WHERE AS1.Setting_Id = Constants.systemConfigId;

WITH TopOrganization AS (
	SELECT organization_identifier
	FROM Organization_Information
	ORDER BY organization_identifier
	LIMIT 1
)

UPDATE Organization_Information AS OI
SET 
	Logo = @logo,
	Updated_On = CURRENT_TIMESTAMP
WHERE OI.organization_identifier = (SELECT organization_identifier FROM TopOrganization);