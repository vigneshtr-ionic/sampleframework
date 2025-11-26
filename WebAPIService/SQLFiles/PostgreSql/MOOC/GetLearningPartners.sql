SELECT 
    Partner_Id AS PartnerId,
    Partner_Name AS PartnerName,
    Partner_Details_MetaData::jsonb ->> 'partnerCaption' AS PartnerCaption,
    Partner_Details_MetaData::jsonb ->> 'partnerKeyword' AS PartnerKeyword,
    Partner_Details_MetaData::jsonb ->> 'searchFilter' AS SearchFilter,
    Partner_Details_MetaData::jsonb ->> 'partnerDescription' AS PartnerDescription,
    Partner_Details_MetaData::jsonb ->> 'partnerPosterImage' AS PartnerPosterImage,
    COALESCE((Partner_Details_MetaData::jsonb ->> 'displayOrder')::INT, 0) AS DisplayOrder,
    Meta_Data ->> 'imageUrl' AS ImageUrl,
    CASE 
        WHEN EXISTS (
            SELECT 1 FROM Application_Settings WHERE Setting_Id = 39 AND Setting_Value != ''
        ) OR 
        EXISTS (
            SELECT 1 FROM Application_Settings WHERE Setting_Id = 39 AND jsonb_typeof(Setting_Value::jsonb) IS NOT NULL AND (Setting_Value::jsonb -> 'searchConfiguration' ->> 'provider') = 'cerebro'
        ) THEN 0
        ELSE (
            CASE 
                WHEN Partner_Id < 100 THEN (
                    SELECT COUNT(DISTINCT MOOC_Course_Id) FROM MOOC_Course_Catalog WHERE Partner_Id = MOOC_Partners.Partner_Id
                )
                WHEN Partner_Id = @go1AggregatedProviderId THEN (
                    SELECT COUNT(Module_Id) FROM Modules 
                    WHERE Modules.Module_Metadata IS JSON AND
                        (Modules.Module_Metadata->>'moduleCourseType')::INT >= 20000 AND 
                        (Modules.Module_Metadata->>'moduleCourseType')::INT < 30000
                )
                ELSE (
                    SELECT COUNT(DISTINCT Module_Id) FROM Modules WHERE Module_Type = 1 AND (Module_Metadata->>'moduleCourseType')::INT = MOOC_Partners.Partner_Id
                )
            END
        ) 
    END AS ModuleCount
FROM 
    MOOC_Partners 
WHERE 
    Partner_Details_MetaData IS JSON AND 
	Meta_Data IS JSON;