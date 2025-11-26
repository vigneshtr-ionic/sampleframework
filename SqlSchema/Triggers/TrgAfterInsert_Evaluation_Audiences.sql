CREATE OR ALTER TRIGGER TrgAfterInsert_Evaluation_Audiences ON Evaluation_Audiences
FOR INSERT
AS  

DECLARE @userId INT;
DECLARE @evaluationRunId INT;

DECLARE evaluation_audiences_insert_trg_cursor CURSOR LOCAL FOR select Evaluation_Run_Id,Evaluator_User_Id from INSERTED

OPEN evaluation_audiences_insert_trg_cursor  
FETCH NEXT FROM evaluation_audiences_insert_trg_cursor INTO @evaluationRunId,@userId

WHILE @@FETCH_STATUS = 0  
BEGIN

	UPDATE Evaluation_Runs SET Audience_Count = ISNULL(Audience_Count,0) + 1 WHERE Evaluation_Run_Id = @evaluationRunId
		
	FETCH NEXT FROM evaluation_audiences_insert_trg_cursor INTO @evaluationRunId,@userId
END

CLOSE evaluation_audiences_insert_trg_cursor  
DEALLOCATE evaluation_audiences_insert_trg_cursor 

GO