UPDATE E 
	SET E.Target_Criteria = JSON_MODIFY(E.Target_Criteria, '$.selectedUserList', validEvaluators.evaluators)
FROM Evaluations E
JOIN 
(
	SELECT 
		E.Evaluation_Id, JSON_QUERY('['+STRING_AGG(EA.Evaluator_User_Id, ',')+']') AS evaluators
	FROM Evaluations E 
	JOIN Evaluation_Audiences EA ON EA.Evaluation_Id = E.Evaluation_Id AND EA.Evaluation_Run_Id = (SELECT MAX(Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = E.Evaluation_Id)
	WHERE 
		E.[Status] = 1 
		AND ISJSON(E.Target_Criteria) = 1
		AND CAST(JSON_VALUE(E.Target_Criteria, '$.selectedUsers') AS BIT) = 1
	GROUP BY E.Target_Criteria, E.Evaluation_Id
	HAVING COUNT(EA.Evaluator_User_Id) <> (SELECT COUNT(*) FROM OPENJSON(JSON_QUERY(E.Target_Criteria, '$.selectedUserList')))
) validEvaluators ON E.Evaluation_Id = validEvaluators.Evaluation_Id