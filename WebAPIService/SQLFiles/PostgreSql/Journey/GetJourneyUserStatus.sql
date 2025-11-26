CREATE TEMP TABLE tbl_input_parameters 
AS SELECT 
@journeyId:: INT as journeyId, @isComplete:: BOOLEAN as isComplete;

CREATE TEMP TABLE userSummary (
    userId INT,
    isComplete BOOLEAN,
    journeyName TEXT
);

DO $$
DECLARE 
    v_journeyId INT;
    v_isComplete BOOLEAN;
    journeyName TEXT;
BEGIN
    SELECT journeyId, isComplete INTO v_journeyId, v_isComplete
    FROM tbl_input_parameters;

    SELECT Journey_Name INTO journeyName FROM Learner_Journeys WHERE Journey_Id = v_journeyId;

    INSERT INTO userSummary
    SELECT User_Id as userId, Is_Complete as isComplete, journeyName as journeyName 
    FROM Journey_User_Summary 
    WHERE Journey_Id = v_journeyId AND Is_Complete = v_isComplete;
END $$;

SELECT * FROM userSummary;