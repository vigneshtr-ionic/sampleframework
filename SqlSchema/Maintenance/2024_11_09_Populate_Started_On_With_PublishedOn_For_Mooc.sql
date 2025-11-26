UPDATE ma
SET ma.Started_On = ma.Published_On
FROM Module_Audiences ma
INNER JOIN Modules m ON m.Module_Id = ma.Module_ID
INNER JOIN MOOC_Course_Catalog mcc ON m.Module_LessonId = mcc.MOOC_Course_ID
WHERE 
(ma.Is_Complete = 1 OR ma.Completion_Percentage > 0)
AND ma.Started_On IS NULL
AND m.Module_Type = 3;