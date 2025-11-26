-- Update the email service configuration footer image alignment
DECLARE @systemConfig INT = 42
UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.emailServiceConfiguration.footerImageAlignment', @imageAlignment)
WHERE Setting_Id = @systemConfig;

-- Update the logo and updated timestamp for the top record in Organization_Information
UPDATE TOP (1) Organization_Information
SET 
    Logo = @logo,
    Updated_On = GETUTCDATE();
