-- Cleanup shortened URLS in Organization_Information table
IF (SELECT JSON_VALUE(Native_Apps, '$.clientShortenedUrl') FROM Organization_Information) IS NOT NULL
BEGIN
    UPDATE Organization_Information
    SET Native_Apps = JSON_MODIFY(Native_Apps, '$.clientShortenedUrl', NULL);
END
ELSE
    PRINT 'clientShortenedUrl property not exists in native apps';
GO



-- Cleanup shortenedUrls in Artifacts table
UPDATE Artifacts
SET Meta_Data = JSON_MODIFY(Meta_Data, '$.shareableLink', NULL)
WHERE 
    ISJSON(Meta_Data) > 0
    AND JSON_VALUE(Meta_Data, '$.shareableLink') IS NOT NULL;
GO



-- Cleanup shortenedUrls in Modules table
UPDATE Modules
SET Module_Metadata = JSON_MODIFY(
    JSON_MODIFY(Module_Metadata, '$.moduleShortenUrl', NULL),
    '$.landingPageEnrollmentPopupShortenUrl', NULL
)
WHERE 
    ISJSON(Module_Metadata) > 0
    AND (
        JSON_VALUE(Module_Metadata, '$.moduleShortenUrl') IS NOT NULL
        OR JSON_VALUE(Module_Metadata, '$.landingPageEnrollmentPopupShortenUrl') IS NOT NULL
    );
GO
