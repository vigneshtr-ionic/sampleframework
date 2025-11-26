SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteVideoActivities]    
 @activityIds NVARCHAR(MAX)
AS  
BEGIN      
	BEGIN TRY      
		BEGIN TRANSACTION
			IF(@activityIds IS NOT NULL AND @activityIds <> '')
			BEGIN		
				--DROP TABLE IF EXISTS #tempActivities					
				CREATE TABLE #tempActivities
				(
					Activity_ID INT
				)

				--DROP TABLE IF EXISTS #tempQuestions				
				CREATE TABLE #tempQuestions
				(
					Question_Id INT
				)

				INSERT INTO #tempActivities
					SELECT Value from STRING_SPLIT(@activityIds,',')

				DECLARE @QuestionIds NVARCHAR(MAX) = ''
				DECLARE @VIDEO_CONTEXT_TYPE INT = 1 

				-- Related QuestionId for the Activities
				SET @QuestionIds =
				(
					SELECT DISTINCT STRING_AGG(Question_Id,',') FROM Question_Collection INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Question_Context_Id AND Question_Context_Type = @VIDEO_CONTEXT_TYPE
				)		

				INSERT INTO #tempQuestions
					SELECT Value from STRING_SPLIT(@QuestionIds,',')

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @activityIds +')'
			
				DECLARE @whereConditionForQuestionId NVARCHAR(MAX)      
				SET @whereConditionForQuestionId = 'WHERE Question_Id IN (' + @QuestionIds +')'

				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForQuestionId;
				DELETE Question_User_Responses FROM Question_User_Responses INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_User_Responses.Question_Id
	
				EXEC InsertToDeletedTable 'Question_Collection',@whereConditionForQuestionId;
				DELETE Question_Collection FROM Question_Collection INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_Collection.Question_Id

				EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForActivity_Id;
				DELETE Activity_View_Log FROM Activity_View_Log INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Activity_View_Log.Activity_Id
				
				EXEC InsertToDeletedTable 'Document_Activity_Details',@whereConditionForActivity_Id;    
				DELETE Document_Activity_Details FROM Document_Activity_Details INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Document_Activity_Details.Activity_Id

				EXEC InsertToDeletedTable 'Document_Activity_Pages',@whereConditionForActivity_Id;    
				DELETE Document_Activity_Pages FROM Document_Activity_Pages INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Document_Activity_Pages.Activity_Id		
				
				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE #tempActivities FROM Activities INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Activities.Activity_ID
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