CREATE OR REPLACE FUNCTION public.get_reportees_count(par_managerid integer, par_managertypeid integer)
 RETURNS TABLE(directreporteecount bigint, allreporteecount bigint)
 LANGUAGE plpgsql
AS $function$
begin
    return query
    with recursive cteusermanager
    as (select
        user_managers.user_id
        from public.user_managers
        inner join public.users
            on user_managers.user_id = users.user_id
        where manager_id = par_managerid and manager_type_id = par_managertypeid and user_status in (1, 3)
    union all
    select
        user_managers.user_id
        from public.user_managers
        inner join cteusermanager
            on user_managers.manager_id = cteusermanager.user_id
        inner join public.users
            on user_managers.user_id = users.user_id
        where user_managers.manager_id != par_managerid and manager_type_id = par_managertypeid and user_status in (1, 3))
    select
        (select
            count(user_managers.user_id)
            from public.user_managers
            inner join public.users
                on user_managers.user_id = users.user_id
            where manager_id = par_managerid and manager_type_id = par_managertypeid and user_status in (1, 3)) as directreporteecount, (select
            count(user_id)
            from cteusermanager) as allreporteecount;
end;
$function$
;