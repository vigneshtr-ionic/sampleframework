CREATE OR REPLACE FUNCTION public.get_allowed_userids_for_admin_access(par_adminuserid integer)
 RETURNS TABLE(user_id integer)
 LANGUAGE plpgsql
AS $function$
# variable_conflict use_column
declare
    var_fieldidcount integer;
    var_loopcounter integer default 1;
begin
    drop table if exists getalloweduseridsforadminaccess$tmptbl;
    create temporary table getalloweduseridsforadminaccess$tmptbl
    (user_id integer);
    create temporary table udfusers$getalloweduseridsforadminaccess
    (user_id integer);
    var_fieldidcount := (select
        count(distinct field_id)
        from public.admin_user_data_access_restrictions
        where admin_user_id = par_adminuserid);

    if var_fieldidcount = 0 then
        drop table if exists udfusers$getalloweduseridsforadminaccess;
        return;
    end if;
    create temporary table tblfieldids$getalloweduseridsforadminaccess
    (field_id integer,
        rowno integer);
    insert into tblfieldids$getalloweduseridsforadminaccess
    select
        field_id, row_number() over (order by field_id) as rowno
        from (select distinct
            field_id
            from public.admin_user_data_access_restrictions
            where admin_user_id = par_adminuserid) as a;

    while (var_loopcounter <= var_fieldidcount) loop
        insert into udfusers$getalloweduseridsforadminaccess
        select distinct
            user_id
            from public.user_meta_data
            where field_id = (select
                field_id
                from tblfieldids$getalloweduseridsforadminaccess
                where rowno = var_loopcounter) and field_value in (select
                cast (list_item_id as varchar(10))
                from public.admin_user_data_access_restrictions
                where admin_user_id = par_adminuserid and field_id = (select
                    field_id
                    from tblfieldids$getalloweduseridsforadminaccess
                    where rowno = var_loopcounter));
        var_loopcounter := (var_loopcounter + 1)::int;
    end loop;
    insert into getalloweduseridsforadminaccess$tmptbl
    select
        user_id
        from udfusers$getalloweduseridsforadminaccess
        group by user_id
        having count(user_id) = var_fieldidcount;

    if not exists (select
        1
        from getalloweduseridsforadminaccess$tmptbl) then
        insert into getalloweduseridsforadminaccess$tmptbl
        select
            - 1;
    end if;
    drop table if exists tblfieldids$getalloweduseridsforadminaccess;
    return query
    select
        *
        from getalloweduseridsforadminaccess$tmptbl;
    drop table if exists getalloweduseridsforadminaccess$tmptbl;
    return;
end;
$function$
;