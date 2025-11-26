SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetContentProvidersForUser]
	@userId INT
AS
BEGIN
	
	DECLARE @UDF_ENTITY_TYPE__CONTENT_PROVIDERS_PERMISSIONS INT = 6;
	DECLARE @APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS INT = 33;

	DECLARE @isContentPermissionsEnabled BIT = 0
	SELECT @isContentPermissionsEnabled = 
		CAST(ISNULL(JSON_VALUE(Setting_Value, '$.webEntitlements.isContentPermissionsEnabled'), 0) AS BIT) 
	FROM Application_Settings 
	WHERE Setting_Id = @APPLICATION_SETTINGS__CLIENT_ENTITLEMENTS

	SELECT @isContentPermissionsEnabled

	IF @isContentPermissionsEnabled = 1
	BEGIN
		DECLARE @query VARCHAR(MAX)
		SELECT 
			@query = '  SELECT JSON_QUERY(cpp.Mooc_Access, ''$.providerIds'') as moocPartnerIds, JSON_QUERY(cpp.Artifact_Access, ''$.types'') as artifactTypes 
						FROM 
						('+
							STRING_AGG
								(
								CAST('
								SELECT DISTINCT
									CASE  WHEN '+contentPermissionSettings.whereCondition+' THEN '+CAST(ruleId AS VARCHAR(15))+' END AS ruleId     
								FROM 
									UDF_Summary 
								WHERE User_Id = '+ CAST(@userId AS VARCHAR(15)) +'' AS VARCHAR(MAX)), 
								' UNION '
								)
						+') p
						JOIN Content_Provider_Permissions cpp ON p.ruleId = cpp.Rule_Id
					'
		FROM
			(
				SELECT
					rules.ruleId,
					STRING_AGG(udfName+' IN '+ udfValue, ' AND ') AS whereCondition
				FROM	
				(
					SELECT 
						cpp.Rule_Id as ruleId, 
						'Field_Value_'+CAST(eudfa.Field_Id AS VARCHAR(15)) AS udfName, 
						'('+STRING_AGG(''''+CAST(eudfa.List_Item_Id AS VARCHAR(15))+'''', ',')+')'  AS udfValue
					FROM 
						Content_Provider_Permissions cpp
					JOIN Entity_User_Defined_Field_Associations eudfa ON eudfa.Context_Id = cpp.Rule_Id
					WHERE 
						eudfa.Context_Type = @UDF_ENTITY_TYPE__CONTENT_PROVIDERS_PERMISSIONS
					GROUP BY cpp.Rule_Id, 'Field_Value_'+CAST(eudfa.Field_Id AS VARCHAR(15))
				) rules
				GROUP BY rules.ruleId
			) contentPermissionSettings
		
		SET @query = ISNULL(@query, ' SELECT JSON_QUERY(''["0"]'') as moocPartnerIds, JSON_QUERY(''[]'') as artifactTypes ')
		
		EXEC(@query)
	END
	ELSE
		BEGIN
			SELECT JSON_QUERY('[]') as moocPartnerIds, JSON_QUERY('[]') as artifactTypes
		END
END
GO
