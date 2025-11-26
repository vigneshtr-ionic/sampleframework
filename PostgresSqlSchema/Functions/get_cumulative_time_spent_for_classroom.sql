CREATE OR REPLACE FUNCTION public.get_cumulative_time_spent_for_classroom(par_module_id integer, par_batch_id integer, par_user_id integer, par_timezone character varying, par_fulldayhours numeric, par_starttime timestamp without time zone, par_endtime timestamp without time zone, par_isprensentandbatchcompleted numeric DEFAULT 0, par_surveystatus numeric DEFAULT 0)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
/* - */
/* -<<< end of script 1 >>>--- */
/* -<<< start of script 2 >>>--- */
/* - */
/* - filename: sqlschema/functions/dbo.getcumulativetimespentforclassroom.userdefinedfunction.sql */
/* - */
declare
    var_timespent integer default 0;
    var_sessioncount integer default 0;
    var_daysdiff integer default 0;
    var_participationlog text;
begin
    select
        count(*)
        into var_sessioncount
        from public.batch_sessions
        where batch_id = par_batch_id and module_id = par_module_id;
    
    
    select extract(day from batch_end_date- batch_start_date)  into var_daysdiff 
  from public.module_batches  where batch_id = par_batch_id and module_id = par_module_id
     and
     (
      (@starttime is null or @endtime is null)
      or
      (batch_start_date >= @starttime and batch_start_date <= @endtime)
     );
    
    if (var_sessioncount > 0 and par_isprensentandbatchcompleted = 1) then
        select
            coalesce(sum(aws_sqlserver_ext.datediff('minute', session_start_date::timestamp, session_end_date::timestamp)), 0)
            into var_timespent
            from public.batch_sessions as bs
            where bs.module_id = par_module_id and bs.batch_id = par_batch_id and (par_surveystatus = 1) and ((par_starttime is null or par_endtime is null) or (session_start_date >= par_starttime and session_start_date <= par_endtime))
            group by bs.module_id, bs.batch_id;
    else
        if (var_sessioncount > 0) then
            create temporary table sessionattendance$getcumulativetimespentforclassroom
            (sessionid integer,
                attendance integer);
            select
                participation_log
                into var_participationlog
                from public.module_audiences as ma
                inner join public.modules as m
                    on m.module_id = ma.module_id
                where user_id = par_user_id and ma.is_complete = 1 and m.module_type = 4 and m.module_id = par_module_id;
            
            insert into sessionattendance$getcumulativetimespentforclassroom(sessionid,attendance)
             select sessionparticipationlog->>'sessionid',sessionparticipationlog->>'attendance' from
			  (select jsonb_array_elements(participationlog->'sessionparticipationlog'::jsonb) as	
			  sessionparticipationlog where   sessionparticipationlog->'sessionparticipationlog'::int=0);
            
           SELECT
            COALESCE(SUM(extract(minute from session_end_date- session_start_date)), 0)
            INTO var_timespent
                from public.batch_sessions as bs
                inner join sessionattendance$getcumulativetimespentforclassroom as sa
                    on bs.module_sessionrecord_id = sa.sessionid
                where module_id = par_module_id and batch_id = par_batch_id and ((par_starttime is null or par_endtime is null) or (session_start_date >= par_starttime and session_start_date <= par_endtime))
                group by module_id, batch_id;
            drop table if exists sessionattendance$getcumulativetimespentforclassroom;
        else
            if (var_daysdiff = 0) then
			SELECT
            COALESCE(SUM(extract(minute from batch_end_date- batch_start_date)), 0)
            INTO var_timespent              
                    from public.module_batches
                    where module_id = par_module_id and batch_id = par_batch_id and ((par_starttime is null or par_endtime is null) or (batch_start_date >= par_starttime and batch_start_date <= par_endtime));
            else
                var_timespent := ((var_daysdiff + 1) * par_fulldayhours * 60)::int;
            end if;
        end if;
    end if;
    return var_timespent;
end;
$function$
;