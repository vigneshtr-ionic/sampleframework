CREATE OR ALTER   PROCEDURE [dbo].[DeleteLearnerActivityAnalytics]
	@activityIds NVARCHAR(max)
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		DECLARE @tblActivityIds TABLE (Id INT identity(1,1),Activity_Id INT NOT NULL) 
		INSERT INTO @tblActivityIds SELECT cast(Item as INT) FROM  UTIL_SplitString(@activityIds, ',') 

		DECLARE @whereCondition NVARCHAR(MAX)
		SET @whereCondition = 'WHERE Activity_Id IN (' + @activityIds + ')'

		EXEC InsertToDeletedTable 'Learner_Activity_Analytics',@whereCondition
		DELETE FROM Learner_Activity_Analytics WHERE Activity_Id IN (SELECT Activity_Id FROM @tblActivityIds)
		
		EXEC InsertToDeletedTable 'Learner_Activity_Completion',@whereCondition
		DELETE FROM Learner_Activity_Completion WHERE Activity_Id IN (SELECT Activity_Id FROM @tblActivityIds)
		
		EXEC InsertToDeletedTable 'Participant_Activity_Engagement_Analytics',@whereCondition
		DELETE FROM Participant_Activity_Engagement_Analytics WHERE Activity_Id IN (SELECT Activity_Id FROM @tblActivityIds)

		EXEC InsertToDeletedTable 'Activity_View_Log',@whereCondition
		DELETE FROM Activity_View_Log WHERE Activity_Id IN (SELECT Activity_Id FROM @tblActivityIds)
		
	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

