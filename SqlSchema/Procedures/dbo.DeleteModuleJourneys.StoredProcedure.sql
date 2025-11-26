SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleJourneys]    
 @moduleId NVARCHAR(MAX)
AS  
BEGIN 
	BEGIN TRY      
		BEGIN TRANSACTION		
				--DROP TABLE IF EXISTS #tempJourneys
				CREATE TABLE #tempJourneys
				(
					Journey_Id INT
				)
			
				DECLARE @whereConditionForModule_Id NVARCHAR(MAX)      
				SET @whereConditionForModule_Id = 'WHERE Module_Id = ' + @moduleId

				--Delete the module from Journeys	
				INSERT INTO #tempJourneys
				Select DISTINCT Journey_Id as journeyId from Journey_Mandatory_Learning Where Learning_Item_Id = @moduleId and Learning_Item_Type = 1 
      
				DECLARE @JourneyModuleKeys NVARCHAR(MAX) = ''

				-- Related JourneyModules for the Modules
				SET @JourneyModuleKeys =
				(
					SELECT DISTINCT STRING_AGG(Journey_Module_Key,',') FROM Journey_Modules WHERE Module_ID = @moduleId
				)		

				DECLARE @whereConditionForJourneyModuleKeys NVARCHAR(MAX)      
				SET @whereConditionForJourneyModuleKeys = 'WHERE Journey_Module_Key IN (' + @JourneyModuleKeys +')'

				EXEC InsertToDeletedTable 'Journey_User_Module_Sequencing',@whereConditionForJourneyModuleKeys;  
				DELETE Journey_User_Module_Sequencing FROM Journey_User_Module_Sequencing INNER JOIN Journey_Modules 
					ON Journey_Modules.Journey_Module_Key = Journey_User_Module_Sequencing.Journey_Module_Key
					WHERE Journey_Modules.Module_ID = @moduleId

				EXEC InsertToDeletedTable 'Journey_Modules',@whereConditionForModule_Id;      
				DELETE FROM Journey_Modules WHERE Module_ID = @moduleId
			
	COMMIT TRANSACTION      
END TRY      
BEGIN CATCH      
 IF(@@TRANCOUNT > 0)      
  ROLLBACK TRANSACTION;      
 THROW      
END CATCH      
      
END

GO