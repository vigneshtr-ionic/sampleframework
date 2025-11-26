

IF COL_LENGTH('Journey_User_Summary', 'Started_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_User_Summary]
            ADD Started_On datetime NULL
    END
GO
IF COL_LENGTH('Journey_User_Summary', 'Completed_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_User_Summary]
            ADD Completed_On datetime NULL
    END
GO
---- End of Script 1


DECLARE @jid int 
DECLARE cur Cursor
LOCAL FORWARD_ONLY FOR
SELECT Journey_Id FROM Learner_Journeys
OPEN cur
FETCH NEXT FROM cur INTO @jid
WHILE @@FETCH_STATUS = 0 
BEGIN
DECLARE @userIds NVARCHAR(MAX);
SELECT @userIds = coalesce(@userIds + ', ', '') + cast(User_Id as nvarchar(10))
FROM Journey_Users WHERE Journey_Id = @jid
IF(@jid is not null and @userIds is not null)
BEGIN
--PRINT 'JourneyId : '+Cast(@jid as nvarchar(max))+ ' UserID - '+@userIds
EXEC UpdateJourneySummaryForUser @userIds,@jid
END
SET @userIds = null
FETCH NEXT FROM cur INTO @jid
END
CLOSE cur
DEALLOCATE cur
GO
---- End of Script 2


/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 5/20/2022 1:30:51 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER         PROCEDURE [dbo].[UpdateJourneySummaryForUser]
	@userIds NVARCHAR(MAX),
	@journeyId INT
AS
BEGIN  
  
DECLARE @userId INT;
DECLARE @Query NVARCHAR(MAX)

--DECLARE @journeyId INT
--DECLARE @userIds NVARCHAR(MAX)

--drop table if exists #tmpJourneyElement  
--drop table if exists #tmpJourneyEvaluationInfo  
--drop table if exists #tmpUserIds  
--drop table if exists #tmpJourneySummary  
--drop table if exists #tblJourneyDates


CREATE TABLE #tmpJourneyElement  
(  
 elementId INT,  
 isComplete BIT,  
 userId INT  
)  
  
CREATE TABLE #tmpJourneyEvaluationInfo  
(  
 Journey_Id INT,  
 Evaluation_Id INT,  
 Evaluation_Run_Id INT,  
 User_Id INT  
)  
  
CREATE TABLE #tmpUserIds  
(  
 userId INT  
)  

CREATE TABLE #tblJourneyDates
(
	User_Id INT,
	Start_Date DATETIME,
	End_Date DATETIME
)

INSERT INTO #tmpUserIds  
Select CAST(value as INT) from string_split(@userIds,',')  
  
DECLARE @elementCount INT = (Select count(1) From Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)  
  
IF @elementCount > 0  
BEGIN  
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 1 )  
 BEGIN  
  INSERT INTO #tmpJourneyElement  
  Select  
  jm.Learning_Item_Id,  
  ma.Is_Complete,  
  ma.User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID  
  INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1  
 END  
  
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 2 )  
 BEGIN  
  INSERT INTO #tmpJourneyElement  
  Select  
  jm.Learning_Item_Id,  
  aa.Is_Complete,  
  aa.User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id  
  INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id  
  INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2  
 END  
  
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 4 )  
 BEGIN  
  INSERT INTO #tmpJourneyEvaluationInfo  
  Select  
  jm.Journey_Id,  
  Evaluation_Id,  
  Evaluation_Run_Id,  
  ju.User_Id  
  From   
  Journey_Mandatory_Learning jm  
  INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id  
  CROSS APPLY OPENJSON(ju.Journey_User_Meta)  
  WITH(  
   EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON  
  )  
  CROSS APPLY OPENJSON(EvaluationRuns) WITH (  
   LaunchDay INT '$.launchDay',  
   Evaluation nvarchar(max) '$.evaluations' AS JSON  
  )  
  CROSS APPLY OPENJSON(Evaluation) WITH (  
   Evaluation_Id INT '$.evaluationId',  
   Evaluation_Run_Id INT '$.evaluationRunId'  
  )  
  GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
  
  INSERT INTO #tmpJourneyElement  
  Select  
  ea.Evaluation_Id,  
  case when AVG(ea.Evaluation_Status) = 1 then 1 else 0 end,  
  ea.Evaluatee_User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id  
  INNER JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id  
  INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4  
  GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id  
 END  
  
 CREATE TABLE #tmpJourneySummary  
 (  
	Journey_Id INT,  
	User_Id INT,  
	Learning_Items_Assigned INT,  
	Learning_Items_Completed INT,  
	Learning_Items_Count INT,  
	Is_Complete INT  
 )  
  
 INSERT INTO #tmpJourneySummary  
  SELECT   
  @journeyId,  
  userId,  
  (SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,@elementCount  
  ,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  FROM #tmpUserIds  
  
 --Update Start Date and End for the Journey Users 
	SET @Query = N'
		INSERT INTO #tblJourneyDates
		Select
		a.User_Id,
		MIN(Start_Date),
		MAX(End_Date)
		from
		(
		Select Journey_Users.User_Id as User_Id, Learning_Item_Id, Module_Audiences.Started_On as Start_Date, Completed_On as End_Date from
		Journey_Mandatory_Learning
		INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
		INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
		LEFT JOIN Module_Audiences ON Module_Audiences.Module_ID = Journey_Mandatory_Learning.Learning_Item_Id and Module_Audiences.User_Id = Journey_Users.User_Id
		Where Learning_Item_Type = 1 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
		UNION
		Select Journey_Users.User_Id as User_Id, Learning_Item_Id, Artifact_Audiences.Started_On as Start_Date, Completed_On as End_Date from
		Journey_Mandatory_Learning
		INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
		INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
		INNER JOIN Artifacts ON Artifacts.Id = Journey_Mandatory_Learning.Learning_Item_Id
		LEFT JOIN Artifact_Audiences ON Artifact_Audiences.Artifact_Id = Artifacts.Artifact_Id and Artifact_Audiences.User_Id = Journey_Users.User_Id
		Where Learning_Item_Type = 2 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
		)a
		INNER JOIN Journey_Users on Journey_Users.User_Id = a.User_Id
		INNER JOIN Learner_Journeys on Learner_Journeys.Journey_Id = Journey_Users.Journey_Id
		INNER JOIN Users on Users.User_Id = a.User_Id
		WHERE Learner_Journeys.Journey_Id = ' + cast(@journeyId as varchar(100)) + 'GROUP BY a.User_Id'

	EXEC(@Query)

 --Updating existing records  
 UPDATE Journey_User_Summary  
  SET Is_Complete =  #tmpJourneySummary.Is_Complete,  
  Learning_Items_Assigned = #tmpJourneySummary.Learning_Items_Assigned,  
  Learning_Items_Completed = #tmpJourneySummary.Learning_Items_Completed,  
  Learning_Items_Count =  #tmpJourneySummary.Learning_Items_Count,
  Started_On = #tblJourneyDates.Start_Date,
  Completed_On = CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END
  FROM Journey_User_Summary  
  JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id  
  JOIN #tblJourneyDates on #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
  WHERE Journey_User_Summary.Journey_Id = @journeyId  
    
 --Inserting records if not already present in the table  
 INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete,Started_On,Completed_On)  
 SELECT   
 #tmpJourneySummary.Journey_Id,  
 #tmpJourneySummary.User_Id,  
 #tmpJourneySummary.Learning_Items_Assigned,  
 #tmpJourneySummary.Learning_Items_Completed,  
 #tmpJourneySummary.Learning_Items_Count,  
 #tmpJourneySummary.Is_Complete,
 #tblJourneyDates.Start_Date,
 CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END
 from #tmpJourneySummary 
 INNER JOIN #tblJourneyDates ON #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
 LEFT JOIN Journey_User_Summary on #tmpJourneySummary.Journey_Id = Journey_User_Summary.Journey_Id  
 AND #tmpJourneySummary.User_Id = Journey_User_Summary.User_Id  
 WHERE Journey_User_Summary.User_Id IS NULL  
