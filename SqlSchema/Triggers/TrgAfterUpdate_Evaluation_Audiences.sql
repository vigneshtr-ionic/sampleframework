SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER TRIGGER TrgAfterUpdate_Evaluation_Audiences ON Evaluation_Audiences
FOR UPDATE
AS  

DECLARE @userId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluationStatus INT
DECLARE @oldEvaluationStatus INT

DECLARE evaluation_audiences_update_trg_cursor CURSOR LOCAL FOR 
select INSERTED.Evaluation_Run_Id,INSERTED.Evaluator_User_Id,INSERTED.Evaluation_Status,DELETED.Evaluation_Status 
from 
INSERTED
INNER JOIN DELETED ON 
INSERTED.Evaluation_Id = DELETED.Evaluation_Id AND
INSERTED.Evaluation_Run_Id = DELETED.Evaluation_Run_Id AND
INSERTED.Evaluator_User_Id = DELETED.Evaluator_User_Id AND
INSERTED.Evaluatee_User_Id = DELETED.Evaluatee_User_Id

OPEN evaluation_audiences_update_trg_cursor  
FETCH NEXT FROM evaluation_audiences_update_trg_cursor INTO @evaluationRunId,@userId,@evaluationStatus,@oldEvaluationStatus

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF @evaluationStatus = 1 and @oldEvaluationStatus = 0
	BEGIN
		UPDATE Evaluation_Runs SET Audience_Completed = ISNULL(Audience_Completed,0) + 1 WHERE Evaluation_Run_Id = @evaluationRunId
	END
	ELSE IF @evaluationStatus = 0 and @oldEvaluationStatus = 1
	BEGIN
		UPDATE Evaluation_Runs SET Audience_Completed = ISNULL(Audience_Completed,1) - 1 WHERE Evaluation_Run_Id = @evaluationRunId
	END
		
	FETCH NEXT FROM evaluation_audiences_update_trg_cursor INTO @evaluationRunId,@userId,@evaluationStatus,@oldEvaluationStatus
END

CLOSE evaluation_audiences_update_trg_cursor  
DEALLOCATE evaluation_audiences_update_trg_cursor  

GO