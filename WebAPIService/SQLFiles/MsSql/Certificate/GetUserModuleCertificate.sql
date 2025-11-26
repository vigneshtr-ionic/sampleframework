DECLARE @moduleTerminology NVARCHAR(MAX)

IF @moduleType = 1
    SET @moduleTerminology = (
        SELECT SingularForm 
        FROM Terminology_View 
        WHERE ItemIdentifier = 'term_selfpaced_module' 
        AND Language = 'en'
    )

IF @moduleType = 4
    SET @moduleTerminology = (
        SELECT SingularForm 
        FROM Terminology_View 
        WHERE ItemIdentifier = 'term_classroom_module' 
        AND Language = 'en'
    )

SELECT 
    M.Module_Name AS moduleName, 
    JSON_VALUE(M.Module_Metadata,'$.isCertificateAvailable') AS isCertificateEnabled,
    CONVERT(NVARCHAR, MA.Completed_On, 106) AS moduleCompletionDate, 
    @moduleTerminology AS moduleTerminology,
    ISNULL(M.Version_Number,1) as versionNumber,
    ISNULL(M.Module_Metadata,'') as moduleMetadata,
    Display_Name AS userFullName, 
    U.Email AS email,
    ISNULL(User_Preferred_Language,'en') AS userPreferredLanguage
FROM 
    Modules M  
INNER JOIN 
    Module_Audiences MA ON MA.Module_Id = M.Module_Id
INNER JOIN 
    Users U ON U.User_Id = MA.User_Id
WHERE 
    M.Module_Id = @moduleId 
    AND MA.User_Id = @userId 
    AND MA.Is_Complete = 1 
    AND M.Module_Metadata IS NOT NULL 
    AND ISJSON(M.Module_Metadata) > 0
