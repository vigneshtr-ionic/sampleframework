Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.journeyPushedToLearnerEvent','') 
where Setting_Id = 21 and Setting_Value IS NOT NULL AND Setting_Value != ''