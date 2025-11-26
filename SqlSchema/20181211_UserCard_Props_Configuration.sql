
update Application_Settings 
set Setting_Value = JSON_MODIFY(Setting_Value,'$.userCardProps', JSON_QUERY('{"fieldIds": [], "userProps": []}'))  where Setting_Id =  18
Go
