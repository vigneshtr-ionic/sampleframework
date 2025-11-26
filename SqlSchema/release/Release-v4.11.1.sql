

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Create Date: <Create Date, October 5 2022, >
-- Description: <Description, SP For Calculating Scorecard Points, >
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[CalculateScorecardPoints]
	@scorecardId INT
AS
BEGIN

-- DROP Table If exists #tmpJourneyEvaluationInfo
-- DROP Table If exists #tblChildElements
-- DROP Table If exists #tblChildElementScore
-- DROP Table If exists #tblParentScore
-- DROP Table If exists #tblParentScore
-- DROP Table If exists #tblJourneyScore
-- Declare @scorecardId int = 56

Declare @journeyId int 
Declare @canCheckThreshold nvarchar(10)
Declare @assignmentFlow int
Declare @query varchar(max)
Declare @durationDays int
Declare @subjectiveAssementElementType int = 6
Declare @quizElementType int = 7
DECLARE @newQuizActivityType int = 13

CREATE TABLE #tmpJourneyEvaluationInfo  
(  
	Journey_Id INT,  
	Evaluation_Id INT,  
	Evaluation_Run_Id INT,  
	User_Id INT  
)
CREATE TABLE #tblChildElements
(
	scorecardId int,
	userId int,
	componentId int,
	componentType int,
	parentComponentId int,
	userPercentage float null,
	weightage float,
	threshold float
)
CREATE TABLE #tblChildElementScore
(
	userId int,
	componentId int,
	componentType int,
	parentComponentId int,
	score float null,
	result nvarchar(100)
)
CREATE TABLE #tblParentScore
(
	userId int,
	componentId int,
	componentType int,
	score float,
	result nvarchar(100)
)
CREATE TABLE #tblJourneyScore
(
	userId int,
	journeyScore float,
	isFinal int,
	result nvarchar(100)
)
Set @journeyId = (Select Entity_Id from scorecards where Entity_type = 2 and Scorecard_Id = @scorecardId)
Set @canCheckThreshold = (Select Json_Value(ScoreCard_MetaData,'$.includeElementPassCriteria') From scorecards where Entity_type = 2 and Scorecard_Id = @scorecardId
							and ScoreCard_MetaData is not null and ISJSON(ScoreCard_MetaData) > 0)
Set @assignmentFlow = (Select Cast(ISNULL(JSON_VALUE(Journey_MetaData,'$.assignmentFlow'),0) as int) From Learner_Journeys where Journey_Id = @journeyId and ISJSON(Journey_MetaData)>0)
Set @durationDays = (Select ISNULL(max(Launch_Day),0) From Journey_Mandatory_Learning where Journey_Id = @journeyId)

BEGIN
	Insert Into #tmpJourneyEvaluationInfo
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
	where jm.Journey_Id = @journeyId
	GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
