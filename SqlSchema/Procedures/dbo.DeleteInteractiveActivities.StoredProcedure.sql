SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteInteractiveActivities]    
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

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @activityIds +')'

				EXEC DeleteLearnerActivityAnalytics @activityIds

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