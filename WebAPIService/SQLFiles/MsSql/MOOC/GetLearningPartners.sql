DECLARE @isNLPEnabled BIT = IIF(EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 39 AND Setting_Value != ''), 1, 0);
DECLARE @isCerebroSearchEnabled bit = IIF(EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 39 AND ISJSON(Setting_Value) = 1 AND JSON_VALUE(Setting_Value, '$.searchConfiguration.provider') = 'cerebro'), 1, 0);
SELECT 
    Partner_Id AS PartnerId,
    Partner_Name AS PartnerName,
    JSON_VALUE(Partner_Details_MetaData, '$.partnerCaption') AS PartnerCaption,
    JSON_VALUE(Partner_Details_MetaData, '$.partnerKeyword') AS PartnerKeyword,
    JSON_QUERY(Partner_Details_MetaData, '$.searchFilter') AS SearchFilter,
    JSON_VALUE(Partner_Details_MetaData, '$.partnerDescription') AS PartnerDescription,
    JSON_VALUE(Partner_Details_MetaData, '$.partnerPosterImage') AS PartnerPosterImage,
    CAST(ISNULL(JSON_VALUE(Partner_Details_MetaData, '$.displayOrder'), 0) AS INT) AS DisplayOrder,
    JSON_VALUE(Meta_Data,'$.imageUrl') AS ImageUrl,
    (
        CASE WHEN @isNLPEnabled = 1 or @isCerebroSearchEnabled = 1
            THEN (0)
            ELSE (
                CASE WHEN Partner_Id < 100
                    THEN (
                        SELECT COUNT(DISTINCT MOOC_Course_Id) FROM MOOC_Course_Catalog WHERE Partner_Id = MOOC_Partners.Partner_Id
                    )
                    WHEN Partner_Id = @go1AggregatedProviderId
                    THEN (
                        SELECT COUNT(Module_Id) FROM Modules 
                        WHERE ISJSON(Modules.Module_Metadata) = 1 AND
                            JSON_VALUE(ISNULL(Modules.Module_Metadata, '{}'),'$.moduleCourseType') >= 20000 AND 
                            JSON_VALUE(ISNULL(Modules.Module_Metadata, '{}'),'$.moduleCourseType') < 30000
                    )
                    ELSE (
                        SELECT COUNT(DISTINCT Module_Id) FROM Modules WHERE Module_Type = 1 AND JSON_VALUE(Module_Metadata,'$.moduleCourseType') = MOOC_Partners.Partner_Id
                    )
                END
            )
        END
    ) AS ModuleCount
FROM 
    MOOC_Partners 
WHERE 
    Partner_Details_MetaData IS NOT NULL AND 
    LEN(Partner_Details_MetaData) > 0 AND 
    ISJSON(Partner_Details_MetaData) = 1 AND
    Meta_Data IS NOT NULL AND 
    LEN(Meta_Data) > 0 AND 
    ISJSON(Meta_Data) = 1;