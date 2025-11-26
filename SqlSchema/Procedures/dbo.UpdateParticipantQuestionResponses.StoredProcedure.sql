CREATE OR ALTER    PROCEDURE [dbo].[UpdateParticipantQuestionResponses]
		@participantQuizResponses NVARCHAR(MAX),
		@userId int,
		@quizId int
AS

BEGIN

-- Each time when this SP is called all the responses will be sent. So deleting all the existing records and inserting the latest values here.

DELETE  FROM Quiz_Participant_Answers where Quiz_Id = @quizId and Participant_User_Id = @userId

INSERT into Quiz_Participant_Answers(Quiz_Id,Participant_User_Id,Question_No,Participant_Answer_Data,Is_Correct,Updated_On,Participant_Answer) 
SELECT 
@quizId,
@userId,
CAST(QuestionNo AS INT),
ParticipantAnswerData,
case when LOWER(IsCorrect) = 'true' then 1 ELSE 0 END,
GETUTCDATE(),0
FROM OPENJSON (@participantQuizResponses)
WITH 
(
    [QuestionNo] NVARCHAR(20)  '$.questionNo',
    [ParticipantAnswerData] NVARCHAR(MAX) '$.participantAnswerData' AS JSON, 
    [IsCorrect] NVARCHAR(20) '$.isCorrect'
)


END
GO
