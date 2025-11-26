/****** Object:  StoredProcedure [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]    Script Date: 20-09-2019 18:26:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER   PROCEDURE [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]
 @ModuleId INT  
AS  
BEGIN

	/**
	this procedure recomputes:
	- Learner_Module_Summary table - Completed_Activities count
	- Module_Audiences table - Percentage_Completion column using activity counts - completed / total
	- Module_Audiences table - Is_Complete column using mandatory activity counts - mandatory-completed / mandatory-total
	For all users in a module
	*/

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT);
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory 
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT = 0;
  SELECT @TotalActivitiesCount = COUNT(*) FROM @tblModuleActivityIds;

  DECLARE @MandatoryActivitiesCount INT;
  SELECT  @MandatoryActivitiesCount = COUNT(*) FROM @tblModuleActivityIds WHERE Is_Mandatory = 1;

 
  IF(@TotalActivitiesCount > 0)
  BEGIN
 -- Update all Learner_Module_Summary Records
  UPDATE Learner_Module_Summary
  SET    Learner_Module_Summary.Completed_Activities = DATA.Completed_Activities_Count,
         Updated_On = GETUTCDATE()
  FROM   Learner_Module_Summary
  INNER JOIN (
	  SELECT   User_Id, COUNT(*) AS Completed_Activities_Count 
	  FROM     Learner_Activity_Completion
	  WHERE    Activity_ID IN (SELECT Activity_Id FROM @tblModuleActivityIds)
	  AND      Is_Complete = 1
	  GROUP BY User_Id
  ) DATA ON DATA.User_Id = Learner_Module_Summary.User_Id
  WHERE Learner_Module_Summary.Module_Id = @ModuleId;
  
  
  -- Update all MOdule_Audience Records
  UPDATE Module_Audiences
  SET    Module_Audiences.Completion_Percentage = (
			CASE 
				WHEN @TotalActivitiesCount = 0 THEN 0
				ELSE 100 * (CAST (DATA.Completed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
			END
		 ),
		 Module_Audiences.Is_Complete = (
			CASE
				WHEN @MandatoryActivitiesCount > 0 THEN
					CASE 
						WHEN @MandatoryActivitiesCount = DATA.Completed_Mandatory_Activities_Count THEN 1 ELSE 0
					END
				ELSE
					CASE 
						WHEN @TotalActivitiesCount = DATA.Completed_Activities_Count THEN 1 ELSE 0
					END
			END
		 ),
		 Module_Audiences.Completed_On = (
			CASE
				-- if module was complete and is to be marked incomplete
				WHEN Module_Audiences.Is_Complete = 1 AND (
					CASE
						WHEN @MandatoryActivitiesCount > 0 THEN
							CASE 
								WHEN @MandatoryActivitiesCount = DATA.Completed_Mandatory_Activities_Count THEN 1 ELSE 0
							END
						ELSE
							CASE 
								WHEN @TotalActivitiesCount = DATA.Completed_Activities_Count THEN 1 ELSE 0
							END
					END
				) = 0
				THEN NULL

				-- if module was NOT complete and is to be marked complete
				WHEN Module_Audiences.Is_Complete = 0 AND (
					CASE
						WHEN @MandatoryActivitiesCount > 0 THEN
							CASE 
								WHEN @MandatoryActivitiesCount = DATA.Completed_Mandatory_Activities_Count THEN 1 ELSE 0
							END
						ELSE
							CASE 
								WHEN @TotalActivitiesCount = DATA.Completed_Activities_Count THEN 1 ELSE 0
							END
					END
				) = 1
				THEN DATA.Recent_Activity_Completed_On

				-- Else leave as-is
				ELSE Module_Audiences.Completed_On
			END
		 ),
         Updated_On = GETUTCDATE()
  FROM   Module_Audiences
  INNER JOIN (
	  SELECT      COMP.User_Id, 
	              MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				  COUNT(COMP.Activity_Id) AS Completed_Activities_Count,
				  SUM (CASE WHEN IDS.Is_Mandatory = 1 THEN 1 ELSE 0 END) AS Completed_Mandatory_Activities_Count
	  FROM        Learner_Activity_Completion COMP
	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	  WHERE       COMP.Is_Complete = 1
	  GROUP BY    User_Id
  ) DATA ON DATA.User_Id = Module_Audiences.User_Id
  WHERE Module_Audiences.Module_Id = @ModuleId;

  END

  ELSE
  BEGIN

   -- Update all MOdule_Audience Records
   UPDATE Module_Audiences
	SET Module_Audiences.Completion_Percentage = 0,
	    Module_Audiences.Is_Complete = 0,
		Module_Audiences.Completed_On = NULL,
		Updated_On = GETUTCDATE()
		WHERE Module_Audiences.Module_Id = @ModuleId;

   -- Update all Learner_Module_Summary Records
   UPDATE Learner_Module_Summary 
   SET Learner_Module_Summary.Completed_Activities = 0
   WHERE Learner_Module_Summary.Module_Id = @ModuleId;

  END  

END  