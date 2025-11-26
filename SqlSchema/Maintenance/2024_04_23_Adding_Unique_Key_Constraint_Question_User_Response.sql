ALTER TABLE Question_User_Responses
ADD CONSTRAINT UC_QuestionId_UserId UNIQUE (Question_Id, User_Id);