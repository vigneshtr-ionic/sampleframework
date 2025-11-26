
UPDATE q
SET q.Is_Published = 1
FROM Quizzes q
JOIN Quiz_Participants qp
ON q.Quiz_ID = qp.Quiz_ID
WHERE q.Is_Published = 0 
AND q.quiz_status = 2 
AND qp.Participant_Status = 2;

GO