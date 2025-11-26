CREATE OR ALTER PROCEDURE [dbo].[GetBatchesToComplete]  
 @authorUserId INT,
 @offset INT,
@rowCount INT,
 @totalCount INT OUTPUT

AS 
BEGIN
SET @totalCount = (SELECT count(1)
                    from Module_Batches
                    LEFT JOIN Module_Batch_Instructors on Module_Batches.Batch_Id = Module_Batch_Instructors.Batch_Id AND Module_Batch_Instructors.Instructor_User_Id = @authorUserId
                    WHERE (Created_By = @authorUserId OR Module_Batch_Instructors.Instructor_User_Id IS NOT NULL)
					AND Batch_Status = 2
                    AND Batch_Start_Date IS NOT NULL AND CAST(Batch_Start_Date AS date) = CAST(GETUTCDATE() as date) 
                    AND (Batch_MetaData <> '' AND ISJSON(ISNULL(Batch_MetaData,'{}')) = 1 AND CAST(JSON_VALUE(Batch_MetaData,'$.isStrictAdherence') as BIT) = 1));


                    Select Modules.Module_Name as moduleName,Modules.Module_ID as moduleId,Module_Batches.Batch_Id as batchId,
                    Batch_Name as batchName,Batch_Start_Date as batchStartDate,Batch_End_Date as batchEndDate,Batch_MetaData as batchMetaData, Batch_Status as batchStatus
                    from Module_Batches
                    JOIN Modules on Module_Batches.Module_Id = Modules.Module_ID
                    LEFT JOIN Module_Batch_Instructors on Module_Batches.Batch_Id = Module_Batch_Instructors.Batch_Id AND Module_Batch_Instructors.Instructor_User_Id = @authorUserId
                    WHERE (Created_By = @authorUserId OR Module_Batch_Instructors.Instructor_User_Id IS NOT NULL)
					AND Batch_Status = 2
                    AND Batch_Start_Date IS NOT NULL AND CAST(Batch_Start_Date AS date) = CAST(GETUTCDATE() as date) 
                    AND (Batch_MetaData <> '' AND ISJSON(ISNULL(Batch_MetaData,'{}')) = 1 AND CAST(JSON_VALUE(Batch_MetaData,'$.isStrictAdherence') as BIT) = 1)  
                    ORDER BY Batch_Start_Date DESC
                    OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  

					
                    Select @totalCount;
END
