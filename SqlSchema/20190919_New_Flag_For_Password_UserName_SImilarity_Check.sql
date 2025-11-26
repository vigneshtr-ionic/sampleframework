update Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.allowPasswordSimilarityWithUserName', CAST(1 AS BIT))
where setting_Id = 41

update Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.userNamePasswordSimilarityDescription', 'Password has 3 continuous characters from your User ID')
where setting_Id = 41

GO