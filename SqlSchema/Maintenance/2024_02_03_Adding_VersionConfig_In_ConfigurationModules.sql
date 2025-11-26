--Default allowedVersionCount will be 2.
--This will be changed based on client product (LmsLite-2, Other products - 5)
DECLARE @versionConfig NVARCHAR(max) = N'{"allowedVersionCount":2,"isVersionEnabled":false,"isBeta":true}'

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.selfpacedModuleConfig') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 44) IS NOT NULL
   BEGIN
       Update Application_Settings
       SET Setting_Value = JSON_MODIFY(Setting_Value,'$.selfpacedModuleConfig.versionConfig',JSON_QUERY(@versionConfig))
       WHERE Setting_Id = 44
   END
GO
