
DROP TABLE IF EXISTS TempActivityIDs;
DROP TABLE IF EXISTS tblInputParameters;
DROP TABLE IF EXISTS tblResult;

CREATE TEMP TABLE tblInputParameters 
AS SELECT 
    @userId as p_userId,
    @participantStatus as p_participantStatus,
    @activityId as p_activityId;

DO $$ 
DECLARE 
    v_groupId TEXT;
    v_moduleId INT;
    v_user_Id INT := (SELECT p_userId FROM tblInputParameters);
    v_participant_Status TEXT := (SELECT p_participantStatus FROM tblInputParameters);
    v_activity_Id INT := (SELECT p_activityId FROM tblInputParameters);
BEGIN
    SELECT Module_ID 
    INTO v_moduleId
    FROM Module_Activities_Mapping 
    WHERE  Activity_ID = v_activity_Id 
    LIMIT 1;

    SELECT jsonb_extract_path_text(Mapping_Meta_Data, 'groupId') 
    INTO v_groupId
    FROM Module_Activities_Mapping
    WHERE Module_Id = v_moduleId AND Activity_ID = v_activity_Id;

    CREATE TEMP TABLE TempActivityIDs (Activity_ID INT);

    INSERT INTO TempActivityIDs (Activity_ID)
    SELECT Activity_ID 
    FROM Module_Activities_Mapping 
    WHERE module_Id = v_moduleId AND Mapping_Meta_Data->>'groupId' = v_groupId
    AND Activity_ID != v_activity_Id;

    CREATE TEMP TABLE tblResult AS
    SELECT qp.quiz_id AS quizId
    FROM Quiz_Participants qp
    JOIN TempActivityIDs ta ON qp.Quiz_ID = ta.Activity_ID
    WHERE qp.Participant_User_Id = v_user_Id
    AND qp.Participant_Status IN (SELECT unnest(string_to_array(v_participant_Status, ','))::int)
    LIMIT 1;

END $$;

SELECT quizId FROM tblResult;