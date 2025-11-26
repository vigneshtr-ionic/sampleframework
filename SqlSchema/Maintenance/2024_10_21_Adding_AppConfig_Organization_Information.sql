IF (SELECT CAST(JSON_QUERY(Native_Apps) AS NVARCHAR(MAX)) FROM Organization_Information) IS NOT NULL
	BEGIN
		Update Organization_Information
		SET Native_Apps = JSON_MODIFY(Native_Apps,'$.canHidePreviewLinkPage',CAST(1 AS BIT))
	END
GO
