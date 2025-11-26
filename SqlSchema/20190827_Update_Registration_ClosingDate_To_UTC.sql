Update Module_Batches 
SET Batch_MetaData = JSON_MODIFY(Batch_MetaData,'$.registrationClosingDate',
FORMAT(CONVERT(datetime,SWITCHOFFSET(CONVERT(datetimeoffset,JSON_VALUE(Batch_MetaData,'$.registrationClosingDate')),'-05:30')),'yyyy-MM-ddTHH:mm:ss.fffZ'))
where 
Batch_MetaData IS NOT NULL
AND Batch_MetaData <> '' 
AND Batch_MetaData LIKE '%registrationClosingDate%'
AND JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') != '' 
AND JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') IS NOT NULL
GO