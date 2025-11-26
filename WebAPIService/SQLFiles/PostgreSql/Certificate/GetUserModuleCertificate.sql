DROP TABLE IF EXISTS tblResult;

CREATE TEMP TABLE tblResult
(
	moduleName TEXT,
	isCertificateEnabled TEXT,
	moduleCompletionDate TEXT,
	moduleTerminology TEXT,
	userFullName TEXT,
	email TEXT,
	userPreferredLanguage TEXT
);

DO $$
DECLARE
    moduleTerminology TEXT;
BEGIN
    IF @moduleType = 1 THEN
        SELECT SingularForm INTO moduleTerminology 
        FROM Terminology_View 
        WHERE ItemIdentifier = 'term_selfpaced_module' AND Language = 'en';
    ELSIF @moduleType = 4 THEN
        SELECT SingularForm INTO moduleTerminology 
        FROM Terminology_View 
        WHERE ItemIdentifier = 'term_classroom_module' AND Language = 'en';
    END IF;

	INSERT INTO tblResult
    SELECT 
        M.Module_Name AS moduleName, 
        M.Module_Metadata ->> 'isCertificateAvailable' AS isCertificateEnabled,
        TO_CHAR(MA.Completed_On, 'DD Mon YYYY') AS moduleCompletionDate, 
        moduleTerminology AS moduleTerminology,
        COALESCE(M.Version_Number,1) as versionNumber,
        COALESCE(M.Module_Metadata,'') as moduleMetadata,
        U.Display_Name AS userFullName, 
        U.Email AS email,
        COALESCE(U.User_Preferred_Language, 'en') AS userPreferredLanguage
    FROM 
        Modules M  
    INNER JOIN 
        Module_Audiences MA ON MA.Module_Id = M.Module_Id
    INNER JOIN 
        Users U ON U.User_Id = MA.User_Id
    WHERE 
        M.Module_Id = @moduleId AND 
        MA.User_Id = @userId AND 
        MA.Is_Complete = TRUE AND  
        M.Module_Metadata IS NOT NULL AND 
        jsonb_typeof(M.Module_Metadata) = 'object';
END $$;
SELECT * FROM tblResult;