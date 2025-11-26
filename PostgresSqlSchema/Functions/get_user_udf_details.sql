CREATE OR REPLACE FUNCTION public.get_user_udf_details(par_userids text)
 RETURNS TABLE(fieldid integer, fieldname character varying, fieldvalue text, fieldtype character varying, userid integer)
 LANGUAGE plpgsql
 PARALLEL SAFE
AS $function$

declare
  
begin
      
	  drop table if exists t$udf_feilds ;
	  	drop table if exists t$tbluserids;
   
   
    create temporary table t$tbluserids
    (user_id integer);
	 create temporary table t$udf_feilds
    (user_id integer,field_id int, field_value text );
   	
    insert into t$tbluserids   select value from string_split(par_userids,',');
	insert into t$udf_feilds   select user_fields_view.* from user_fields_view join t$tbluserids on t$tbluserids.user_id= user_fields_view.user_id;
   
   

return query
select
organisation_meta_data_definitions.field_id,
field_name as fieldname,
field_value as fieldvalue,
field_type as fieldtype,
t$udf_feilds.user_id as userid
from organisation_meta_data_definitions
	left join t$udf_feilds  on organisation_meta_data_definitions.field_id = t$udf_feilds.field_id
	inner join t$tbluserids on t$udf_feilds.user_id = t$tbluserids.user_id; 
	drop table if exists t$tbluserids;
	drop table if exists t$udf_feilds;

end;
$function$
;