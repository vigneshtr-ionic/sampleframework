CREATE OR REPLACE FUNCTION public.get_all_allowed_userids_for_admin_access(par_adminuserid integer)
 RETURNS TABLE(user_id integer)
 LANGUAGE plpgsql
AS $function$
# variable_conflict use_column
declare
    var_fieldidcount integer;
    var_loopcounter integer default 1;
begin
    drop table if exists getallalloweduseridsforadminaccess$tmptbl;
    create temporary table getallalloweduseridsforadminaccess$tmptbl
    (user_id integer);
    create temporary table udfusers$getallalloweduseridsforadminaccess
    (user_id integer);
    var_fieldidcount := (select
        count(distinct field_id)
        from public.admin_user_data_access_restrictions
        where admin_user_id = par_adminuserid);

    if var_fieldidcount = 0 then
        drop table if exists udfusers$getallalloweduseridsforadminaccess;
        return;
    end if;
    create temporary table tblfieldids$getallalloweduseridsforadminaccess
    (field_id integer,
        rowno integer);
    insert into tblfieldids$getallalloweduseridsforadminaccess
    select
        field_id, row_number() over (order by field_id) as rowno
        from (select distinct
            field_id
            from public.admin_user_data_access_restrictions
            where admin_user_id = par_adminuserid) as a;

    while (var_loopcounter <= var_fieldidcount) loop
        insert into udfusers$getallalloweduseridsforadminaccess
        select distinct
            user_id
            from public.user_meta_data
            where field_id = (select
                field_id
                from tblfieldids$getallalloweduseridsforadminaccess
                where rowno = var_loopcounter) and field_value in (select
                cast (list_item_id as varchar(10))
                from public.admin_user_data_access_restrictions
                where admin_user_id = par_adminuserid and field_id = (select
                    field_id
                    from tblfieldids$getallalloweduseridsforadminaccess
                    where rowno = var_loopcounter))
        union all
        select distinct
            user_id
            from public.user_meta_data_deleted
            where field_id = (select
                field_id
                from tblfieldids$getallalloweduseridsforadminaccess
                where rowno = var_loopcounter) and field_value in (select
                cast (list_item_id as varchar(10))
                from public.admin_user_data_access_restrictions
                where admin_user_id = par_adminuserid and field_id = (select
                    field_id
                    from tblfieldids$getallalloweduseridsforadminaccess
                    where rowno = var_loopcounter));
        var_loopcounter := (var_loopcounter + 1)::int;
    end loop;
    insert into getallalloweduseridsforadminaccess$tmptbl
    select
        user_id
        from udfusers$getallalloweduseridsforadminaccess
        group by user_id
        having count(user_id) = var_fieldidcount;

    if not exists (select
        1
        from getallalloweduseridsforadminaccess$tmptbl) then
        insert into getallalloweduseridsforadminaccess$tmptbl
        select
            - 1;
    end if;
    drop table if exists tblfieldids$getallalloweduseridsforadminaccess;
    return query
    select
        *
        from getallalloweduseridsforadminaccess$tmptbl;
    drop table if exists getallalloweduseridsforadminaccess$tmptbl;
    return;
end;
$function$
;