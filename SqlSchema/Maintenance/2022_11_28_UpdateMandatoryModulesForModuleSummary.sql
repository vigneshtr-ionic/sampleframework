DECLARE @metaData NVARCHAR(MAX) = (SELECT Configuration_MetaData FROM Constants_Email_Types WHERE Email_Type_Id = 33)
DECLARE @canIncludeMandatoryModule bit = (SELECT CAST(ISNULL(JSON_VALUE(@metaData,'$.toIncludeMandatoryModules'),0) AS BIT))

IF @canIncludeMandatoryModule = 1 OR EXISTS(SELECT value FROM OPENJSON(@metaData,'$.enrollmentTypes') WHERE value = 1)
BEGIN
	UPDATE Constants_Email_Types
	SET Configuration_MetaData = JSON_MODIFY(Configuration_MetaData,'$.toIncludeMandatoryModules',CAST(1 as bit))
	WHERE Email_Type_Id = 33
END
GO
