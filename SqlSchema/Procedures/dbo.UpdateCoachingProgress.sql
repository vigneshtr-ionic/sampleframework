SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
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
																Where CM.Module_Id =@ModuleId AND  CS.Is_Completed = 0 AND CS.Is_Coaching_Accepted = 1 AND CS.Coaching_Accepted_Date is not null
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
																Where CM.Module_Id =@ModuleId AND  CS.Is_Completed = 0 AND CS.Coachee_User_Id = @userId  AND CS.Is_Coaching_Accepted = 1 AND CS.Coaching_Accepted_Date is not null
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


UPDATE Coaching_Sessions Set Is_Completed = 1 FROM Coaching_Sessions CS JOIN #tmpCoachingDetails tmpCS on CS.Coaching_Id = tmpCS.coachingId AND tmpCS.modulesCompleted = 1 AND CS.Is_Completed <> 1 AND CS.Is_Coaching_Accepted = 1 AND CS.Coaching_Accepted_Date is not null

UPDATE Coaching_Sessions Set Is_Completed = 1 FROM Coaching_Sessions CS JOIN #tmpCoachingDetails tmpCS on CS.Coaching_Id = tmpCS.coachingId AND  tmpCS.modulesCount = 0 AND CS.Is_Completed <> 1 AND CS.Is_Coaching_Accepted = 1 AND CS.Coaching_Accepted_Date is not null

END
GO

