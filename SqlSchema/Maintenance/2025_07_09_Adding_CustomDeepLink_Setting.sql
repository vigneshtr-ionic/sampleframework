ALTER TABLE 
    Organization_Information  
ALTER
     COLUMN Native_Apps NVARCHAR(3000);
GO

--Query to add customDeepLinkScheme in native apps
UPDATE Organization_Information
SET Native_Apps = JSON_MODIFY(Native_Apps, '$.customDeepLinkScheme', '')
GO




--Query to add isFirebaseDeepLinkEnabled key in AppSettings 42
IF (SELECT JSON_VALUE(Setting_Value, '$.firebase.isFirebaseDeepLinkEnabled') FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
    PRINT 'Adding isFirebaseDeepLinkEnabled property in firebase under Setting_Id = 42';
    UPDATE Application_Settings 
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.firebase.isFirebaseDeepLinkEnabled', CAST(1 AS BIT))
    where Setting_Id = 42
END
ELSE
    PRINT 'isFirebaseDeepLinkEnabled property is already exists in firebase under Setting_Id = 42';
GO