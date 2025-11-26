-- "allowedLanguages" all language code values => ["en-US","en-GB","en-AU","en-GB-WLS","en-IN","es-ES","es-MX","es-US","hi-IN"]
INSERT INTO Application_Settings (Setting_Id, Setting_Name, Setting_Value, Updated_On)
VALUES (45, 'Text to Speech Configuration', '{"enabled":true,"allowedLanguages":[]}', GETUTCDATE())
