/****** Object:  StoredProcedure [dbo].[GetAssessmentPendingFeedbackCount]    Script Date: 03/04/2023 10:45:56 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetAssessmentPendingFeedbackCount]
(
	@EvaluatorId INT
)
AS
BEGIN  
    SELECT 
        COUNT(DISTINCT ass.Assignment_Id)
    FROM Assignments ass 
    JOIN Assignment_Participants ap ON ass.Assignment_Id = ap.Assignment_Id
    JOIN Assignment_Participants_Metadata apm ON ap.Assignment_Id = apm.Assignment_Id 
                                            AND ap.Participant_User_Id = apm.Participant_User_Id
    WHERE ISJSON(ass.Grading_Settings) = 1
    AND CAST(JSON_VALUE(ass.Grading_Settings, N'$.allowGrading') AS BIT) = 1
    AND apm.Evaluator_Id = @EvaluatorId
    AND apm.Is_Evaluated = 0
    AND ap.Participant_Status > 1  
END
GO
