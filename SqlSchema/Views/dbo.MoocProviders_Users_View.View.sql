/****** Object:  View [dbo].[MoocProviders_Users_View]    Script Date: 9/21/2020 ******/
DROP VIEW IF EXISTS [dbo].[MoocProviders_Users_View]
GO
/****** Object:  View [dbo].[MoocProviders_Users_View]    Script Date: 9/21/2020 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[MoocProviders_Users_View] AS      
	WITH ProvidersCTE AS
	(	
		SELECT 
			cpp.Rule_Id, 
			JSON_QUERY(cpp.Mooc_Access, '$.providerIds') AS Mooc, 
			eudfa.Field_Id, STRING_AGG(eudfa.List_Item_Id, ',') AS Field_Value, 
			COUNT(eudfa.Field_Id) OVER(PARTITION BY (cpp.Rule_Id)) AS TotalConditions
		FROM 
			Content_Provider_Permissions cpp
		JOIN Entity_User_Defined_Field_Associations eudfa ON cpp.Rule_Id = eudfa.Context_Id AND eudfa.Context_Type = 6
		GROUP BY eudfa.Field_Id, cpp.Rule_Id, JSON_QUERY(cpp.Mooc_Access, '$.providerIds')
	),
	UsersCTE AS
		(
			SELECT 
				umd.User_Id, p.Rule_Id, p.Mooc
			FROM 
				User_Meta_Data umd
			INNER JOIN ProvidersCTE p ON umd.Field_Id = p.Field_Id AND umd.Field_Value IN (SELECT VALUE FROM STRING_SPLIT(p.Field_Value, ','))		
			GROUP BY umd.User_Id, p.Rule_Id, p.TotalConditions, p.Mooc
			HAVING COUNT(umd.User_Id) = p.TotalConditions
		)

	SELECT 
		DISTINCT U.User_Id AS UserId, M.value as ProviderId
	FROM UsersCTE U
	CROSS APPLY OPENJSON(Mooc) M
GO
