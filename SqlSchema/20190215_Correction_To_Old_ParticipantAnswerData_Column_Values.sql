
UPDATE Quiz_Participant_Answers 
SET Participant_Answer_Data = (N'{"answers": [' + CAST (Participant_Answer AS NVARCHAR)+ '] }')
where Participant_Answer_Data LIKE '{ answer: %'

UPDATE Quiz_Participant_Answers_DELETED 
SET Participant_Answer_Data = (N'{ answer: [' + CAST (Participant_Answer AS NVARCHAR)+ '] }')
where Participant_Answer_Data LIKE '{ answer: %'

UPDATE Quiz_Participant_Answers_Past_Attempts
SET Participant_Answer_Data = (N'{ answer: [' + CAST (Participant_Answer AS NVARCHAR)+ '] }')
where Participant_Answer_Data LIKE '{ answer: %'

UPDATE Quiz_Participant_Answers_Past_Attempts_DELETED 
SET Participant_Answer_Data = (N'{ answer: [' + CAST (Participant_Answer AS NVARCHAR)+ '] }')
where Participant_Answer_Data LIKE '{ answer: %'

GO