CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentFeedbackList]
    @EvaluatorId INT,
    @offset INT,
    @fetchCount INT,  
    @searchText NVARCHAR(MAX),
    @orderBy NVARCHAR(MAX),
    @orderByType NVARCHAR(MAX),
    @isHistory BIT
AS
BEGIN

SET @searchText =  REPLACE(@searchText,'''','''''')

--DROP TABLE IF EXISTS #tblAssessmentDetails

CREATE TABLE #tblAssessmentDetails
(
    assessmentId INT,
    assessmentName NVARCHAR(MAX),
    moduleName NVARCHAR(MAX),
    reporteesEvaluated INT,
    reporteesAttempted INT
)

INSERT INTO #tblAssessmentDetails
SELECT 
    ass.Assignment_Id AS assessmentId,
    a.Activity_Name as assessmentName,
    m.Module_Name AS moduleName,
    COUNT(CASE WHEN apm.Is_Evaluated = 1 THEN 1 END) AS reporteesEvaluated,
    COUNT(ap.Participant_User_Id) AS reporteesAttempted
FROM Assignments ass 
JOIN Activities a ON a.Activity_Id = ass.Assignment_Id
JOIN Assignment_Participants ap ON ass.Assignment_Id = ap.Assignment_Id
JOIN Module_Activities_Mapping mam ON mam.Activity_ID = ap.Assignment_Id
JOIN Modules m ON m.Module_ID = mam.Module_ID
JOIN Assignment_Participants_Metadata apm ON ap.Assignment_Id = apm.Assignment_Id 
                                        AND ap.Participant_User_Id = apm.Participant_User_Id
WHERE ISJSON(ass.Grading_Settings) = 1
AND CAST(JSON_VALUE(ass.Grading_Settings,N'$.allowGrading') AS BIT) = 1
AND apm.Evaluator_Id = @EvaluatorId
AND a.Activity_Type_Id = 2 
AND ap.Participant_Status > 1
GROUP BY ass.Assignment_Id, m.Module_Name, a.Activity_Name

IF @isHistory = 0 
BEGIN
    SELECT COUNT(1)
    FROM #tblAssessmentDetails tad
    where reporteesAttempted > reporteesEvaluated
    AND (@searchText IS NULL OR assessmentName LIKE '%'+@searchText+'%')

    DECLARE @feedbackQuery NVARCHAR(MAX)='SELECT 
        assessmentId,
        assessmentName,
        moduleName,
        reporteesAttempted,
        reporteesEvaluated
    FROM #tblAssessmentDetails tad
    where reporteesAttempted > reporteesEvaluated
    '+IIF(@searchText IS NULL,' ','AND assessmentName LIKE ''%'+ISNULL(@searchText, '')+'%''')+'
    GROUP BY assessmentId,assessmentName,moduleName,reporteesAttempted,reporteesEvaluated
    ORDER BY ' + @orderBy + ' ' + ISNULL(@orderByType,'ASC ') + '
    OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
    FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
    '

    EXEC (@feedbackQuery)
END  
ELSE
BEGIN
    SELECT COUNT(1)
    FROM #tblAssessmentDetails tad
    where reporteesAttempted = reporteesEvaluated
    AND (@searchText IS NULL OR assessmentName LIKE '%'+@searchText+'%')

    DECLARE @historyQuery NVARCHAR(MAX)='SELECT 
        assessmentId,
        assessmentName,
        moduleName,
        reporteesAttempted,
        reporteesEvaluated,
        max(apm.Updated_On) as lastEvaluatedOn
    FROM #tblAssessmentDetails tad
    JOIN Assignment_Participants_Metadata apm ON apm.Assignment_Id = tad.assessmentId
    JOIN Question_Collection qc ON qc.Question_Context_Id = tad.assessmentId
    JOIN Question_User_Responses qur ON qur.Question_Id = qc.Question_Id
    where reporteesAttempted = reporteesEvaluated
    AND apm.Evaluator_Id = '+CAST(@EvaluatorId AS VARCHAR(10))+'
    '+IIF(@searchText IS NULL,' ','AND assessmentName LIKE ''%'+ISNULL(@searchText, '')+'%''')+'
    GROUP BY assessmentId,assessmentName,moduleName,reporteesAttempted,reporteesEvaluated
    ORDER BY ' + @orderBy + ' ' + ISNULL(@orderByType,'ASC ') + '
    OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
    FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
    '

    EXEC (@historyQuery)
END

END

GO
