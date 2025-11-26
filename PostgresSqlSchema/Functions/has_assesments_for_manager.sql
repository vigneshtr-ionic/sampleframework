CREATE OR REPLACE FUNCTION public.has_assesments_for_manager(par_managerid integer, par_managertypeid integer, par_reporteetype integer, par_skillid integer, par_moduleid integer)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
begin
    create temporary table tbluser$hasassesmentsformanager
    (user_id integer);
    with recursive cteusermanager
    as (select
        user_id
        from public.user_managers
        where manager_id = par_managerid and manager_type_id = par_managertypeid
    union all
    select
        user_managers.user_id
        from public.user_managers
        inner join cteusermanager
            on user_managers.manager_id = cteusermanager.user_id
        where user_managers.manager_id != par_managerid and manager_type_id = par_managertypeid and par_reporteetype = 2)
    insert into tbluser$hasassesmentsformanager
    select
        user_id
        from cteusermanager;

    if exists (select
        activities.activity_id
        from public.activities
        inner join public.module_activities_mapping
            on activities.activity_id = module_activities_mapping.activity_id
        inner join public.modules
            on module_activities_mapping.module_id = modules.module_id
        inner join public.module_audiences
            on modules.module_id = module_audiences.module_id
        where modules.module_state in (2, 4, 3) and (activity_type_id in (3) or (activity_type_id = 6 and lower(activity_meta_information) like lower('%thetrainingarcade.com%'))) and module_audiences.user_id in (select
            user_id
            from tbluser$hasassesmentsformanager) and skill_id = coalesce(par_skillid, skill_id) and modules.module_id = coalesce(par_moduleid, modules.module_id)) then
        return 1;
    end if;
    drop table if exists tbluser$hasassesmentsformanager;
    return 0;
end;
$function$
;