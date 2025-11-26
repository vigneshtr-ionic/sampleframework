CREATE OR REPLACE FUNCTION public.get_estimated_duration_for_classroom(par_module_id integer, par_batch_id integer, par_fulldayhours numeric)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
/* - */
/* -<<< end of script 2 >>>--- */
/* -<<< start of script 3 >>>--- */
/* - */
/* - filename: sqlschema/functions/dbo.getestimateddurationforclassroom.userdefinedfunction.sql */
/* - */
declare
    var_timespent integer default 0;
    var_sessioncount integer default 0;
    var_daysdiff integer default 0;
begin
    select
        count(*)
        into var_sessioncount
        from public.batch_sessions
        where batch_id = par_batch_id and module_id = par_module_id;
   select extract(day from batch_end_date- batch_start_date)  into var_daysdiff 
  from public.module_batches  where batch_id = par_batch_id and module_id = par_module_id;
    if (var_sessioncount > 0) then
         SELECT
            COALESCE(SUM(extract(minute from session_end_date- session_start_date)), 0)
            INTO var_timeSpent
            FROM public.batch_sessions AS bs
            WHERE module_id = par_Module_Id AND batch_id = par_Batch_Id
            GROUP BY module_id, batch_id;
			
			
    else
        if (var_daysdiff = 0) then
            select
                coalesce(extract(minute from batch_end_date- batch_start_date), 0)
                into var_timespent
                from public.module_batches
                where module_id = par_module_id and batch_id = par_batch_id;
        else
            var_timespent := ((var_daysdiff + 1) * par_fulldayhours * 60)::int;
        end if;
    end if;
    return var_timespent;
end;
$function$
;