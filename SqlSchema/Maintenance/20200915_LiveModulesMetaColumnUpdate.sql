BEGIN
with cte as (
select * from modules where module_type = 2  and Module_MetaData is not null and Module_Metadata != '' and ISJSON(Module_MetaData) > 0 and JSON_VALUE(Module_MetaData,'$.moduleCourseType') is null  
)
/*Getting only live V1 modules with module course type as null*/
update cte
  set Module_MetaData =  JSON_MODIFY(Module_MetaData,'$.moduleCourseType',50000) 
  END
GO
/*Updated module course type as 50000 for the v1 live module which already created in the system*/