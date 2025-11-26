/*Update P
SET Program_Category_Id = 0
From Programs P
WHERE Program_Type = 1 AND Program_Category_Id in (Select value from  Application_Settings
CROSS APPLY OPENJSON(Setting_Value ,'$.skillCategoryIds')
where Setting_Id = 47)*/

