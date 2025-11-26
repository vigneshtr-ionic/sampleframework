SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleActivities]    
 @moduleActivityIds NVARCHAR(MAX)
AS  
BEGIN      
	BEGIN TRY      
	 BEGIN TRANSACTION      
		
		--ActivityType
		DECLARE @ActivityType_DIGITALWHITEBOARD INT = 1
		DECLARE @ActivityType_ASSIGNMENT INT = 2
		DECLARE @ActivityType_QUIZ INT = 3 
		DECLARE @ActivityType_VIDEO INT = 8
		DECLARE @ActivityType_INTERACTIVE INT = 9
		DECLARE @ActivityType_FLASHCARD INT = 12
	
		--DROP TABLE IF EXISTS #tempActivityDetails	

		CREATE TABLE #tempActivityDetails
		(
			Activity_ID INT,
			Activity_Type INT
		)

		IF(@moduleActivityIds IS NOT NULL AND @moduleActivityIds <> '')
		BEGIN
			DECLARE @QuizActivityIds NVARCHAR(MAX) = ''
			DECLARE @AssignmentActivityIds NVARCHAR(MAX) = ''
			DECLARE @FlashCardActivityIds NVARCHAR(MAX) = ''
			DECLARE @VideoActivityIds NVARCHAR(MAX) = ''
			DECLARE @DocumentActivityIds NVARCHAR(MAX) = ''
			DECLARE @InteractiveActivityIds NVARCHAR(MAX) = ''
			DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
		
			INSERT INTO #tempActivityDetails
			SELECT Activities.Activity_ID, Activities.Activity_Type_ID 
				FROM Activities WHERE Activities.Activity_ID IN (SELECT Value from STRING_SPLIT(@moduleActivityIds,','))

			SET @QuizActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',') FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_QUIZ)
			SET @AssignmentActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_ASSIGNMENT)
			SET @FlashCardActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_FLASHCARD)
			SET @VideoActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_VIDEO)
			SET @DocumentActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_DIGITALWHITEBOARD)
			SET @InteractiveActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_INTERACTIVE)
			
			IF(@QuizActivityIds IS NOT NULL AND @QuizActivityIds <> '') 
				EXEC DeleteQuizActivities @QuizActivityIds
			IF(@AssignmentActivityIds IS NOT NULL AND @AssignmentActivityIds <> '') 
				EXEC DeleteAssignmentActivities @AssignmentActivityIds
			IF(@FlashCardActivityIds IS NOT NULL AND @FlashCardActivityIds <> '') 
				EXEC DeleteFlashCardActivities @FlashCardActivityIds
			IF(@VideoActivityIds IS NOT NULL AND @VideoActivityIds <> '') 
				EXEC DeleteVideoActivities @VideoActivityIds
			IF(@DocumentActivityIds IS NOT NULL AND @DocumentActivityIds <> '') 
				EXEC DeleteDocumentActivities @DocumentActivityIds
			IF(@InteractiveActivityIds IS NOT NULL AND @InteractiveActivityIds <> '') 
				EXEC DeleteInteractiveActivities @InteractiveActivityIds

			--For All ActivityIds		
			SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @moduleActivityIds +')'
			EXEC DeleteLearnerActivityAnalytics @moduleActivityIds
			
			EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
			DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivityDetails
					ON #tempActivityDetails.Activity_ID = Module_Activities_Mapping.Activity_ID

			EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
			DELETE Activities FROM Activities INNER JOIN #tempActivityDetails
					ON #tempActivityDetails.Activity_ID = Activities.Activity_ID
		END
	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH    
END

GO
  
