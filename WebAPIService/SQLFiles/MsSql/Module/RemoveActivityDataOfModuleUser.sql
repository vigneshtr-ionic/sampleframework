DECLARE @tblActivityIds TABLE (Activity_Id INT);
DECLARE  @tblQuizIds TABLE  (Quiz_ID INT);
DECLARE @tblInteractiveResponses TABLE (Activity_Id INT);
DECLARE @tblFlashCardIds TABLE (Activity_Id INT);
DECLARE @internalModuleCertificateType INT = 1;
DECLARE @interactiveVideoContextType INT = 1;
DECLARE @flashCardContextType INT = 3;
DECLARE @flashCardActivityType INT = 12;
DECLARE @quizActivityType INT = 3;

INSERT INTO @tblActivityIds (Activity_Id)
SELECT Activity_Id
FROM Module_Activities_Mapping
WHERE Module_ID = @moduleId;

DELETE paea FROM Participant_Activity_Engagement_Analytics paea
JOIN @tblActivityIds tas on tas.Activity_Id = paea.Activity_Id 
WHERE Participant_Id = @userId;

-- Delete from Learner_Activity_Completion using the temporary table
DELETE lac FROM Learner_Activity_Completion lac 
JOIN @tblActivityIds tas ON tas.Activity_Id = lac.Activity_Id
WHERE User_Id = @userId;

-- Delete from Learner_Activity_Analytics using the temporary table
DELETE laa FROM Learner_Activity_Analytics laa
JOIN @tblActivityIds tas ON tas.Activity_Id = laa.Activity_Id
WHERE User_Id = @userId;


-- Delete from Learner_Module_Summary
DELETE FROM Learner_Module_Summary
WHERE User_Id = @userId AND Module_Id = @moduleId;

INSERT INTO @tblQuizIds (Quiz_ID)
SELECT distinct a.Activity_Id
FROM Module_Activities_Mapping map
JOIN Activities a on map.Activity_ID = a.Activity_ID
JOIN Module_Audiences ma ON ma.module_Id = map.module_id  
WHERE map.Module_ID = @moduleId and a.Activity_Type_ID = @quizActivityType and ma.user_Id = @userId;

IF EXISTS (SELECT 1 FROM @tblQuizIds)
BEGIN
    -- Delete from Quiz_Participants
    DELETE qp FROM Quiz_Participants qp 
    JOIN @tblQuizIds tqs ON qp.Quiz_ID = tqs.Quiz_Id
    WHERE qp.Participant_User_Id = @userId;

    -- Delete from Quiz_Participant_Answers
    DELETE  qpa FROM Quiz_Participant_Answers qpa 
    JOIN @tblQuizIds tqs ON qpa.Quiz_ID = tqs.Quiz_Id
    WHERE qpa.Participant_User_Id = @userId;

    -- Delete from Quiz_Participants_Past_Attempts
    DELETE qppa FROM Quiz_Participants_Past_Attempts qppa
    JOIN @tblQuizIds tqs ON qppa.Quiz_ID = tqs.Quiz_Id
    WHERE qppa.Participant_User_Id = @userId;

    -- Delete from Quiz_Participant_Answers_Past_Attempts
    DELETE qpapa FROM Quiz_Participant_Answers_Past_Attempts qpapa
    JOIN @tblQuizIds tqs ON qpapa.Quiz_ID = tqs.Quiz_Id
    WHERE qpapa.Participant_User_Id = @userId;
END


DELETE qur FROM Question_User_Responses qur
Join Question_Collection qc on qur.Question_Id = qc.Question_Id
Join @tblActivityIds tas on tas.Activity_Id = qc.Question_Context_Id
where qc.Question_Context_Type = @interactiveVideoContextType and qur.User_Id = @userId;


INSERT INTO @tblFlashCardIds (Activity_Id)
SELECT distinct a.Activity_Id
FROM Module_Activities_Mapping map
JOIN Activities a on a.Activity_ID = map.Activity_ID
JOIN Module_Audiences ma ON ma.module_Id = map.module_id
WHERE map.Module_ID = @moduleId and a.Activity_Type_ID = @flashCardActivityType and ma.user_Id = @userId;

DELETE qur FROM Question_User_Responses qur
JOIN Question_Collection qc ON qc.Question_Id = qur.Question_Id
JOIN @tblFlashCardIds tfs ON tfs.Activity_Id = qc.Question_Context_Id 
WHERE qc.Question_Context_Type =@flashCardContextType and qur.User_Id = @userId;


--Delete certificates received for that module
DELETE FROM User_Certificates 
WHERE Certificate_Type = @internalModuleCertificateType AND
Certificate_Entity_Id = @moduleId AND User_Id = @userId;





