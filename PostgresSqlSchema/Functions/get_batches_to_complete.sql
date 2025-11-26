CREATE OR REPLACE FUNCTION public.get_batches_to_complete(par_authoruserid integer, par_offset integer, par_rowcount integer, INOUT par_totalcount integer, INOUT p_refcur refcursor, INOUT p_refcur_2 refcursor)
 RETURNS record
 LANGUAGE plpgsql
AS $function$
/* -- End OF SCRIPT 1 */

DECLARE
var_totalCount int; 
BEGIN
   

    SELECT count(1) into var_totalCount
                        from Module_Batches
                        LEFT JOIN Module_Batch_Instructors on Module_Batches.Batch_Id = Module_Batch_Instructors.Batch_Id AND Module_Batch_Instructors.Instructor_User_Id = par_authoruserid
                        WHERE (Created_By = par_authoruserid OR Module_Batch_Instructors.Instructor_User_Id IS NOT NULL)
                                            AND Batch_Status = 2
                        AND Batch_Start_Date IS NOT NULL AND CAST(Batch_Start_Date AS date) = CAST(GETUTCDATE() as date)
                        AND (Batch_MetaData is not null  AND Batch_MetaData is json AND (Batch_MetaData->>'isStrictAdherence')::BOOLEAN= true);
   
        OPEN p_refcur FOR

    Select Modules.Module_Name as moduleName,Modules.Module_ID as moduleId,Module_Batches.Batch_Id as batchId,
                        Batch_Name as batchName,Batch_Start_Date as batchStartDate,Batch_End_Date as batchEndDate,Batch_MetaData as batchMetaData, Batch_Status as batchStatus
                        from Module_Batches
                        JOIN Modules on Module_Batches.Module_Id = Modules.Module_ID
                        LEFT JOIN Module_Batch_Instructors on Module_Batches.Batch_Id = Module_Batch_Instructors.Batch_Id AND Module_Batch_Instructors.Instructor_User_Id = par_authoruserid
                        WHERE (Created_By = par_authoruserid OR Module_Batch_Instructors.Instructor_User_Id IS NOT NULL)
                                            AND Batch_Status = 2
                        AND Batch_Start_Date IS NOT NULL AND CAST(Batch_Start_Date AS date) = CAST(GETUTCDATE() as date)
 AND (Batch_MetaData is not null  AND Batch_MetaData is json AND (Batch_MetaData->>'isStrictAdherence')::BOOLEAN= true)
                        ORDER BY Batch_Start_Date DESC
                        OFFSET par_offset ROWS FETCH NEXT par_rowcount ROWS ONLY;
   
    OPEN p_refcur_2 FOR
    SELECT
        par_totalCount;
END;
$function$
;