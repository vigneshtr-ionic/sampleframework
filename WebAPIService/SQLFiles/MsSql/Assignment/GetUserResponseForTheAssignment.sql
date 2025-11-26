-- Create temporary table to store allowed user IDs
CREATE TABLE #tblAllowedUserIds
(
    User_Id INT
);

-- Insert allowed user IDs into the temporary table
INSERT INTO #tblAllowedUserIds
SELECT User_Id 
FROM dbo.GetAllowedUserIdsForAdminAccess(@EvaluatorId);

-- Declare a variable to count the number of allowed user IDs
DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds);

-- Declare and build the dynamic SQL query
DECLARE @scoreSheetQuery NVARCHAR(MAX) = N'
    SELECT DISTINCT 
        qu.User_Id AS userId, 
        U.Display_Name AS userName, 
        qu.Question_Id AS questionId,
        qu.User_Response_MetaData AS userResponseMeta 
    FROM 
        Question_User_Responses qu 
    INNER JOIN 
        Question_Collection qc ON qu.Question_Id = qc.Question_Id
    INNER JOIN 
        Users U ON U.User_Id = qu.User_Id
    INNER JOIN 
        Assignment_Participants_Metadata apm ON apm.Assignment_Id = ' + CAST(@AssignmentId AS VARCHAR(10)) + ' AND apm.Participant_User_Id = qu.User_Id
    ' + IIF(@allowedUserIdsForAdminAccessCount > 0, N'JOIN #tblAllowedUserIds aui ON qu.User_Id = aui.User_Id ', ' ') + '
    WHERE 
        qc.Question_Context_Id = ' + CAST(@AssignmentId AS VARCHAR(10)) + '
        AND apm.Evaluator_Id = ' + CAST(@EvaluatorId AS VARCHAR(10)) + ';';

-- Execute the dynamic SQL query
EXEC(@scoreSheetQuery);
