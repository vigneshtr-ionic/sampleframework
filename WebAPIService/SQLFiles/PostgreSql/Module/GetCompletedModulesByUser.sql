SELECT
	ma.Module_ID AS moduleId,
	ma.Completed_On AS completedOn,
	m.Module_Name AS moduleName,
	m.Module_Metadata AS metaData
FROM
	Module_Audiences ma
	INNER JOIN Modules m ON ma.Module_ID = m.Module_ID
WHERE
	ma.User_Id = @userId
	AND ma.Is_Complete = TRUE