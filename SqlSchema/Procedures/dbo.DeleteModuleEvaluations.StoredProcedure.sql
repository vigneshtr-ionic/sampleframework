SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleEvaluations]    
 @moduleId NVARCHAR(MAX)
AS  
BEGIN   
	BEGIN TRY      
		BEGIN TRANSACTION		
				DECLARE @moduleEvaluationIds NVARCHAR(MAX) = ''
			
				-- Related Evaluations for the Module
				SET @moduleEvaluationIds =
				(
					SELECT DISTINCT STRING_AGG(Evaluation_Id,',') FROM Evaluations WHERE Evaluation_Entity_Id = @moduleId AND Evaluation_Type=1
				)

				IF(@moduleEvaluationIds IS NOT NULL AND @moduleEvaluationIds <> '')
				BEGIN	
					--DROP TABLE IF EXISTS #tempEvaluations	

					CREATE TABLE #tempEvaluations
					(
						Evaluation_Id INT
					)
		
					INSERT INTO #tempEvaluations
						SELECT Value FROM STRING_SPLIT(@moduleEvaluationIds, ',')
			
					DECLARE @whereConditionForEvaluation_Id NVARCHAR(MAX)   
					
					SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Audiences.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Audiences FROM  Evaluation_Audiences INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id
					
					SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Runs.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					EXEC InsertToDeletedTable 'Evaluation_Runs',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Runs FROM Evaluation_Runs INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id =  Evaluation_Runs.Evaluation_Id

					SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Responses.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Responses FROM Evaluation_Responses INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id =  Evaluation_Responses.Evaluation_Id

					SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Aggregations.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					EXEC InsertToDeletedTable 'Evaluation_Aggregations',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Aggregations FROM Evaluation_Aggregations INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluation_Aggregations.Evaluation_Id

					--Evaluation_Audiences_Import_Deleted Table missing, so skipping adding deletion part
					--SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Audiences_Import.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					--EXEC InsertToDeletedTable 'Evaluation_Audiences_Import',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Audiences_Import FROM Evaluation_Audiences_Import INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluation_Audiences_Import.Evaluation_Id

					--Evaluation_Questions_Deleted Column Mismatch with Evaluation_Questions Table, so skipping adding deletion part
					DELETE Evaluation_Questions FROM Evaluation_Questions INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluation_Questions.Evaluation_Id		

					--Evaluations_Deleted Column Mismatch with Evaluations Table, so skipping adding deletion part
					--SET @whereConditionForEvaluation_Id = 'WHERE Evaluation.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					--EXEC InsertToDeletedTable 'Evaluations',@whereConditionForEvaluation_Id;  
					DELETE Evaluations FROM Evaluations INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluations.Evaluation_Id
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