END
--(Activity_Type_Id + 4) For Checking Subjective element type and quiz element type in Scorecard
BEGIN
	SET @query = '
	Insert Into #tblChildElements
	Select '+Cast(@scorecardId as varchar(10))+',sucs.User_Id,sc.Component_Id,sucs.component_Type,sc.Parent_Component_Id,
	case when sucs.component_Type = 3 then (Select Case When Completion_Percentage = 0 then NULL else Completion_Percentage End From Module_Audiences Where user_Id = sucs.user_Id and module_Id = sucs.component_Id)
		when sucs.component_Type = 4 then (Select Case When Percentage_Completion = 0 then NULL else Percentage_Completion End From Artifact_Audiences Where user_Id = sucs.user_Id and Artifact_Id = (Select Artifact_Id from Artifacts where id = sucs.component_Id))
		when sucs.component_Type = 5 then 
			case when (Select Evaluation_Status From Evaluation_Audiences where Evaluation_Id = sucs.component_Id and Evaluatee_user_Id = sucs.user_Id and Evaluation_Run_Id =
			(Select top 1 Evaluation_Run_Id from #tmpJourneyEvaluationInfo where User_Id = sucs.user_Id and Evaluation_Id = sucs.component_Id and Journey_Id='+Cast(@journeyId as varchar(10))+')) = 1
			then 100 else NULL end
		when sucs.component_Type = 6 then (Select Case When ISNULL(User_Score,0) = 0 then NULL else User_Score End From ScoreCard_Custom_Component_User_Scores where User_Id = sucs.user_Id and custom_Component_Id = sucs.component_Id and ScoreCard_Id = sucs.Scorecard_Id)
		When sucs.component_Type = 2 and (Select (Activity_Type_ID + 4) from Activities where activity_Id = sucs.Component_Id) = '+Cast(@subjectiveAssementElementType as varchar(10))+' then 
			case when (select Json_Value(Grading_Settings,''$.allowGrading'') From Assignments Where Assignment_Id = sucs.Component_Id) = ''true''
				then (Select UserScorePercentage From Assignment_grades_View where userId = sucs.user_Id and ActivityId = sucs.Component_Id) else (Select ISNULL(Is_Complete,0)*100 From Learner_Activity_Completion where User_Id = sucs.user_Id and Activity_Id = sucs.Component_Id) End
		When sucs.component_Type = 2 
			and (Select (Activity_Type_ID + 4) from Activities 
			where activity_Id = sucs.Component_Id) = '+Cast(@quizElementType as varchar(10))+' then
			(Select 
				max(Activity_Score) 
				From Learner_Activity_Completion 
				where user_Id = sucs.user_Id 
				and Activity_Id 
					in (select 
							mam2.Activity_Id 
							from Module_Activities_Mapping mam1 
							join Module_Activities_Mapping mam2 
							on JSON_VALUE(mam1.Mapping_Meta_Data,''$.groupId'') = JSON_VALUE(mam2.Mapping_Meta_Data,''$.groupId'')
							where mam1.Activity_Id = sucs.component_Id)
					) 
		-- quiz 2.0 score compution
		when sucs.component_Type = 2 and (Select Activity_Type_ID from Activities 
			where activity_Id = sucs.Component_Id) = ' + Cast(@newQuizActivityType as varchar(10)) + ' then 
			(Select 
				max(Activity_Score) 
				From Learner_Activity_Completion 
				where user_Id = sucs.user_Id and Activity_Id = sucs.Component_Id)
		when sucs.component_Type = 2 
			and (Select COUNT(Is_Complete) From Learner_Activity_Completion 
			where user_Id = sucs.user_Id 
				and Activity_Id 
				in (select 
						mam2.Activity_Id 
						from Module_Activities_Mapping mam1 
						join Module_Activities_Mapping mam2 
						on JSON_VALUE(mam1.Mapping_Meta_Data,''$.groupId'') = JSON_VALUE(mam2.Mapping_Meta_Data,''$.groupId'')
						where mam1.Activity_Id = sucs.component_Id)
					) > 0 then 100 
			WHEN sucs.component_Type = 7  AND EXISTS(Select Top 1 OJT_Id from OJT where OJT_Id = sucs.Component_Id)
				 THEN
					CASE
					WHEN (Select CAST(JSON_Value(PassSetting_Meta_Data,''$.isGrading'') as BIT) from OJT where OJT_Id = sucs.Component_Id) = 1
						THEN 
							(SELECT CASE WHEN Pass_Percentage IS NULL THEN null ELSE CAST(Pass_Percentage AS float) END FROM OJT_Audience_Summary OAS
								JOIN Evaluations E on E.Evaluation_Entity_Id = OAS.OJT_Id
								JOIN Evaluation_Audiences EA on EA.Evaluation_Id = E.Evaluation_Id AND OAS.Audience_User_Id = EA.Evaluatee_User_Id
								WHERE OAS.OJT_Id = sucs.Component_Id AND OAS.Audience_User_Id = sucs.user_Id AND  EA.Evaluation_Status = 7 )				
					ELSE 
						(SELECT CASE WHEN Completion_Progress IS NULL THEN null ELSE  CAST(Completion_Progress AS float) END FROM OJT_Audience_Summary OAS
								JOIN Evaluations E on E.Evaluation_Entity_Id = OAS.OJT_Id
								JOIN Evaluation_Audiences EA on EA.Evaluation_Id = E.Evaluation_Id AND OAS.Audience_User_Id = EA.Evaluatee_User_Id
								WHERE OAS.OJT_Id = sucs.Component_Id AND OAS.Audience_User_Id = sucs.user_Id AND  EA.Evaluation_Status = 7 )
				 END
				 Else NULL
		end as userPercentage,
		sc.Weightage,sc.Threshold 
		From Scorecard_Components sc
		Inner Join Scorecard_user_component_score sucs on sc.component_Id = sucs.component_Id and sc.ScoreCard_Id = sucs.ScoreCard_Id and sc.Component_Type = sucs.Component_Type '+
		IIF(@assignmentFlow = 3,'  Inner Join Journey_Users ju on ju.user_Id = sucs.user_Id and ju.journey_Id ='+Cast(@journeyId as varchar(10))+' ','')+'
		Where sc.scorecard_Id ='+ Cast(@scorecardId as varchar(10)) +'and sc.component_Type <> 1 '+
		IIF(@assignmentFlow = 3, ' and DATEDIFF(DAY,ju.Launched_Date,GETUTCDATE()) <= '+Cast(@durationDays as varchar(10))+'', '')+''
	
	EXEC(@query)
END

BEGIN
	Insert Into #tblChildElementScore
	Select userId,componentId,componentType,parentComponentId,
	case when userPercentage is null then null else (ISNULL(userPercentage,0)*(ISNULL(weightage,0)/100)) end as userScore,
	Case When ISNULL(userPercentage,0) >= threshold then 'pass' else 'fail' end as result
	From #tblChildElements
END

BEGIN
	Insert Into #tblParentScore
	Select sucs.user_Id,sucs.Component_Id,sucs.Component_Type,
	(Sum(ISNULL(eleScore.Score,0))*(ISNULL(sc.Weightage,0)/100)) as parentScore,
	Case When (Sum(ISNULL(eleScore.Score,0))) >= sc.Threshold then 'pass' else 'fail' end as Result 
	From Scorecard_user_Component_Score sucs
	Inner Join scorecard_Components sc on sc.Component_Id = sucs.component_Id and sc.ScoreCard_Id = sucs.Scorecard_Id and sc.Component_Type = sucs.Component_Type
	Inner Join #tblChildElements ele on ele.parentComponentId = sucs.Component_Id and ele.userId = sucs.User_Id
	Inner Join #tblChildElementScore eleScore on eleScore.componentId = ele.componentId and eleScore.userId = ele.userId 
	where sucs.Scorecard_Id = @scorecardId and sucs.Component_Type = 1 
	group by sucs.user_Id,sucs.Component_Id,sucs.Component_Type,sc.Weightage,sc.Threshold
END

BEGIN
	Update sucs
	Set sucs.Score = eleScore.Score,
	sucs.Pass_Result = eleScore.result,
	sucs.Updated_On = GETUTCDATE()
	From Scorecard_user_component_score sucs
	Inner Join #tblChildElementScore eleScore on eleScore.componentId = sucs.Component_Id and eleScore.userId = sucs.user_Id and eleScore.componentType = sucs.Component_Type
	Where sucs.ScoreCard_Id = @scorecardId

	Update sucs
	Set sucs.Score = parentScore.score,
	sucs.Pass_Result = parentScore.result,
	sucs.Updated_On = GETUTCDATE()
	From Scorecard_user_component_score sucs
	Inner Join #tblParentScore parentScore on sucs.user_Id = parentScore.userId and sucs.Component_Id = parentScore.componentId and parentScore.componentType = sucs.Component_Type
	Where sucs.ScoreCard_Id = @scorecardId and sucs.Component_Type = 1
END

IF EXISTS(Select componentId From #tblChildElements)
BEGIN
	Insert Into #tblJourneyScore
	Select sucs.user_Id,sum(ISNULL(sucs.Score,0)) as journeyScore,
	Case When (Select Cast(Is_Complete as int)  from Journey_user_Summary where journey_Id = @journeyId  and user_Id = sucs.user_Id) = 1 then 1 else 0 end,
	Case when @canCheckThreshold = 'false' then
		Case when (Select Pass_Criteria_Score From Scorecards where Scorecard_Id = @scorecardId) <= (sum(ISNULL(sucs.Score,0))) then 'pass' else 'fail' end else MIN(sucs.Pass_Result) end
	From scorecard_user_component_score sucs
	Join ScoreCard_Components sc on sucs.ScoreCard_Id = sc.ScoreCard_Id and sc.Component_Id = sucs.Component_Id and sc.Component_Type = sucs.Component_Type and sc.Parent_Component_Id = 0
	where sucs.scorecard_Id = @scorecardId 
	group by sucs.user_Id
END

Update sus 
Set sus.Score = #tblJourneyScore.journeyScore,
sus.Is_Final = #tblJourneyScore.isFinal,
sus.Pass_Result = #tblJourneyScore.result,
sus.Updated_On = GETUTCDATE()
From scorecard_user_score sus
Inner join #tblJourneyScore on #tblJourneyScore.userId = sus.user_Id
Where sus.ScoreCard_Id = @scorecardId

END

GO
---- End of Script 1


IF (SELECT CAST(JSON_QUERY(Native_Apps) AS NVARCHAR(MAX)) FROM Organization_Information) IS NOT NULL
	BEGIN
		Update Organization_Information
		SET Native_Apps = JSON_MODIFY(Native_Apps,'$.canHidePreviewLinkPage',CAST(1 AS BIT))
	END
GO
---- End of Script 2
