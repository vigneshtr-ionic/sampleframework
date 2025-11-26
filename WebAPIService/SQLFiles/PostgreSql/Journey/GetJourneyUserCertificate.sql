DROP TABLE IF EXISTS tblResult;

CREATE TEMP TABLE tblResult
(
	userFullName TEXT,
	journeyName TEXT,
	journeyTerminology TEXT,
	journeyCompletionDate TEXT,
	isCertificateEnabled BOOLEAN,
	email TEXT,
	userPreferredLanguage TEXT
);

DO $$
DECLARE
    journeyTerminology TEXT;
    journeyCompletionDate TIMESTAMP;
    isCertificateEnabled BOOLEAN;
BEGIN
    -- Assign values to variables
    journeyTerminology := (SELECT SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_journey' AND Language = 'en');
    journeyCompletionDate := (SELECT Completed_On FROM Journey_User_Summary WHERE User_Id = @userId AND Journey_Id = @journeyId);
    SELECT (Journey_MetaData ->> 'isCertificateAvailable')::BOOLEAN INTO isCertificateEnabled 
    FROM Learner_Journeys 
    WHERE Journey_Id = @journeyId;

    INSERT INTO tblResult
    SELECT 
        Display_Name AS userFullName, 
        @journeyName AS journeyName, 
        journeyTerminology AS journeyTerminology,
        TO_CHAR(journeyCompletionDate, 'DD Mon YYYY') AS journeyCompletionDate, 
        isCertificateEnabled AS isCertificateEnabled, 
        Email AS email, 
        COALESCE(User_Preferred_Language, 'en') AS userPreferredLanguage
    FROM 
        users 
    WHERE 
        User_Id = @userId;
END $$;
SELECT * FROM tblResult;