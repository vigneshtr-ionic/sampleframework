CREATE OR ALTER VIEW Module_Trainers_View AS 
SELECT 
	Module_Id, 
	'presenter' as Trainer_Type,
	JSON_Value(Module_Metadata, '$.sessionPresenterId') AS Trainer_Id
from Modules where Module_Type = 2 and Module_Metadata IS NOT NULL and LEN(Module_Metadata ) > 0

UNION

select 
	m.module_id, 
	'moderator' as Trainer_Type, 
	u.User_Id 
from modules m
cross apply 
openjson(m.Module_Metadata, '$.moderators') as meta
inner join users u
on u.user_id = meta.[value]
where m.module_type = 2 and m.Module_Metadata IS NOT NULL and LEN(m.Module_Metadata ) > 0

UNION

SELECT 
	Module_Id, 
	'privateauthor' as Trainer_Type,
	Module_Author AS Trainer_Id
from Modules where Module_Metadata IS NOT NULL and LEN(Module_Metadata ) > 0
AND CAST(JSON_Value(Module_Metadata, '$.isPrivate') AS BIT) = 1