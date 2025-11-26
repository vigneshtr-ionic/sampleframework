ALTER TABLE Quiz_participants
ADD CONSTRAINT UK_Quiz_Participants UNIQUE (Quiz_Id,Participant_User_Id);
GO

ALTER TABLE Quiz_Participants_Past_Attempts
ADD CONSTRAINT UK_Quiz_Participants_Past_Attempts UNIQUE (Quiz_Id,Participant_User_Id,Attempt_Number);
GO

ALTER TABLE Quiz_Participant_Answers
ADD CONSTRAINT UK_Quiz_Participant_Answers UNIQUE (Quiz_Id,Question_No,Participant_User_Id);
GO

ALTER TABLE Quiz_Participant_Answers_Past_Attempts
ADD CONSTRAINT UK_Quiz_Participant_Answers_Past_Attempts UNIQUE (Quiz_Id,Question_No,Participant_User_Id,Attempt_Number);
GO
