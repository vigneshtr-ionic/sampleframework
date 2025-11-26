SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteAssignmentActivities]    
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
				DECLARE @ASSIGNMENT_CONTEXT_TYPE INT = 2

				-- Related QuestionId for the Activities
				SET @QuestionIds =
				(
					SELECT DISTINCT STRING_AGG(Question_Id,',') FROM Question_Collection INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Question_Context_Id AND Question_Context_Type = @ASSIGNMENT_CONTEXT_TYPE
				)		

				INSERT INTO #tempQuestions
					SELECT Value from STRING_SPLIT(@QuestionIds,',')

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @activityIds +')'

				DECLARE @whereConditionForAssignmentActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForAssignmentActivity_Id = 'WHERE Assignment_Id IN (' + @activityIds +')'

				DECLARE @whereConditionForQuestionId NVARCHAR(MAX)      
				SET @whereConditionForQuestionId = 'WHERE Question_Id IN (' + @QuestionIds +')'

				DECLARE @whereConditionForGradeBook_Components NVARCHAR(MAX)      
				SET @whereConditionForGradeBook_Components = 'WHERE Component_Id IN (' + @activityIds +') AND Component_Type = 1'

				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'GradeBook_Components',@whereConditionForGradeBook_Components;
				DELETE GradeBook_Components FROM GradeBook_Components INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Component_Id AND Component_Type = 1

				EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForQuestionId;
				DELETE Question_User_Responses FROM Question_User_Responses INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_User_Responses.Question_Id
				
				EXEC InsertToDeletedTable 'Question_Collection',@whereConditionForQuestionId;
				DELETE Question_Collection FROM Question_Collection INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_Collection.Question_Id

				EXEC InsertToDeletedTable 'Assignment_Rubrics',@whereConditionForQuestionId;
				DELETE Assignment_Rubrics FROM Assignment_Rubrics INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Assignment_Rubrics.Question_Id
				
				EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForAssignmentActivity_Id;
				DELETE Assignment_Participants FROM Assignment_Participants INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Assignment_Participants.Assignment_Id

				EXEC InsertToDeletedTable 'Assignments',@whereConditionForAssignmentActivity_Id;
				DELETE Assignments FROM Assignments INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Assignment_Id
				
				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE Activities FROM Activities INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Activities.Activity_ID

				DELETE Assignment_Participants_Metadata FROM Assignment_Participants_Metadata INNER JOIN #tempActivities 
		        	ON #tempActivities.Activity_ID = Assignment_Participants_Metadata.Assignment_Id
					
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