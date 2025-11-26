

/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 1/18/2023 4:42:32 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[UpdateJourneySummaryForUser]
@userIds NVARCHAR(MAX),
@journeyId INT,
@canMarkComplete bit = 1
AS
BEGIN  

DECLARE @userId INT;
DECLARE @Query NVARCHAR(MAX)

 --DECLARE @journeyId INT = 335
 --DECLARE @userIds NVARCHAR(MAX) = '1448'
 --Declare @canMarkComplete bit = 1

-- drop table if exists #tmpJourneyElement  
-- drop table if exists #tmpJourneyEvaluationInfo  
-- drop table if exists #tmpUserIds  
-- drop table if exists #tmpJourneySummary  
-- drop table if exists #tblJourneyDates


CREATE TABLE #tmpJourneyElement  
(  
    elementId INT,  
    isComplete BIT,  
    userId INT,
    isParticipated BIT  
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
-- Module Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 1 )  
 BEGIN  
    INSERT INTO #tmpJourneyElement  
    Select distinct
    jm.Learning_Item_Id,  
    ma.Is_Complete,  
    ma.User_Id,
    CASE WHEN ma.Started_On IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END  
    From  
    Journey_Mandatory_Learning jm  
    INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID  
    INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId  
    WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1
 END  
 -- Artifacts Detais 
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 2 )  
 BEGIN  
    INSERT INTO #tmpJourneyElement  
    Select distinct
    jm.Learning_Item_Id,  
    aa.Is_Complete,  
    aa.User_Id,
    CASE WHEN aa.Started_On IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END  
    From  
    Journey_Mandatory_Learning jm  
    INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id  
    INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id  
    INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId  
    WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2  
 END  
 -- Evaluation Details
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
    INNER JOIN #tmpUserIds t on t.userId = ju.User_Id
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
    WHERE jm.Journey_Id = @journeyId
    GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
    
    INSERT INTO #tmpJourneyElement
    SELECT
    ea.Evaluation_Id,  
    CASE WHEN AVG(ea.Evaluation_Status) = 1 THEN 1 ELSE 0 END,  
    ea.Evaluatee_User_Id,
    CASE WHEN MAX(ea.Started_On) IS NOT NULL THEN 1 ELSE 0 END   
    FROM Journey_Mandatory_Learning jm  
    LEFT JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id  
    LEFT JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id  
    INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId  
    WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4  
    GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id  
 END  
 -- OJT Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 5 )
 BEGIN
    INSERT INTO #tmpJourneyElement
    SELECT O.OJT_Id,
    CASE WHEN ISNULL(EA.Evaluation_Status,0) = 7 THEN 1 ELSE 0 END,
    OAS.Audience_User_Id,
    CASE WHEN OAS.Start_Date IS NOT NULL THEN 1 ELSE 0 END
    FROM Journey_Mandatory_Learning JML
    INNER JOIN OJT O ON O.OJT_Id = JML.Learning_Item_Id
    INNER JOIN Journey_Users JU ON JU.Journey_Id = JML.Journey_Id
    INNER JOIN OJT_Audience_Summary OAS ON O.OJT_Id = OAS.OJT_Id and OAS.Audience_User_Id = JU.User_Id
    INNER JOIN #tmpUserIds ON OAS.Audience_User_Id = #tmpUserIds.userId
    INNER JOIN Evaluation_Audiences EA ON EA.Evaluation_Id = OAS.Evaluation_Id AND EA.Evaluatee_User_Id = OAS.Audience_User_Id
    WHERE JML.Learning_Item_Type = 5 AND JML.Journey_Id = @journeyId AND OAS.IsEnrolled = 1
 END  
 

 CREATE TABLE #tmpJourneySummary  
 (  
    Journey_Id INT,  
    User_Id INT,  
    Learning_Items_Assigned INT,  
    Learning_Items_Completed INT,  
    Learning_Items_Count INT,  
    Is_Complete INT,
    Learning_Items_Started INT
 )  
 
 INSERT INTO #tmpJourneySummary  
  SELECT  
  @journeyId,  
  userId,  
  (SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,@elementCount  
  ,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
  ,(SELECT ISNULL(SUM( CASE WHEN isParticipated = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
  FROM #tmpUserIds  

 --Update Start Date and End for the Journey Users
SET @Query = N'
INSERT INTO #tblJourneyDates
SELECT
a.User_Id,
MIN(Start_Date),
MAX(End_Date)
FROM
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
    UNION
    Select Journey_Users.User_Id as User_Id, Learning_Item_Id, OAS.Start_Date, OAS.End_Date
    From Journey_Mandatory_Learning
    INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
    INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
    LEFT JOIN OJT_Audience_Summary OAS ON OAS.OJT_Id = Journey_Mandatory_Learning.Learning_Item_Id AND OAS.Audience_User_Id = #tmpUserIds.userId
    Where Learning_Item_Type = 5 and Journey_Mandatory_Learning.Journey_Id = ' + CAST (@journeyId AS VARCHAR (100)) + '
	UNION
    Select Journey_Users.User_Id as User_Id, Learning_Item_Id, ea.Started_On, CASE WHEN ea.Evaluation_Status = 1 THEN ea.Updated_On ELSE NULL END
    From Journey_Mandatory_Learning jml
    INNER JOIN Journey_Users On Journey_Users.Journey_Id = jml.Journey_Id
    INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
    LEFT JOIN #tmpJourneyEvaluationInfo tje on tje.Journey_Id = jml.Journey_Id and jml.Learning_Item_Id = tje.Evaluation_Id and tje.User_Id = #tmpUserIds.userId
    LEFT JOIN Evaluation_Audiences ea on ea.Evaluation_Id = tje.Evaluation_Id and ea.Evaluation_Run_Id = tje.Evaluation_Run_Id and ea.Evaluatee_User_Id = tje.User_Id  
    Where Learning_Item_Type = 4 and jml.Journey_Id = ' + CAST (@journeyId AS VARCHAR (100)) + '
)a
INNER JOIN Journey_Users on Journey_Users.User_Id = a.User_Id
INNER JOIN Learner_Journeys on Learner_Journeys.Journey_Id = Journey_Users.Journey_Id
INNER JOIN Users on Users.User_Id = a.User_Id
WHERE Learner_Journeys.Journey_Id = ' + cast(@journeyId as varchar(100)) + 'GROUP BY a.User_Id'

EXEC(@Query)

 --Updating existing records  
DECLARE @updateQuery nvarchar(max) = 'UPDATE Journey_User_Summary  
	SET '+ IIF(@canMarkComplete = 1,'Is_Complete =  #tmpJourneySummary.Is_Complete,','') +'  
	Learning_Items_Assigned = #tmpJourneySummary.Learning_Items_Assigned,  
	Learning_Items_Completed = #tmpJourneySummary.Learning_Items_Completed,  
	Learning_Items_Count =  #tmpJourneySummary.Learning_Items_Count,
	Started_On = #tblJourneyDates.Start_Date,
	Completed_On = CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END,
   Learning_Items_Started = #tmpJourneySummary.Learning_Items_Started
	FROM Journey_User_Summary  
	JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id  
	JOIN #tblJourneyDates on #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
	WHERE Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(10)) + ''

EXEC (@updateQuery)
   
 --Inserting records if not already present in the table  
 INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete,Started_On,Completed_On,Learning_Items_Started)  
 SELECT  
 #tmpJourneySummary.Journey_Id,  
 #tmpJourneySummary.User_Id,  
 #tmpJourneySummary.Learning_Items_Assigned,  
 #tmpJourneySummary.Learning_Items_Completed,  
 #tmpJourneySummary.Learning_Items_Count,  
 #tmpJourneySummary.Is_Complete,
 #tblJourneyDates.Start_Date,
 CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END,
 #tmpJourneySummary.Learning_Items_Started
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
    Completed_On = null,
    Learning_Items_Started = 0
    FROM Journey_User_Summary  
    JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId  
    WHERE Journey_User_Summary.Journey_Id = @journeyId  
 END  
END
GO
---- End of Script 1
