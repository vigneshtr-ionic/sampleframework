WITH moduleTerminology AS (
    SELECT
        SingularForm
    FROM
        Terminology_View
    WHERE
        ItemIdentifier = 'term_classroom_module'
        AND Language = 'en'
)
SELECT
    M.Module_Name AS moduleName,
    M.Module_Metadata ->> 'isCertificateAvailable' AS isCertificateEnabled,
    TO_CHAR(MA.Completed_On, 'DD Mon YYYY') AS moduleCompletionDate,
    (
        SELECT
            SingularForm
        FROM
            moduleTerminology
    ) AS moduleTerminology,
    COALESCE(M.Version_Number, 1) AS versionNumber,
    COALESCE(M.Module_Metadata:: TEXT, '') AS moduleMetadata,
    U.Display_Name AS userFullName,
    U.Email AS email,
    COALESCE(U.User_Preferred_Language, 'en') AS userPreferredLanguage
FROM
    Modules M
    INNER JOIN Module_Audiences MA ON MA.Module_Id = M.Module_Id
    INNER JOIN Users U ON U.User_Id = MA.User_Id
WHERE
    M.Module_Id = @moduleId
    AND MA.User_Id = @userId
    AND MA.Is_Complete = TRUE
    AND M.Module_Metadata IS NOT NULL
    AND M.Module_Metadata IS JSON