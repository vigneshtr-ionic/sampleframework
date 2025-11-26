INSERT INTO Evaluation_Audiences
		(
			Evaluation_Id,
			Evaluation_Run_Id,
			Evaluator_User_Id,
			Evaluatee_User_Id,
			Evaluation_Category,
			Evaluation_Status,
			Updated_On
		)
Select 
e.Evaluation_Id,
er.Evaluation_Run_Id,
ma.user_Id,
ma.user_Id,
1,
0,
ma.Published_On
from Module_Audiences ma
JOIN Modules m on ma.Module_ID = m.Module_ID
JOIN Evaluations e on ma.Module_ID = e.Evaluation_Entity_Id
JOIN Evaluation_Runs er on e.Evaluation_Id = er.Evaluation_Id
LEFT JOIN Evaluation_Audiences ea on ma.User_Id = ea.Evaluator_User_Id AND e.Evaluation_Id = ea.Evaluation_Id
WHERE ea.Evaluator_User_Id IS NULL AND m.Module_Type = 1 AND e.Evaluation_Type = 1 -- For now updating audiences for SP only --
GO