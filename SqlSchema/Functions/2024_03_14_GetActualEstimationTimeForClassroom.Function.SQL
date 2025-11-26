CREATE OR ALTER FUNCTION [dbo].[GetActualEstimationTimeForClassroom]    
(      
    @moduleId INT,       
    @userId INT     
)    
RETURNS decimal(18,2)    
AS    
BEGIN            
    --This Function will calculate the Estimated duration of ILT module.
    --if user is associated with the batch in a module and if the batch is completed then it will be calculated
    DECLARE @TotalEstimation DECIMAL(18,2);         
    DECLARE @BatchStatus INT = 3; -- Only Batch which are marked as completed 
    
    -- Maintain the same CTE structure as original, just replace JSON parsing with table lookup
    WITH cteUserAttendance AS (
        SELECT DISTINCT mam.Module_Id, mam.Batch_Id
        FROM Modules MM 
        INNER JOIN Module_Audience_Metadata mam ON MM.Module_ID = mam.Module_Id 
                                                AND mam.User_Id = @userId
        WHERE mam.Module_Id = @moduleId 
          AND mam.Batch_Id IS NOT NULL
    )          
    
    SELECT @TotalEstimation = ISNULL(
        SUM(
            CASE
                WHEN bs.Module_SessionRecord_Id IS NOT NULL THEN CAST((DATEDIFF(SECOND, Session_Start_Date, Session_End_Date)) as decimal(18,2)) / 60
                ELSE CAST((DATEDIFF(SECOND, Batch_Start_Date, Batch_End_Date))as decimal(18,2)) / 60                 
            END
        ),
        0
    )
    FROM
        Module_Batches mb
    JOIN cteUserAttendance ON cteUserAttendance.Batch_Id = mb.Batch_Id AND cteUserAttendance.Module_ID = mb.Module_Id
    LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id AND mb.Module_Id = bs.Module_Id AND cteUserAttendance.Batch_Id = bs.Batch_id
    WHERE
        mb.Module_Id = @moduleId
        AND mb.Batch_Status = @BatchStatus;

    RETURN @TotalEstimation
END;
GO