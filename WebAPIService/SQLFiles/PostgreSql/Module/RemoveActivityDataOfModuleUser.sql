-- Create temporary tables
DROP TABLE IF EXISTS tblParams;

CREATE TEMPORARY TABLE tblActivityIds (Activity_Id INT);
CREATE TEMPORARY TABLE tblQuizIds (Quiz_ID INT);
CREATE TEMPORARY TABLE tblFlashCardIds (Activity_Id INT);

SELECT 
@userId AS userId,
@moduleId AS moduleId
INTO tblParams;

-- Define variables
DO $$
DECLARE
    v_internalModuleCertificateType INT := 1;
    v_interactiveVideoContextType INT := 1;
    v_flashCardContextType INT := 3;
    v_flashCardActivityType INT := 12;
    v_quizActivityType INT := 3;
    v_user_Id INT;
    v_module_Id INT;
  
BEGIN

     SELECT userId, moduleId INTO v_user_Id, v_module_Id FROM tblParams LIMIT 1;
    -- Insert into tblActivityIds
    INSERT INTO tblActivityIds (Activity_Id)
    SELECT Activity_Id
    FROM Module_Activities_Mapping
    WHERE Module_ID = v_module_Id;

    -- Delete from Participant_Activity_Engagement_Analytics
    DELETE FROM Participant_Activity_Engagement_Analytics
    USING tblActivityIds tas
    WHERE tas.Activity_Id = Participant_Activity_Engagement_Analytics.Activity_Id
      AND Participant_Activity_Engagement_Analytics.Participant_Id = v_user_Id;

    -- Delete from Learner_Activity_Completion
    DELETE FROM Learner_Activity_Completion
    USING tblActivityIds tas
    WHERE tas.Activity_Id = Learner_Activity_Completion.Activity_Id
      AND Learner_Activity_Completion.User_Id = v_user_Id;

    -- Delete from Learner_Activity_Analytics
    DELETE FROM Learner_Activity_Analytics
    USING tblActivityIds tas
    WHERE tas.Activity_Id = Learner_Activity_Analytics.Activity_Id
      AND Learner_Activity_Analytics.User_Id = v_user_Id;

    -- Delete from Learner_Module_Summary
    DELETE FROM Learner_Module_Summary
    WHERE User_Id = v_user_Id
      AND Module_Id = v_module_Id;

    -- Insert into tblQuizIds
    INSERT INTO tblQuizIds (Quiz_ID)
    SELECT DISTINCT a.Activity_Id
    FROM Module_Activities_Mapping map
    JOIN Activities a ON map.Activity_ID = a.Activity_ID
    JOIN Module_Audiences ma ON ma.module_Id = map.module_id
    WHERE map.Module_ID = v_module_Id
      AND a.Activity_Type_ID = v_quizActivityType
      AND ma.user_Id = v_user_Id;

    -- Check if there are entries in tblQuizIds before deleting
    IF EXISTS (SELECT 1 FROM tblQuizIds) THEN
        -- Delete from Quiz_Participants
        DELETE FROM Quiz_Participants
        USING tblQuizIds tqs
        WHERE tqs.Quiz_ID = Quiz_Participants.Quiz_ID
          AND Quiz_Participants.Participant_User_Id = v_user_Id;

        -- Delete from Quiz_Participant_Answers
        DELETE FROM Quiz_Participant_Answers
        USING tblQuizIds tqs
        WHERE tqs.Quiz_ID = Quiz_Participant_Answers.Quiz_ID
          AND Quiz_Participant_Answers.Participant_User_Id = v_user_Id;

        -- Delete from Quiz_Participants_Past_Attempts
        DELETE FROM Quiz_Participants_Past_Attempts
        USING tblQuizIds tqs
        WHERE tqs.Quiz_ID = Quiz_Participants_Past_Attempts.Quiz_ID
          AND Quiz_Participants_Past_Attempts.Participant_User_Id = v_user_Id;

        -- Delete from Quiz_Participant_Answers_Past_Attempts
        DELETE FROM Quiz_Participant_Answers_Past_Attempts
        USING tblQuizIds tqs
        WHERE tqs.Quiz_ID = Quiz_Participant_Answers_Past_Attempts.Quiz_ID
          AND Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = v_user_Id;
    END IF;

    -- Delete from Question_User_Responses where context is interactive video
    DELETE FROM Question_User_Responses
    USING Question_Collection qc, tblActivityIds tas
    WHERE qc.Question_Id = Question_User_Responses.Question_Id
      AND tas.Activity_Id = qc.Question_Context_Id
      AND qc.Question_Context_Type = v_interactiveVideoContextType
      AND Question_User_Responses.User_Id = v_user_Id;

    -- Insert into tblFlashCardIds
    INSERT INTO tblFlashCardIds (Activity_Id)
    SELECT DISTINCT a.Activity_Id
    FROM Module_Activities_Mapping map
    JOIN Activities a ON a.Activity_ID = map.Activity_ID
    JOIN Module_Audiences ma ON ma.module_Id = map.module_id
    WHERE map.Module_ID = v_module_Id
      AND a.Activity_Type_ID = v_flashCardActivityType
      AND ma.user_Id = v_user_Id;

    -- Delete from Question_User_Responses where context is flash card
    DELETE FROM Question_User_Responses
    USING Question_Collection qc, tblFlashCardIds tfs
    WHERE qc.Question_Id = Question_User_Responses.Question_Id
      AND tfs.Activity_Id = qc.Question_Context_Id
      AND qc.Question_Context_Type = v_flashCardContextType
      AND Question_User_Responses.User_Id = v_user_Id;

    -- Delete certificates received for that module
    DELETE FROM User_Certificates
    WHERE Certificate_Type = v_internalModuleCertificateType
      AND Certificate_Entity_Id = v_module_Id
      AND User_Id = v_user_Id;
END $$;
