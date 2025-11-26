CREATE OR REPLACE FUNCTION public.get_learning_hours_completed_on_module_by_learner(par_userid integer, par_moduleid integer)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$

declare
    var_timezone varchar(50) default (select
        setting_value
        from public.application_settings
        where setting_id = 13);
var_fulldayhours NUMERIC(18, 0) DEFAULT 8;    
 var_timespent   NUMERIC(18, 0) DEFAULT 0;
begin
   var_fulldayhours  =
	(
    		select ((setting_value::json)->'classroomModuleConfig'->'fullDayHours')::decimal
    		from application_settings where setting_id = 44
    		and setting_value is not null and setting_value <> ''
    		and setting_value is json);
    var_timespent  = (
    		select
    		case when is_complete = 1
    			then
    				case when m.module_type = 4 and audience_metadata is not null and   audience_metadata is json
    				then
    					nullif(
							public.getcumulativetimespentforclassroom(m.module_id,coalesce(audience_metadata->'batchId',0)::int, par_userid, var_timezone, var_fulldayhours::text,null,null,null,null)
							,0)
    				else
    				module_est_time
    				end
    			else
    				case when m.module_type = 4
    				then
    					0
    				else
    					cast((module_est_time * completion_percentage) / 100 as int)
    				end
    			end
    		from modules m
    		inner join module_audiences ma on ma.module_id = m.module_id and ma.user_id = @userid
    		where m.module_id = @moduleid
    	);
    return var_timespent;
end;
$function$
;