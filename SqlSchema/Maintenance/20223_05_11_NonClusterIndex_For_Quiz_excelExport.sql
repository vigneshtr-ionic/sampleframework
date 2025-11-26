GO
IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='NclIndex_Quiz_Id_Question_No' )
BEGIN

	CREATE NONCLUSTERED INDEX [NclIndex_Quiz_Id_Question_No]
	ON [dbo].[Quiz_Participant_Answers] ([Quiz_Id],[Question_No])
	INCLUDE ([Participant_User_Id],[Is_Correct])

END


IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='NclIndx_Quiz_Quiz_Participant_Answers_Quiz_Id' )
BEGIN

	CREATE NONCLUSTERED INDEX [NclIndx_Quiz_Quiz_Participant_Answers_Quiz_Id]
	ON [dbo].[Quiz_Participant_Answers_Past_Attempts] ([Quiz_Id])
	INCLUDE ([Question_No],[Participant_User_Id],[Is_Correct],[Attempt_Number])

END

GO