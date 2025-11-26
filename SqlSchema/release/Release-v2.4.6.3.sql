

CREATE OR ALTER   FUNCTION [dbo].[GetLearningHoursCompletedOnJourneyByLearner]
 ( @userId INT, @journeyId INT ) 
RETURNS DECIMAL(18,2)
AS
BEGIN
DECLARE @timeSpent DECIMAL(18,2) = 0;

DECLARE @journeyLaunchedDate DATETIME = (SELECT JSON_VALUE(Journey_MetaData,'$.publishedOn') FROM Learner_Journeys where Journey_Id = @journeyId)

DECLARE @UsersSkillsTimeSpent TABLE (
		Skill_ID int, TimeSpent DECIMAL(18,2), TargetLearning DECIMAL(18,2)
	);

INSERT INTO @UsersSkillsTimeSpent
SELECT JSP.Skill_Id, 
dbo.GetLearningHoursCompletedOnSkillByLearner(@userId, JSP.Skill_Id,@journeyLaunchedDate,1,1),-- Mins
JSE.Target_Learning_Hours*60
FROM Journey_Skills_Plan JSP
INNER JOIN Journey_Skill_Enrollments JSE ON JSP.Journey_Id = JSE.Journey_Id and JSP.Skill_Id = JSE.Skill_Id and JSE.User_Id = @userId
WHERE JSP.Journey_Id = @journeyId

SET @timeSpent = (
	SELECT SUM(CASE WHEN TimeSpent > TargetLearning THEN TargetLearning ELSE TimeSpent end ) FROM @UsersSkillsTimeSpent
);

return @timeSpent
END
GO
---- End of Script 1



CREATE or Alter PROCEDURE UpdateCoachingProgress  @coachingIds  NVARCHAR(MAX) = null, @ModuleId int = null,@UserId int = null,@IsDelete bit = 0
AS
BEGIN  
		DECLARE @coachingIdsSet NVARCHAR(MAX) 
		SET @coachingIdsSet = @coachingIds
		IF(@coachingIds is  null)
		BEGIN
			If(@IsDelete = 1)
				BEGIN
					select @coachingIdsSet =  STUFF((SELECT Distinct ',' + Cast(CM.Coaching_Id as nvarchar(max))
																from
																Coaching_Module_Mapping CM
																JOIN Coaching_Sessions CS on CS.Coaching_Id = CM.Coaching_Id 
																Where CM.Module_Id =@ModuleId AND  CS.Is_Completed = 0
																FOR XML PATH(''), TYPE
																).value('.', 'NVARCHAR(MAX)') 
																,1,1,'')
				END
				ELSE
				BEGIN
					select @coachingIdsSet =  STUFF((SELECT Distinct ',' + Cast(CM.Coaching_Id as nvarchar(max))
																from
																Coaching_Module_Mapping CM
																JOIN Coaching_Sessions CS on CS.Coaching_Id = CM.Coaching_Id 
																Where CM.Module_Id =@ModuleId AND  CS.Is_Completed = 0 AND CS.Coachee_User_Id = @userId
																FOR XML PATH(''), TYPE
																).value('.', 'NVARCHAR(MAX)') 
																,1,1,'')
				END


				If(@IsDelete = 1 AND  @ModuleId is not null)
				BEGIN
						Delete From  Coaching_Module_Mapping  where Module_Id = @ModuleId;
						Delete From  KPI_Cohorts_Module_Groups where Module_Id = @ModuleId
				END

		END
CREATE TABLE #tmpCoachingIds
(  
 coachingId int  
)  

CREATE TABLE #tmpCoachingDetails
(  
 coachingId int,  
 modulesCount int,
 modulesCompleted int
)

INSERT INTO #tmpCoachingIds  
Select CAST(value as INT) from string_split(@coachingIdsSet,',')  
  
  INSERT INTO #tmpCoachingDetails
  (coachingId,
  modulesCount,
  modulesCompleted)
  select
  CS.Coaching_Id, 
  COUNT(IsNull(CMM.Module_Id,0)) as moduleCount,
  MIN(IsNull(Cast(MA.Is_Complete as int),0)) as modulesCompleted 
  from Coaching_Sessions CS
  JOIN #tmpCoachingIds tmpCS on CS.Coaching_Id = tmpCS.coachingId
  LEFT Join Coaching_Module_Mapping CMM on CS.Coaching_Id = CMM.Coaching_Id
  Left Join  Module_Audiences MA on MA.Module_ID = CMM.Module_Id AND MA.Is_Complete = 1 AND MA.User_Id = CS.Coachee_User_Id
  Group by CS.Coaching_Id order by CS.Coaching_Id desc


UPDATE Coaching_Sessions Set Is_Completed = 1 FROM Coaching_Sessions CS JOIN #tmpCoachingDetails tmpCS on CS.Coaching_Id = tmpCS.coachingId AND tmpCS.modulesCompleted = 1 AND CS.Is_Completed <> 1

UPDATE Coaching_Sessions Set Is_Completed = 1 FROM Coaching_Sessions CS JOIN #tmpCoachingDetails tmpCS on CS.Coaching_Id = tmpCS.coachingId AND  tmpCS.modulesCount = 0 AND CS.Is_Completed <> 1

END

---- End of Script 2


GO
IF OBJECT_ID('KPI_Cohorts_Module_Groups', 'U') IS NULL
BEGIN 
CREATE TABLE [dbo].[KPI_Cohorts_Module_Groups](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Mapping_Id] [int] NOT NULL,
	[Metric_Id] [int] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Module_Group_Id] [int] NOT NULL,
	[Created_On] [datetime] NULL,
	[Updated_on] [datetime] NOT NULL,
	[Module_Type] [int] NOT NULL
) ON [PRIMARY]
ALTER TABLE [dbo].[KPI_Cohorts_Module_Groups] ADD  DEFAULT (getutcdate()) FOR [Created_On]
END
GO

IF COL_LENGTH('Coaching_Sessions', 'Is_Completed') IS  NULL
BEGIN
ALTER TABLE Coaching_Sessions ADD Is_Completed bit   
END
GO
---- End of Script 3

UPDATE Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.enableHybridClassroom',CAST(0 AS BIT)) WHERE Setting_Id = 42
GO

---- End of Script 4
