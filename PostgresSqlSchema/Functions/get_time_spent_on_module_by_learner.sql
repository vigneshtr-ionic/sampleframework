CREATE OR REPLACE FUNCTION public.get_time_spent_on_module_by_learner(par_userid integer, par_moduleid integer)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
declare
    var_timezone varchar(50) default (select
        setting_value
        from public.application_settings
        where setting_id = 13);
    var_fulldayhours numeric(18, 0) default 8;
	var_timespent   NUMERIC(18, 0) DEFAULT 0;
   
begin
    var_fulldayhours  =
	(
    		select ((setting_value::json)->'classroomModuleConfig'->'fullDayHours')::decimal
    		from application_settings where setting_id = 44
    		and setting_value is not null and setting_value <> ''
    		and setting_value is json);
	 var_timespent 
      = (
    		select
    			case
    			when m.module_type = 1 and cumulative_time_spent > 0 and module_est_time > 0 and cumulative_time_spent > (2 * module_est_time) then (2 * module_est_time)
    			when m.module_type = 1 or m.module_type = 2 then nullif(cumulative_time_spent,0)
    			when m.module_type = 4 and audience_metadata is not null 
		  and audience_metadata is json and is_complete = 1 then
		  nullif(public.getcumulativetimespentforclassroom(m.module_id,coalesce(audience_metadata->>'batchId',0)::int, par_userid, var_timezone, var_fulldayhours::text,null,null,null,null),0)
    			when m.module_type = 3 and cumulative_time_spent > 0 then cumulative_time_spent
    			when m.module_type = 3 and module_est_time > 0 and completion_percentage > 0 then cast((module_est_time * completion_percentage) / 100 as int)
    			else null
    			end
    		from modules m
    		inner join module_audiences ma on ma.module_id = m.module_id and ma.user_id = @userid
    		where m.module_id = @moduleid
    	);
    
    return var_timespent;
end;
$function$
;