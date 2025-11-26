
/****** Object:  StoredProcedure [dbo].[GetQuizAnalyticsByUsersReport]    Script Date: 19-11-2019 11:40:25 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




CREATE     PROCEDURE [dbo].[GetQuizAnalyticsByUsersReport]
		@quizId int

AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX)

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


Create table #tmpParticipantResponses
(
quizId int,
questionNo int,
userId int,
participantAnswer int,
isCorrect bit,
attemptNo int,
participantAnswerData nvarchar(max)
)

Create table #tmpParticipantResponsesCurrent
(
quizId int,
questionNo int,
userId int,
participantAnswer int,
isCorrect bit,
attemptNo int,
participantAnswerData nvarchar(max)
)

insert into #tmpParticipantResponses
select 
Quiz_Id as quizId,
Question_No as questionNo,
Participant_User_Id as userId,
Participant_Answer as participantAnswer,
Is_Correct as isCorrect,
Attempt_Number as attemptNo,
Participant_Answer_Data as participantAnswerData
from Quiz_Participant_Answers_Past_Attempts as qpapa
where qpapa.Quiz_Id = @quizId


insert into #tmpParticipantResponsesCurrent
select 
Quiz_Id as quizId,
Question_No as questionNo,
Participant_User_Id as userId,
Participant_Answer as participantAnswer,
Is_Correct as isCorrect,
case when (select  MAX(attemptNo) FROM #tmpParticipantResponses where userId = Participant_User_Id) is null then 1 else (select  MAX(attemptNo) FROM #tmpParticipantResponses where userId = participant_user_Id)+1 end as attemptNo,
Participant_Answer_Data as participantAnswerData
from Quiz_Participant_Answers as qpapa
where qpapa.Quiz_Id = @quizId

insert into #tmpParticipantResponses
select * from #tmpParticipantResponsesCurrent


SET @Query =
N'
select 
tud.user_id as userId,
tud.First_Name + tud.Last_Name as fullName,
tud.First_Name as firstName ,
tud.Last_Name as lastName ,
tud.user_name as userName,
tud.User_Status as userStatus,
tud.Email,
tpr.quizId,
tpr.questionNo,
tpr.participantAnswer,
CASE when tpr.isCorrect = 1 THEN ''Yes'' ELSE ''No'' END as isCorrect,
tpr.attemptNo,
tpr.participantAnswerData,'
+ @ColumnName + '
from 
#tmpParticipantResponses as tpr
join UDF_Summary as us on  tpr.userId = us.User_Id
join Users as tud on tud.user_id = tpr.userId'

EXEC(@Query)

END 
GO


