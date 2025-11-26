CREATE OR REPLACE FUNCTION public.check_user_is_peer_or_reportee(par_userid integer, par_managertypeid integer, par_useridtocheck integer)
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$

declare
   var_result boolean;
    var_levelstocheck integer
     = (
    		select
		 		coalesce (((setting_value::json)->'kpiConfiguration'->>'reporteeFetchLevel')::int,0)
    		from application_settings
    		where setting_id = 42 
    	);
    
    var_managerid integer default 0;
    var_ispeercoachingenabled numeric(1, 0)
    = (
    				select
						coalesce (((setting_value::json)->'appEntitlements'->>'peerCoachingEnabled')::int,0)
    				
    					from application_settings
    					where setting_id = 42
    			);
    
begin
    /* retrieve the fetch reportee level from the kpi configuration */
    if var_levelstocheck = 0 then
        var_result := true;
    else
        /* retrieve the peer coaching enabled value from client entitlements */
        /* declare a table variable to store peer/reportee user id's */
        create temporary table tbluserpeersandreportees$checkuserispeerorreportee
        (userid integer);
        /* find the manager id for the specified user id and manager type id */
        select
            um.manager_id
            into var_managerid
            from public.user_managers as um
            where um.user_id = par_userid and um.manager_type_id = par_managertypeid;
        /* set managerid to specified user id if managerid is 0 or peer coaching is disabled */
        /* this will fetch only the reportees (direct/indirect) */

        if var_managerid = 0 or var_ispeercoachingenabled = 0 then
            var_managerid := par_userid
            /* recursive cte to retrieve reportees of the specified user id */
            ;
        end if;
        with recursive reporteehierarchy
        as (select
            user_id, manager_id, 1 as level
            from public.user_managers
            where manager_id = var_managerid and manager_type_id = par_managertypeid
        union all
        select
            um.user_id, um.manager_id, rh.level + 1
            from public.user_managers as um
            inner join reporteehierarchy as rh
                on um.manager_id = rh.user_id
            where um.manager_type_id = par_managertypeid and rh.level < var_levelstocheck)
        insert into tbluserpeersandreportees$checkuserispeerorreportee
        select distinct
            user_id
            from reporteehierarchy;
        /* check if @useridtocheck is present in the table variable @tbluserpeersandreportees */
        var_result :=
        case
            when exists (select
                1
                from tbluserpeersandreportees$checkuserispeerorreportee
                where userid = par_useridtocheck) then true
            else false
        end;
        drop table if exists tbluserpeersandreportees$checkuserispeerorreportee;
    end if;
    return var_result;
end;
$function$
;