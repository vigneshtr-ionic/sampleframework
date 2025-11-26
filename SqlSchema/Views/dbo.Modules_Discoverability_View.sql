/****** Object:  View [dbo].[Modules_Discoverability_View]    Script Date: 12-09-2023 19:04:20
******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[Modules_Discoverability_View] AS

	SELECT
		m.Module_Id AS Module_Id,
		   (SELECT ISNULL(m.Allow_Self_Enrollment, 0) AS isSelfEnrollmentAllowed,
				   ISNULL(m.Target_Competency_Level, 0) AS competencyLevel,
				   CAST (ISNULL(m.Search_Keywords, '') AS NVARCHAR (MAX)) AS searchKeyWords,
            (
                SELECT 
                    ISNULL((
                        SELECT 
                            mtm.Tag_Id AS tagId,
                            Tag_Name AS tagName,
                            Is_Primary AS isPrimary
                        FROM module_tag_Mapping mtm
                        LEFT JOIN Module_tags mt ON mt.Tag_Id = mtm.Tag_Id
                        WHERE mtm.Module_Id = m.Module_Id
                        FOR JSON PATH
                    ), '[]') -- Empty array if no data
            ) AS moduleTags,
            (
                SELECT 
                    ISNULL((
                        SELECT 
                            mudfa.Field_Id AS fieldId,
                            mudfa.List_Item_Id AS listItemId
                        FROM Module_User_Defined_Field_Associations mudfa
                        WHERE mudfa.Module_Id = m.Module_Id
                        FOR JSON PATH
                    ), '[]') -- Empty array if no data
            ) AS udfValues,
            (
				SELECT
					ISNULL((
					    SELECT
							mav.Attribute_Id AS attributeId,
							CAST(ISNULL(mad.Attribute_Name, '') AS NVARCHAR(MAX)) AS attributeName,
							CAST(REPLACE(REPLACE(mav.Attribute_Value, CHAR(13), ''), CHAR(10), '') AS NVARCHAR(MAX)) AS attributeValue,
							CAST(ISNULL(Attribute_MetaData, '') AS NVARCHAR(MAX)) AS attributeMeta
						FROM Module_Attribute_Values mav
						LEFT JOIN Module_Attribute_Definitions mad ON mad.Attribute_Id = mav.Attribute_Id
						WHERE mav.Module_Id = m.Module_Id
						FOR JSON PATH
					), '[]')-- Empty array if no data
            ) AS moduleAttributeValues
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    ) AS Discoverability_Settings 
	FROM   
	Modules AS m;

GO
