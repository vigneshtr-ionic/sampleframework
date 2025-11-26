
GO
UPDATE OJT SET PassSetting_Meta_Data = JSON_MODIFY(PassSetting_Meta_Data,'$.retryAttemptsCount',CAST(-1 AS INT))
WHERE JSON_VALUE(PassSetting_Meta_Data,'$.retryAttemptsCount') is null

IF COL_LENGTH('OJT_Attempts','Pass_Criteria_Result') is null
BEGIN
  ALTER TABLE OJT_Attempts ADD Pass_Criteria_Result bit null
END

GO

Update OA SET Pass_Criteria_Result= 
		CASE WHEN CAST(JSON_VALUE(O.PassSetting_Meta_Data,'$.isGrading') AS bit) = 1 
			THEN
				CASE 
					WHEN  OA.Score >= (CAST(JSON_VALUE(O.PassSetting_Meta_Data,'$.passCriteria') AS decimal(18,2))/100) * totalScore.Total 
						THEN 1 
						ElSE 0 
				END
	ELSE null		
END
from 
OJT_Attempts OA 
JOIN OJT O on O.OJT_Id = OA.OJT_ID
JOIN Evaluations E on E.Evaluation_Entity_Id = O.OJT_Id 
OUTER APPLY 
(
	Select SUM(EQ.Points) as Total From Evaluation_Questions EQ
	where E.Evaluation_Type = 5 and EQ.Evaluation_Id = E.Evaluation_Id
)totalScore
Where  E.Evaluation_Type = 5

GO