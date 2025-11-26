CREATE OR ALTER PROCEDURE [dbo].[GetVideoActivityInteractiveQuestionAnalytics]
	@activityId INT
AS

BEGIN

--DROP TABLE IF EXISTS #tblActivities
--DROP TABLE IF EXISTS #tblQuestionUserResponses        
--DROP TABLE IF EXISTS #tblResponseDetails                
--DROP TABLE IF EXISTS #tblQuestionIds        
--DROP TABLE IF EXISTS #tblQuestionResponseUserIds        
--DROP TABLE IF EXISTS #tblInterActiveQuestionDetails

DECLARE @interActiveQuestionsAvailable BIT
DECLARE @QuestionColumnHeaders NVARCHAR(MAX)
DECLARE @QuestionTableColumns NVARCHAR(MAX)
DECLARE @Query NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

CREATE TABLE #tblActivities
(
        Activity_Id INT,
        language varchar(10)
)

declare @groupId varchar(max) = (select JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping where Activity_Id = @activityId and Mapping_Meta_Data is not null and Mapping_Meta_Data <> '' and ISJSON(Mapping_Meta_Data) > 0)

insert into #tblActivities(Activity_Id,language)
select 
Activity_Id as activityId,
JSON_VALUE(Mapping_Meta_Data,'$.contentLanguage') as contentLanguage 
from Module_Activities_Mapping 
where 
JSON_VALUE(Mapping_Meta_Data,'$.groupId') = @groupId 
or Activity_Id = @activityId

select Question_Id, Activity_Id,
JSON_VALUE(REPLACE(REPLACE(REPLACE(Question_Definition,'\',''),'"{','{'),'}"','}'),'$.questionObject.question.itemText') as Question_Text,
ROW_NUMBER() OVER(PARTITION BY Question_Context_Id ORDER BY QUESTION_ID,Question_Context_Id) Sl_No 
into #tblQuestionIds 
from Question_Collection 
inner join #tblActivities on #tblActivities.Activity_Id = Question_Collection.Question_Context_Id
where Question_Definition is not null and Question_Definition <> '' and ISJSON(Question_Definition) > 0

IF EXISTS (select 1 from #tblQuestionIds)
BEGIN

		SET @interActiveQuestionsAvailable = 1

		SELECT 
		QUESTION_ID,
		USER_ID,
		USER_RESPONSE,
		UPDATED_ON,
		B.answer,
		B.isCorrect,
		B.isRewatched,
		ROW_NUMBER() OVER(PARTITION BY QUESTION_ID,USER_ID ORDER BY QUESTION_ID,USER_ID) ROW_NUM 
		INTO #tblQuestionUserResponses
		FROM Question_User_Responses A 
		OUTER APPLY OPENJSON(A.USER_RESPONSE_METADATA)
		with
		(
   			answer nvarchar(max) '$.answer',
   			isCorrect BIT '$.isCorrect',
   			isRewatched BIT '$.isRewatched'
		) B
		where User_Response_MetaData is not null and User_Response_MetaData != '' and ISJSON(User_Response_MetaData) > 0
 		and Question_Id IN
		(
   			select Question_Id from #tblQuestionIds --Question_Collection where Question_Context_Id = @activityId
		)
		OPTION (MAXDOP 1)

		select distinct USER_ID into #tblQuestionResponseUserIds from #tblQuestionUserResponses

		select * into #tblResponseDetails from #tblQuestionResponseUserIds 
		cross apply(select * from #tblQuestionIds) AQ

		select 
		#tblResponseDetails.Question_Id,
		Sl_No,
		#tblResponseDetails.Question_Text,
		#tblResponseDetails.Activity_Id,
		#tblResponseDetails.User_Id,
		USER_RESPONSE,
		UPDATED_ON,
		case when #tblQuestionUserResponses.Question_Id is null then 0 else COUNT(*) end as NoOfAttempts,
		min(CASE WHEN isCorrect=1 and ROW_NUM = 1 THEN 1 ELSE 0 END) IsCorrectInFirstAttempt,
		case when #tblQuestionUserResponses.Question_Id is null then 0 else min(CASE WHEN isCorrect=1 and ROW_NUM = 1 THEN 0 ELSE 1 END) end as IsCorrectInRepeatedAttempts,
		MAX(CASE WHEN isCorrect=1 THEN ROW_NUM ELSE 0 END) CorrectAttempts,
		case when #tblQuestionUserResponses.Question_Id is null then 1 else 0 end as NotAttempted 
		into #tblInterActiveQuestionDetails
		from #tblResponseDetails 
		left outer join #tblQuestionUserResponses on #tblQuestionUserResponses.Question_Id = #tblResponseDetails.Question_Id and #tblQuestionUserResponses.User_Id = #tblResponseDetails.User_Id
		GROUP BY #tblResponseDetails.QUESTION_ID,Sl_No,#tblResponseDetails.Question_Text,#tblResponseDetails.Activity_Id,
		#tblResponseDetails.User_Id,USER_RESPONSE,#tblQuestionUserResponses.UPDATED_ON,
		#tblQuestionUserResponses.Question_Id 
		order by #tblResponseDetails.User_Id

		select 
		dbo.StripHTML(MAX(Question_Text)) as QuestionText,
		SUM(NoOfAttempts) as NoOfAttempts,
		SUM(IsCorrectInFirstAttempt) as IsCorrectInFirstAttempt,
		SUM(IsCorrectInRepeatedAttempts) as IsCorrectInRepeatedAttempts
		from #tblInterActiveQuestionDetails
		where Activity_Id = @activityId
		group by Sl_No

END

END

GO