UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.showSupportIcon',JSON_QUERY(N'{"learner":false,"trainer":false,"admin":false}'))
WHERE Setting_Id = 42
GO