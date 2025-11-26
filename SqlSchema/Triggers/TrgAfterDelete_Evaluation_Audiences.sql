CREATE OR ALTER TRIGGER TrgAfterDelete_Evaluation_Audiences ON Evaluation_Audiences
FOR DELETE
AS  

DECLARE @evaluatorUserId INT;
DECLARE @evaluteeUserId INT;
DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluationStatus INT

DECLARE evaluation_audiences_delete_trg_cursor CURSOR LOCAL FOR select Evaluation_Id,Evaluation_Run_Id,Evaluator_User_Id,Evaluatee_User_Id,Evaluation_Status from DELETED

OPEN evaluation_audiences_delete_trg_cursor  
FETCH NEXT FROM evaluation_audiences_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluteeUserId,@evaluationStatus

WHILE @@FETCH_STATUS = 0  
BEGIN
	DELETE FROM Evaluation_Responses where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId and Evaluator_User_Id = @evaluatorUserId and Evaluatee_User_Id = @evaluteeUserId
	UPDATE Evaluation_Runs SET Audience_Count = Audience_Count - 1 WHERE Evaluation_Run_Id = @evaluationRunId and Audience_Count is not null
	IF @evaluationStatus = 1
	BEGIN
		UPDATE Evaluation_Runs SET Audience_Completed = Audience_Completed - 1 WHERE Evaluation_Run_Id = @evaluationRunId and Audience_Completed is not null
	END
	UPDATE E 
	SET E.Target_Criteria = JSON_MODIFY(E.Target_Criteria, '$.selectedUserList', SU.userList)
	FROM Evaluations E 
	OUTER APPLY (
	  SELECT 
		JSON_QUERY('['+STRING_AGG(value, ',')+']') AS userList
	  FROM OPENJSON(JSON_QUERY(E.Target_Criteria, '$.selectedUserList'))
	  WHERE value <> @evaluatorUserId
	) SU
	WHERE 
		E.Evaluation_Id = @evaluationId
		AND ISJSON(E.Target_Criteria) = 1
		AND CAST(JSON_VALUE(E.Target_Criteria, '$.selectedUsers') AS BIT) = 1	
	FETCH NEXT FROM evaluation_audiences_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluteeUserId,@evaluationStatus
END

CLOSE evaluation_audiences_delete_trg_cursor  
DEALLOCATE evaluation_audiences_delete_trg_cursor 

GO