DECLARE @interactiveQuestion INT = 8;
DECLARE @interactiveVideo INT = 1;
SELECT
    A.Activity_Name AS [name],
    A.Activity_ID AS [activityId],
    A.Activity_Type_ID AS [activityType],
    A.Activity_Volume AS [volume],
    A.Conversion_Status AS [conversionStatus],
    A.Estimated_Duration AS [estimatedDuration],
    A.Is_Mandatory AS [isMandatory],
    A.Is_Downloadable AS [isDownloadable],
    A.Is_Valid AS [isValid],
    A.Activity_Meta_Information AS [metaInformation],
    M.Activity_Order AS [activityOrder],
    M.Mapping_Meta_Data AS [mappingMetadata],
    M.Mapping_Type AS [mappingType],
    (
        CASE
            WHEN M.Mapping_Meta_Data IS NOT NULL
            AND ISJSON(M.Mapping_Meta_Data) > 0 THEN JSON_VALUE(M.Mapping_Meta_Data, '$.groupId')
            ELSE NULL
        END
    ) AS [groupId],
    (
        CASE
            WHEN M.Mapping_Meta_Data IS NOT NULL
            AND ISJSON(M.Mapping_Meta_Data) > 0 THEN JSON_VALUE(M.Mapping_Meta_Data, '$.contentLanguage')
            ELSE NULL
        END
    ) AS contentLanguage,
    (
        CASE
            WHEN EXISTS (
                SELECT
                    Analytics_Id
                FROM
                    Learner_Activity_Analytics AS LAA
                WHERE
                    M.Activity_ID = LAA.Activity_ID
            ) THEN CAST(1 AS BIT)
            ELSE CAST(0 AS BIT)
        END
    ) AS [isConsumed],
    (
        CASE
            WHEN A.Activity_Type_ID = @interactiveQuestion
            AND EXISTS(
                SELECT
                    Question_Id
                FROM
                    Question_Collection AS QC
                WHERE
                    M.Activity_ID = QC.Question_Context_Id
                    AND QC.Question_Context_Type = @interactiveVideo
            ) THEN CAST(1 AS BIT)
            ELSE CAST(0 AS BIT)
        END
    ) AS [hasInteractiveQuestion],
    DAD.File_Extn AS [documentFileExtension]
FROM
    Module_Activities_Mapping AS M
    JOIN Activities AS A ON M.Activity_ID = A.Activity_ID
    LEFT JOIN Document_Activity_Details DAD ON M.Activity_ID = DAD.Activity_ID
WHERE
    M.Module_Id = @moduleId
ORDER BY
    M.Activity_Order