END  
ELSE  
 BEGIN  
 INSERT INTO #tmpUserIds  
 Select CAST(value as INT) from string_split(@userIds,',')  
 --Updating the Existing Records Counts to 0 when Journey has no Items.  
 UPDATE Journey_User_Summary  
  SET Is_Complete =  0,  
  Learning_Items_Assigned = 0,  
  Learning_Items_Completed = 0,  
  Learning_Items_Count =  0,
  Started_On = null,
  Completed_On = null
  FROM Journey_User_Summary  
  JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId  
  WHERE Journey_User_Summary.Journey_Id = @journeyId  
 END  
END 
GO
---- End of Script 3



/****** Object:  Table [dbo].[Chat_Attachment_Pages]    Script Date: 16-05-2022 18:06:46 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Chat_Attachment_Pages](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Chat_Id] [nvarchar](500) NOT NULL,
	[Attachment_Id] [int] NOT NULL,
	[Page_Sequence] [int] IDENTITY(1,1) NOT NULL,
	[Page_Url] [nvarchar](500) NOT NULL,
	[Page_Size] [nvarchar](100) NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Chat_Attachment_Pages] PRIMARY KEY CLUSTERED 
(
	[Page_Sequence] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]
GO

ALTER TABLE [dbo].[Chat_Attachment_Pages] ADD  CONSTRAINT [DF_Chat_Attachment_Pages_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO

ALTER TABLE [dbo].[Chat_Attachment_Pages]  WITH CHECK ADD  CONSTRAINT [FK_Chat_Attachment_Pages_Chat_Attachments] FOREIGN KEY([Attachment_Id])
REFERENCES [dbo].[Chat_Attachments] ([Attachment_Id])
GO

ALTER TABLE [dbo].[Chat_Attachment_Pages] CHECK CONSTRAINT [FK_Chat_Attachment_Pages_Chat_Attachments]
GO


---- End of Script 4




/****** Object:  Table [dbo].[Chat_Attachments]    Script Date: 16-05-2022 18:05:16 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Chat_Attachments](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Chat_Id] [nvarchar](500) NOT NULL,
	[Attachment_Id] [int] IDENTITY(1,1) NOT NULL,
	[Orginal_File_Url] [nvarchar](500) NOT NULL,
	[File_Extn] [nvarchar](50) NOT NULL,
	[Attachment_MetaData] [nvarchar](max) NULL,
	[Updated_On] [datetime] NOT NULL,
	[Is_Downloadable] [bit] NOT NULL,
 CONSTRAINT [PK_Chat_Attachments] PRIMARY KEY CLUSTERED 
(
	[Attachment_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
GO

ALTER TABLE [dbo].[Chat_Attachments] ADD  CONSTRAINT [DF_Chat_Attachments_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO

ALTER TABLE [dbo].[Chat_Attachments] ADD  CONSTRAINT [DF_Chat_Attachments_Is_Downloadable]  DEFAULT ((1)) FOR [Is_Downloadable]
GO


---- End of Script 5


CREATE OR ALTER PROCEDURE [dbo].[GetQuizAnalyticsByUser] @quizIds NVARCHAR(MAX),
                                                         @isPaginated bit = 0,
                                                         @offSet INT = 0,
                                                         @rowCount INT = 0,
                                                         @fetchParticipantAnswers bit,
                                                         @adminUserId int,
                                                         @isUDFFilterToBeApplied bit = 0,
                                                         @udfFilterJson NVARCHAR(MAX) = null,
                                                         @searchText NVARCHAR(MAX) = null,
                                                         @totalUserCount INT = 0 OUTPUT,
                                                         @identityResultType INT = 0,
                                                         @assessmentResultType INT = 0
AS
BEGIN

    --DROP TABLE IF EXISTS #tblUserDetails
    --DROP TABLE IF EXISTS #tblQuizIds
    --DROP TABLE IF EXISTS #tblAllowedUserIds
    --DROP TABLE IF EXISTS #tblIltBatchDetails

    CREATE TABLE #tblQuizIds
    (
        quizId int
    );

    CREATE TABLE #tblIltBatchDetails
	(
		UserId int,
		batchName nvarchar(1000),
		instructorName nvarchar(max)
	);

    if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
        BEGIN
            insert into #tblQuizIds
            SELECT value
            FROM string_split(@quizIds, ',');
        END

    DECLARE @Query AS NVARCHAR(MAX)
    DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

    DECLARE @ColumnName AS NVARCHAR(MAX)
    DECLARE @TableColumns AS NVARCHAR(MAX)

    DECLARE @IdentityResultRange AS NVARCHAR(MAX) = ''
    DECLARE @AssessmentResultRange AS NVARCHAR(MAX) = ''

    DECLARE @totalCountQuery NVARCHAR(MAX)

    IF (@identityResultType = 1)
        BEGIN
            SET @IdentityResultRange =
                    ' AND qp.Identity_Result_Score >= 0.7 '
        END
    ELSE IF (@identityResultType = 2)
        BEGIN
            SET @IdentityResultRange =
                    ' AND qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 '
        END
    ELSE IF (@identityResultType = 3)
        BEGIN
            SET @IdentityResultRange =
                    ' AND qp.Identity_Result_Score < 0.5 '
        END

    IF (@assessmentResultType = 1)
        BEGIN
            SET @AssessmentResultRange =
                    ' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) '
        END
    ELSE IF (@assessmentResultType = 2)
        BEGIN
            SET @AssessmentResultRange =
                    ' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) '
        END
    ELSE IF (@assessmentResultType = 3)
        BEGIN
            SET @AssessmentResultRange =
                    ' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) '
        END

    DECLARE @isIltQuizActivity AS INT


    IF EXISTS(select Mapping_Type from #tblQuizIds qid	join Module_Activities_Mapping mam on mam.Activity_ID = qid.quizId and Mapping_Type in (1,2,3))
		BEGIN
			SET @isIltQuizActivity = 1
			insert into #tblIltBatchDetails
				select cmu.User_Id,Batch_Name,
				STRING_AGG(u.First_Name +' '+ u.Last_Name,', ') as instructorName
				from #tblQuizIds qid
				join Module_Activities_Mapping mam on mam.Activity_ID = qid.quizId
				join Module_Batches mb on mb.Module_Id = mam.Module_ID
				join Classroom_Module_Users cmu on cmu.Batch_Id = mb.Batch_Id
				left join Module_Batch_Instructors mbi on mbi.Module_Id = mb.Module_Id and mbi.Batch_Id = mb.Batch_Id
				left join Users u on u.User_Id = mbi.Instructor_User_Id
				group by cmu.User_Id,mb.Batch_Id,Batch_Name
		END

    SELECT @ColumnName = ISNULL(@ColumnName + ',', '')
        + columnName
    FROM (SELECT Field_Id,
                 case
                     when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10))
                     else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name +
                 ']' as columnName
          FROM Organisation_Meta_Data_Definitions) AS columnNames

    CREATE TABLE #tblUserDetails
    (
        User_Id     INT,
        First_Name  NVARCHAR(200),
        Last_Name   NVARCHAR(200),
        User_Name   NVARCHAR(300),
        Email       NVARCHAR(300),
        User_Status INT
    )


    CREATE TABLE #tblAllowedUserIds
    (
        userId INT
    );

    INSERT INTO #tblAllowedUserIds
    SELECT User_Id
    FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

    DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

    IF (@allowedUserCount = 0)
        BEGIN
            INSERT INTO #tblAllowedUserIds
            Select Distinct Participant_User_Id
            from Quiz_Participants
                     JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
        END


    if (@isUDFFilterToBeApplied = 1 and @udfFilterJson is not null) or @searchText is not null
        BEGIN
            CREATE TABLE #tblFilteredUserIds
            (
                User_Id INT
            )
            insert into #tblFilteredUserIds
                exec FilterUserIds @udfFilterJson, null, null, null, null, @adminUserId, null, null, null, null, null,
                     null, null, null, @searchText, null

            SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'


            SET @totalCountQuery = '(select @totalUserCount = COUNT(DISTINCT Participant_User_Id)
                                   from Quiz_Participants as qp
                                            JOIN #tblQuizIds on qp.Quiz_ID = #tblQuizIds.quizId
                                            JOIN #tblAllowedUserIds
                                                 on qp.Participant_User_Id = #tblAllowedUserIds.userId
                                            JOIN #tblFilteredUserIds
                                                 on qp.Participant_User_Id = #tblFilteredUserIds.User_Id
                                            left join Learner_Activity_Completion as lac
                                                 on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
                                   where Participant_Status = 2' + @IdentityResultRange + @AssessmentResultRange + ' )'
            exec sp_executesql @totalCountQuery,
                 N'@totalUserCount int output', @totalUserCount output;
        END
    ELSE
        BEGIn
            SET @totalCountQuery = '(select @totalUserCount = COUNT(DISTINCT Participant_User_Id)
                                   from Quiz_Participants as qp
                                            JOIN #tblQuizIds on qp.Quiz_ID = #tblQuizIds.quizId
                                            left join Learner_Activity_Completion as lac
                                                 on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
                                   where Participant_Status = 2' + @IdentityResultRange + @AssessmentResultRange + ' )'

            exec sp_executesql @totalCountQuery,
                 N'@totalUserCount int output', @totalUserCount output;
        END

    SET @Query =
                N'
                insert into #tblUserDetails
                select 
                Users.User_Id,
                First_Name,
                Last_Name,
                User_Name,
                Email,
                User_Status
                from Users
                where Users.User_Id in
                (
                select Participant_User_Id from Quiz_Participants
                JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
                JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                where Participant_Status = 2
                )' + @FilterQuery + '
'
                +
                case
                    when @isPaginated = 1
                        then
                            '
                            order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
                            OFFSET ' + cast(@offSet as varchar(20)) + ' ROWS 
FETCH NEXT ' + cast(@rowCount as varchar(20)) + ' ROWS ONLY
'
                    else '' end
                +
                ''

    EXEC (@Query)

    SET @Query =
                N'
                select 
                qsv.ActivityId as quizId,
                us.user_id as userId,
                us.First_Name + us.Last_Name as fullName,
                us.First_Name as firstName ,
                us.Last_Name as lastName ,
                us.user_name as userName,
                us.User_Status as userStatus,
                us.Email,
                qp.Updated_On as completionDate,
                qp.Timespent as timeSpent,
                qp.Identity_Result_Score as identityResultScore,
                qp.Identity_Result as identityResult,
                u.First_Name + u.Last_Name as identityFullName,
                qp.Identity_Updated_On as identityUpdatedOn,
                qp.Modified_Result as modifiedResult,
                qsv.CorrectCount as correctQuestionCount,
                qsv.UserScore as score,
                qsv.UserScorePercentage as scorePercentage,
                qsv.QuestionTotalScore as totalScore,
                qsv.Result as status,
                qsv.QuestionCount as totalQuestionCount,
                JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
                (
                select count(1)+1 from Quiz_Participants_Past_Attempts
                JOIN #tblQuizIds on Quiz_Participants_Past_Attempts.Quiz_ID = #tblQuizIds.quizId
                JOIN #tblAllowedUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblAllowedUserIds.userId
                where Participant_User_Id = us.user_id
                ) as attemptCount,'
                +
                case
                    when @fetchParticipantAnswers = 1
                        then
                        '(
                        select
                        Question_No as questionNo,
                        is_Correct as isCorrect, 
                        JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
                        from
                        Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
                        FOR JSON PATH
                        ) as quizAnswerDetails,'
                    else '' end
                + IIF(ISNULL(@isIltQuizActivity,0) = 0,
                    '', 'instructorName, batchName,')
                + @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
left join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
' + IIF(ISNULL(@isIltQuizActivity,0) = 0,'','join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') +'
where qp.Participant_Status = 2 ' + @IdentityResultRange + @AssessmentResultRange +
                'order by (ISNULL(us.First_Name,'''') + '' '' + ISNULL(us.Last_Name,''''))
                '
    EXEC (@Query)
END
GO
---- End of Script 6


IF (NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND  TABLE_NAME = 'Entity_Context_Tags'))

BEGIN
	CREATE TABLE [dbo].[Entity_Context_Tags](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Tag_Id] [int] IDENTITY(1,1) NOT NULL,
		[Tag_Name] [nvarchar](500) NOT NULL,
		[Updated_On] [datetime] NOT NULL
	 CONSTRAINT [PK_Entity_Context_Tags] PRIMARY KEY CLUSTERED 
	(
		[Tag_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Entity_Context_Tags] ADD  CONSTRAINT [DF_Entity_Context_Tags_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
END
GO

IF (NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND  TABLE_NAME = 'Entity_Context_Tag_Mapping'))
BEGIN
	CREATE TABLE [dbo].[Entity_Context_Tag_Mapping](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Tag_Id] [int] NOT NULL,
		[Context_Id] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
		[Is_Primary] [bit] NOT NULL,
		[Context_Type] [int] NOT NULL
	 CONSTRAINT [PK_Entity_Context_Tag_Mapping] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]


	ALTER TABLE [dbo].[Entity_Context_Tag_Mapping] ADD  CONSTRAINT [DF_Entity_Context_Tag_Mapping_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

	ALTER TABLE [dbo].[Entity_Context_Tag_Mapping] ADD  CONSTRAINT [DF_Entity_Context_Tag_Mapping_Is_Primary]  DEFAULT ((1)) FOR [Is_Primary]

	ALTER TABLE [dbo].[Entity_Context_Tag_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Entity_Context_Tag_Mapping_Module_Tags] FOREIGN KEY([Tag_Id])
	REFERENCES [dbo].[Entity_Context_Tags] ([Tag_Id])

	ALTER TABLE [dbo].[Entity_Context_Tag_Mapping] CHECK CONSTRAINT [FK_Entity_Context_Tag_Mapping_Module_Tags]

END

GO

---- End of Script 7


UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.canLoadGoogleApi', CAST(0 AS BIT)) 
WHERE Setting_Id = 42
GO
---- End of Script 8


CREATE OR ALTER         PROCEDURE [dbo].[GetDetailedQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@searchText NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@identityResultType INT = 0,
    @assessmentResultType INT = 0
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblFilterQuizUserIds
--DROP TABLE IF EXISTS #tblIltBatchDetails

CREATE TABLE #tblQuizIds
(
	quizId int
);
if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

DECLARE @isIltQuizActivity AS INT


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);


CREATE TABLE #tblFilterQuizUserIds
(
	quizId INT,
	userId INT
);

CREATE TABLE #tblIltBatchDetails
(
	UserId int,
	batchName nvarchar(1000),
	instructorName nvarchar(max)
);

IF EXISTS(select Mapping_Type from #tblQuizIds qid	join Module_Activities_Mapping mam on mam.Activity_ID = qid.quizId and Mapping_Type in (1,2,3))
	BEGIN
		SET @isIltQuizActivity = 1
		insert into #tblIltBatchDetails
			select cmu.User_Id,Batch_Name,
			STRING_AGG(u.First_Name +' '+ u.Last_Name,', ') as instructorName
			from #tblQuizIds qid
			join Module_Activities_Mapping mam on mam.Activity_ID = qid.quizId
			join Module_Batches mb on mb.Module_Id = mam.Module_ID
			join Classroom_Module_Users cmu on cmu.Batch_Id = mb.Batch_Id
			left join Module_Batch_Instructors mbi on mbi.Module_Id = mb.Module_Id and mbi.Batch_Id = mb.Batch_Id
			left join Users u on u.User_Id = mbi.Instructor_User_Id
			group by cmu.User_Id,mb.Batch_Id,Batch_Name
	END


INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
	 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
END

if @isUDFFilterToBeApplied = 1 and (@udfFilterJson is not null or @searchText is not null)
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson, null, null, null, null, @adminUserId, null, null, null, null, null, null, null, null, @searchText, null
SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'
SET @totalUserCount = (select COUNT(Participant_User_Id) from Quiz_Participants 
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2)
END

DECLARE @IdentityResultRange AS NVARCHAR(MAX) = ''
DECLARE @AssessmentResultRange AS NVARCHAR(MAX) = ''

IF (@identityResultType = 1)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score >= 0.7 '
	END
ELSE IF (@identityResultType = 2)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 '
	END
ELSE IF (@identityResultType = 3)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score < 0.5 '
	END

IF (@assessmentResultType = 1)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) '
	END
ELSE IF (@assessmentResultType = 2)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) '
	END
ELSE IF (@assessmentResultType = 3)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) '
	END

IF (@identityResultType != 0 and @assessmentResultType !=0)
BEGIN
	SET @Query = 'insert into #tblFilterQuizUserIds
		select Quiz_ID, Participant_User_Id from Quiz_Participants as qp
		join #tblQuizIds on #tblQuizIds.quizId = qp.Quiz_id
		join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id'
		+ @IdentityResultRange + @AssessmentResultRange
		EXEC(@Query)
END
SET @Query =
N'
insert into #tblUserDetails
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status
from Users
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants 
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
)'+@FilterQuery+'
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''
EXEC(@Query)

SET @Query = 
N'
select 
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qp.Identity_Result_Score as identityResultScore,
qp.Identity_Result as identityResult,
u.First_Name + u.Last_Name as identityFullName,
qp.Identity_Updated_On as identityUpdatedOn,
qp.Modified_Result as modifiedResult,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
CASE WHEN qsv.AttemptNumber = 0
THEN
(
select top 1 Number from 
Numbers_View
left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
JOIN #tblAllowedUserIds on Participant_User_Id = #tblAllowedUserIds.userId
where Attempt_Number is null 
) ELSE
qsv.AttemptNumber
END as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
+ IIF(ISNULL(@isIltQuizActivity,0) = 0,
   '', 'instructorName, batchName,')
+ @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_Attempts_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join 
(
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants
	' +IIF(@identityResultType != 0 and @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants.Participant_User_Id', '')+ '
	UNION
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants_Past_Attempts
	' +IIF(@identityResultType != 0 and @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants_Past_Attempts.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants_Past_Attempts.Participant_User_Id', '')+ '
) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
'+ IIF(ISNULL(@isIltQuizActivity,0) = 0,'','join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') +'
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
where qp.Participant_Status = 2 
order by us.user_name,attemptCount
'
EXEC(@Query)
END

GO
---- End of Script 9


Update User_Preference
Set User_Preference = JSON_MODIFY(User_Preference,'$.autoAssignToNewSkills','true')
Where ISJSON(User_Preference) > 0 AND JSON_VALUE(User_Preference,'$.autoAssignToNewSkills') is NULL
GO
---- End of Script 10


CREATE OR ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT,
	@fetchAllowedViews BIT = 0,
	@userStatus NVARCHAR(max) = '[1,2,3,4]',
	@includeDeletedUser BIT = 0,
	@includeManagerDetail BIT = 1,
	@includeDates BIT = 1,
	@includePreferredLanguage BIT = 1
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblDeletedUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblUserStatusLog
--DROP TABLE IF EXISTS #tblUserManagerSummary
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblUserManagers
--DROP TABLE IF EXISTS #tblUserSessions

CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserStatusLog
(
User_Id INT,
Deactivation_on DATETIME
)

CREATE TABLE #tblUserManagerSummary
(
User_Id INT
)

CREATE TABLE #tblUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblUserIds ON #tblUserIds (User_Id);

CREATE TABLE #tblUserManagers
(
User_Id INT,
Manager_Id INT,
Manager_Type_Id INT,
Updated_On DateTime
)

CREATE TABLE #tblUserSessions
(
User_Id INT,
Login_Time NVARCHAR(50)
)

DECLARE @UdfHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @DeletedUsersQuery AS NVARCHAR(MAX)
DECLARE @includeDeactivatedOn BIT
DECLARE @capturePreferredLanguage NVARCHAR(10)


IF @fetchAllowedViews = 1
BEGIN
	SET @Query = N'
	insert into #tblUserContext
	select	
	Users.User_Id,
	STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
	from OPENJSON(User_Contexts,''$'') 
	inner join UserContext_View on value = User_Context_Id
	FOR XML PATH('''')), 1, 1, '''')
	FROM Users
	where ISJSON(User_Contexts) = 1 '
	 + IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','')

	EXEC(@Query)	
END


IF @includeDeletedUser = 1
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id FROM Users_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserManagers
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id 
	UNION
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions_DELETED 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'

	EXEC(@Query)
END
ELSE
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'
	

	EXEC(@Query)
END

SET @capturePreferredLanguage = (SELECT JSON_VALUE(Setting_Value,'$.clientDefaults.capturePreferredLanguage') FROM Application_settings WHERE Setting_Id = 42)

SELECT @UdfHeaderColumnName= ISNULL(@UdfHeaderColumnName + ',','') 
       + udfHeaderColumnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as udfHeaderColumnName FROM Organisation_Meta_Data_Definitions) AS columnNames
IF(@includeManagerDetail = 1)
BEGIN
SELECT @ManagerHeaderColumnName= ISNULL(@ManagerHeaderColumnName + ',','') 
	+ managerHeaderColumnName
FROM (SELECT '[' + Manager_Type_Name + '] as [' + Manager_Type_Name + ']' AS managerHeaderColumnName FROM Manager_Type_Definitions) AS columnNames

SELECT @ManagerHeaderColumnUserName= ISNULL(@ManagerHeaderColumnUserName + ',','') 
	+ managerColumnUserName
FROM (SELECT '[' + Manager_Type_Name + ' User Id' + '] as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName FROM Manager_Type_Definitions) AS columnNames

SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
	+ QUOTENAME(Manager_Type_Name)
FROM (SELECT DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
	+ QUOTENAME(Manager_Type_Name)
FROM (SELECT DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
	+ columnName 
FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames

SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
	+ columnUserId 
FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId FROM Manager_Type_Definitions) AS columnUserIds


	SET @Query = 'ALTER TABLE #tblUserManagerSummary ADD ' + @ManagerTableColumns
	EXEC(@Query)

SET @Query =
	N'
		insert into #tblUserManagerSummary
		Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblUserIds
			inner join Users on #tblUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		JOIN
		(select * from
		(
			select 
			Users.User_Id,
			case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
			(
				select top 1 User_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_User_Id
			from #tblUserIds
			inner join Users on #tblUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id'

EXEC(@Query)

IF @includeDeletedUser = 1
BEGIN
	SET @Query =
		N'
			insert into #tblUserManagerSummary
			Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
			(select * from
			(
				select 
				Users_Deleted.User_Id,
				Manager_Type_Name as Manager_Type_Name,		
				(
					select top 1 (First_Name + '' '' + Last_Name) from Users
					where User_Id = #tblUserManagers.Manager_Id
				) as Manager_Name
				from #tblUserIds
				inner join Users_Deleted on #tblUserIds.User_Id = Users_Deleted.User_Id 
				left join #tblUserManagers on Users_Deleted.User_Id = #tblUserManagers.User_Id
				left join Manager_Type_Definitions on #tblUserManagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
			) as PivotTable) as p1
			JOIN
			(select * from
			(
				select 
				Users_DELETED.User_Id,
				case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
				(
					select top 1 User_Name from Users
					where User_Id = #tblUserManagers.Manager_Id
				) as Manager_User_Id
				from #tblUserIds
				inner join Users_Deleted on #tblUserIds.User_Id = Users_Deleted.User_Id 
				left join #tblUserManagers on Users_Deleted.User_Id = #tblUserManagers.User_Id
				left join Manager_Type_Definitions on #tblUserManagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
			) as PivotTable) as p2
			ON p1.User_Id = p2.User_Id'

	EXEC(@Query)
	END
END

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	insert into #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)
	IF NOT EXISTS (SELECT User_Id FROM #tblAllowedUserIds where User_Id = @adminUserId) 
	BEGIN
		INSERT INTO #tblAllowedUserIds (User_Id) values (@adminUserId)
	END

END

IF EXISTS (SELECT value FROM OPENJSON(@userStatus) WHERE value IN (2,3))
BEGIN
	SET @Query = N'
	insert into #tblUserStatusLog 
	select User_Id,max(Changed_On) from users_status_log 
	where New_User_Status in (2,3) 
	' + IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','') + '
	group by User_Id
	'
	EXEC(@Query)

	SET @includeDeactivatedOn = 1
END

IF @includeDeletedUser = 1
BEGIN
	SET @includeDeactivatedOn = 1
	
	CREATE TABLE #tblDeletedUserContext
	(
	User_Id INT,
	User_Context_Names NVARCHAR(200)
	)

	IF @fetchAllowedViews = 1
	BEGIN
		SET @DeletedUsersQuery = N'
			insert into #tblDeletedUserContext
			select	
			Users_Deleted.User_Id,
			STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
			from OPENJSON(User_Contexts,''$'') 
			inner join UserContext_View on value = User_Context_Id
			FOR XML PATH('''')), 1, 1, '''')
			FROM Users_Deleted
			where ISJSON(User_Contexts) = 1 '
			+ IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','')

			EXEC(@DeletedUsersQuery)
	END

	SET @DeletedUsersQuery = N'
	select 
	(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Name],
	Users_Deleted.User_Name as [User Id],
	Email as [User Email],
	Mobile_Number as [Mobile Number],
	''Deleted'' as Status,
	' + IIF(@includeDates = 1, 'Created_On as [Created On],
	Updated_On as [Last Modified Date],
	ISNULL(Login_Time, ''-'') as [Last Login Date],','') + '
	' + IIF(@capturePreferredLanguage = 'true' AND @includePreferredLanguage = 1,'case when User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],','') + '
	'+ IIF(@includeDates = 1,'Updated_On as [Deleted On / Deactivated on],','') +'
	' + IIF(@fetchAllowedViews = 1,'User_Context_Names as [Allowed Views],','') + '
	' + IIF(@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName +',','') + '
	' + IIF(@ManagerHeaderColumnUserName <> '',@ManagerHeaderColumnUserName+ ',','') + '
	' + @UdfHeaderColumnName + '
	from Users_Deleted
	' + IIF(@fetchAllowedViews = 1,'inner join #tblDeletedUserContext on Users_Deleted.User_Id = #tblDeletedUserContext.User_Id','') + '
	'+ IIF(@includeManagerDetail = 1,' left join #tblUserManagerSummary on Users_Deleted.User_Id = #tblUserManagerSummary.User_Id ','') + 'left join UDF_Summary on Users_Deleted.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users_Deleted.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users_Deleted.User_Preferred_language = Constants_Language.Disprz_Language_code
	where Users_Deleted.User_Id in (' + ISNULL(@userIds,'Users_Deleted.User_Id') + ') and 
	(
		' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
		OR
		Users_Deleted.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) '

END


IF @userStatus is not null
BEGIN
	SET @Query = N'
	select
	(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Name],
	Users.User_Name as [User Id],
	Email as [User Email],
	Mobile_Number as [Mobile Number],
	case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as Status,
	' + IIF(@includeDates = 1, 'Created_On as [Created On],
	Updated_On as [Last Modified Date],
	ISNULL(Login_Time, ''-'') as [Last Login Date],','') + '
	' + IIF(@capturePreferredLanguage = 'true' AND @includePreferredLanguage = 1,'case when User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],','') + '
	' + IIF(@includeDeactivatedOn = 1 AND @includeDates = 1,'case when User_Status = 1 OR User_Status = 4 then null when User_Status = 2 OR User_Status = 3 then Isnull(Deactivation_on, Users.Updated_on) else null end as [Deleted On / Deactivated on],','') + '
	' + IIF(@fetchAllowedViews = 1,'User_Context_Names as [Allowed Views],','') + '
	' + IIF(@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName +',','') + '
	' + IIF(@ManagerHeaderColumnUserName <> '',@ManagerHeaderColumnUserName+ ',','') + '
	' + @UdfHeaderColumnName + '
	from Users
	' + IIF(@fetchAllowedViews = 1,'inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id','') + '
	left join #tblUserManagerSummary on Users.User_Id = #tblUserManagerSummary.User_Id
	left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users.User_Preferred_language = Constants_Language.Disprz_Language_code
	left join #tblUserStatusLog on  Users.User_Id = #tblUserStatusLog.User_Id
	where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and
	(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) AND Users.User_Status in ( select value from openjson(''' + @userStatus + '''))
	' + IIF(@includeDeletedUser = 1,'union ' + @DeletedUsersQuery +'','') +'
	order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
	'

	EXEC(@Query)
END

ELSE
BEGIN
	IF @includeDeletedUser = 1
	BEGIN
		SET @DeletedUsersQuery = @DeletedUsersQuery + ' order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))'
		EXEC(@DeletedUsersQuery)
	END
END

END

GO
---- End of Script 11


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0,
	@fetchCountByStatus BIT = 0,
	@primaryTags NVARCHAR(MAX) = null,
	@secondaryTags NVARCHAR(MAX) = null,
	@userIds NVARCHAR(MAX) = null
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblUserBatches
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts
--DROP TABLE IF EXISTS #tblModuleJourneyNames

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;
DECLARE @dateType NVARCHAR(30)

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)
DECLARE @displayTime BIT = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT
DECLARE @displayProgramCategory BIT = 0
DECLARE @isClassroomModulesExists BIT = 0;

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 

declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score Percentage]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasModuleDueDate varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleDueDate','[Due Date]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
declare @aliasVenuedetails varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'Venue','[Venue]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

CREATE TABLE #tblStatusCounts
(
	moduleId INT,
	totalUserCount INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B

DECLARE @TableColumns NVARCHAR(MAX);

SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> ''
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4)
BEGIN
	SET @isClassroomModulesExists = 1;
END
	
CREATE TABLE #tblUserBatches
(
	User_Id INT,
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT
)

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)


IF(@isClassroomModulesExists = 1)
BEGIN
	INSERT INTO #tblUserBatches
	select ma.User_Id, ma.Module_Id,batchId,Batch_Status from 
	Module_Audiences ma	
	JOIN #tblFilteredModuleIds on ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds on ma.User_Id = #tblFilteredUserIds.User_Id
	cross apply
		(
			select Audience_Batch_Id as batchId
			UNION ALL
			select batchId from
				openjson(Audience_metadata,'$.additionalBatches')
			with
			(
				batchId INT '$.batchId'
			)
		) mbt
		JOIN Module_Batches mb on ma.Module_ID = mb.Module_Id and mb.Batch_Id = batchId 
		WHERE mb.Batch_Status <> 1
END

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Mandatory_Learning.Learning_Item_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Journey_Mandatory_Learning.Learning_Item_Type = 1
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Mandatory_Learning.Learning_Item_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId and Journey_Mandatory_Learning.Learning_Item_Type = 1
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		JOIN
		(select * from
		(
			select 
			Users.User_Id,
			case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
			(
				select top 1 User_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_User_Id
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id
	'
	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Modules.Module_ID,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Primary_Tag],
	(
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Secondary_Tag]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) = 'Module_Audiences'

IF(@moduleId is null and @moduleIds is null)
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0,' Users.User_Id as UserId, ','') + ' User_Name as ' + @aliasUserName + ', ' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ', Email, case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', '
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' 
Module_Name as ' + @aliasModuleName + ', ' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  + IIF(@journeyId IS NULL,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
' Started_on as '+ @aliasStartedOn + ', Completion_Due_Date as '+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ', ','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 ' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ', ','') 
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ', ','')
+ IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, ' case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Last_Accessed_On,Completed_On) else Last_Accessed_On end as ' + @aliasLatestActivityOn + ', ','')
+IIF(@journeyId IS NULL,IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN ''Completed''
			ELSE ''Not Started''
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ', ','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE Completion_Percentage END) as ','Completion_Percentage as ')  + @aliasCompletionPercentage + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + '
Published_On as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchActivityAnalytics = 1, ' case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ', ','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ', '),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ', AssesmentCount as ' + @aliasAssesmentCount + ', PassCount as ' + @aliasPassCount + ', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial + 
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner +', Instructors, InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
+ ', SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ', ' + @UdfSummaryColumnName,'') + '
' + IIF(@isReport = 1 AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF(@ManagerColumnName is not null, ', ' + @ManagerColumnName,'') + '
' + IIF(@ManagerColumnUserName is not null, ', ' + @ManagerColumnUserName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	batchStatus,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	JSON_VALUE(Batch_MetaData,''$.venue'') as Venue,
	STRING_AGG(CONVERT(NVARCHAR(max),First_Name) + '' '' + CONVERT(NVARCHAR(max),Last_Name),'','') as Instructors,
	STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Users.User_Id,
	Modules.Module_Id,
	case 
				when (Is_Complete = 1 and Completed_On is not null) then 
					''Completed''
				when (Is_Complete = 0 and (Completion_percentage > 0 or (Modules.Module_Type = 1 and Started_On is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status],
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join Module_Audiences on Module_Audiences.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = Module_Audiences.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id';
DECLARE @statusCountQuery NVARCHAR(MAX) = @moduleDetailQuery + '
	 group by Modules.Module_id,Users.User_id,Module_Audiences.Is_Complete,Module_Audiences.Completed_On,Module_Audiences.Is_Complete,Modules.Module_Type,Started_On,Module_Audiences.Completion_Percentage'
DECLARE @countQuery NVARCHAR(MAX) = N'
		select 
			Module_id as moduleId,
			count(1) totalUserCount,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @statusCountQuery + ') as allAudience group by Module_id
	'
if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@countQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','IOCLQA'))
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		' + @moduleAudienceFilter + '
		 order by Updated_On
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + 
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
				' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' '
		end
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
		begin
			SET @Query = @Query 
			+ case when @fetchAssesmentDetail = 1 then
		' 
		OUTER APPLY
		(
			select
			COUNT
			(
				DISTINCT
				(
					case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
				)
			) as AssesmentCount,
			COUNT
			(
				DISTINCT
				(
					case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
				)
			) as PassCount,
			AVG(UserScorePercentage) as AverageScore
			' 
			+
				case when @fetchAssesmentResult = 1 then
				',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
					MAX(Result)
				else
					cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
				end'
				else
				',null'
				end
			 + ' as AssesmentResult
			from
			Module_Activities_Mapping 
			INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
			LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND '+@ModuleAudiencesTable+'.User_ID = #tblActivityScoresView.UserId
			where Module_Id = Modules.Module_Id
			group by Module_Id
		) activityDetail '
		else
		' '
		end
		end

		SET @Query = @Query + ' '+
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		IIF(@isClassroomModulesExists = 1, IIF(@moduleAudienceFilter <> '',' AND',' WHERE') + ' (Modules.Module_Type <> 4 OR (#tblUserBatches.User_Id IS NOT NULL)) ','') + ' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END

EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT User_Id from #tblFilteredModuleAndUserIdsWithDuplicates
	RETURN
END

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO
---- End of Script 12


IF NOT EXISTS(SELECT 1 FROM Application_settings WHERE Setting_Id = 49)
BEGIN

	INSERT INTO Application_settings (Setting_Id, Setting_Name, Setting_Value, Updated_On)
	VALUES (49, 'Home Page Learner Analytics Configuration', '{"isBuzzPostCountEnabled":false,"isCertificateEarnedEnabled":false,"isLearnersAnalyticsEnabled":false,"isModuleAnalyticsEnabled":false,"isSkillAnalyticsEnabled":false,"isTeamCountEnabled": false,"isUserRankEnabled":false}', GETUTCDATE());

END

GO
---- End of Script 13
