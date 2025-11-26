UPDATE Modules 

SET

  Modules.Module_Metadata = JSON_MODIFY(Modules.Module_Metadata, '$.targetAudienceFor', DATASET.targetAudienceFor)

FROM Modules

INNER JOIN (Select module_id,

 case 

		when Module_Auto_PUblish  = 1 AND Allow_Self_Enrollment = 1 And (select count(*) from Module_User_Defined_Field_Associations where module_id = m.module_id) > 0 then 3

		when Module_Auto_PUblish  = 1 AND Allow_Self_Enrollment = 0 And (select count(*) from Module_User_Defined_Field_Associations where module_id = m.module_id) > 0 then  2

		when Module_Auto_PUblish  = 0 AND Allow_Self_Enrollment = 1 And (select count(*) from Module_User_Defined_Field_Associations where module_id = m.module_id) > 0 then 1

		when Module_Auto_PUblish  = 0 AND Allow_Self_Enrollment = 0 And (select count(*) from Module_User_Defined_Field_Associations where module_id = m.module_id) > 0 then 0

		when Module_Auto_PUblish  = 1 AND Allow_Self_Enrollment = 1 And (select count(*) from Module_User_Defined_Field_Associations where module_id = m.module_id) = 0 then 0

		when Module_Auto_PUblish  = 1 AND Allow_Self_Enrollment = 0 And (select count(*) from Module_User_Defined_Field_Associations where module_id = m.module_id) = 0 then 0

		when Module_Auto_PUblish  = 0 AND Allow_Self_Enrollment = 1  And (select count(*) from Module_User_Defined_Field_Associations where module_id = m.module_id) = 0 then 0

		when Module_Auto_PUblish  = 0 AND Allow_Self_Enrollment = 0  And (select count(*) from Module_User_Defined_Field_Associations where module_id = m.module_id) = 0 then 0
end as targetAudienceFor 

   from Modules m where Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0 

   AND JSON_VALUE(Module_Metadata, '$.targetAudienceFor') IS NUll AND Module_Type = 1) DATASET

ON Modules.Module_ID = DATASET.Module_ID

WHERE  Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0 

AND JSON_VALUE(Module_Metadata, '$.targetAudienceFor') IS NUll

AND Module_Type = 1
