SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteQuizActivities]    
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
				INSERT INTO #tempActivities
					SELECT Value from STRING_SPLIT(@activityIds,',')

				DECLARE @whereConditionForQuizActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForQuizActivity_Id = 'WHERE Quiz_ID IN (' + @activityIds +')'

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_ID IN (' + @activityIds +')'
		
				DECLARE @whereConditionForGradeBook_Components NVARCHAR(MAX)      
				SET @whereConditionForGradeBook_Components = 'WHERE Component_Id IN (' + @activityIds +') AND Component_Type = 1'

				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'GradeBook_Components',@whereConditionForGradeBook_Components;
				DELETE GradeBook_Components FROM GradeBook_Components INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Component_Id AND Component_Type = 1

				EXEC InsertToDeletedTable 'Quiz_Participants_Past_Attempts',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Participants_Past_Attempts FROM Quiz_Participants_Past_Attempts INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Participants_Past_Attempts.Quiz_ID

				EXEC InsertToDeletedTable 'Quiz_Participant_Answers_Past_Attempts',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Participant_Answers_Past_Attempts FROM Quiz_Participant_Answers_Past_Attempts INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Participant_Answers_Past_Attempts.Quiz_ID

				EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Participants FROM Quiz_Participants INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Participants.Quiz_ID

				EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Participant_Answers FROM Quiz_Participant_Answers INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Participant_Answers.Quiz_ID

				EXEC InsertToDeletedTable 'Quiz_Question_Objects',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Question_Objects FROM Quiz_Question_Objects INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Question_Objects.Quiz_ID
		
				EXEC InsertToDeletedTable 'Quizzes',@whereConditionForQuizActivity_Id;
				DELETE Quizzes FROM Quizzes INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quizzes.Quiz_ID

				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE Activities FROM Activities INNER JOIN #tempActivities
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