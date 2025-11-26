-- UPDATE EXISTING Execution_Meta_Data COLUMN TO JSON STRING
UPDATE Lesson_Execution
SET    Execution_Meta_Data = '{"presentUrl":"' + Execution_Meta_Data + '"}'
WHERE  Execution_Meta_Data IS NOT NULL 
AND    LEN(Execution_Meta_Data) > 0 
AND    Execution_Meta_Data NOT LIKE '{%'