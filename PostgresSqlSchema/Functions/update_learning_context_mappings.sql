CREATE OR REPLACE FUNCTION public.update_learning_context_mappings(par_contextid integer, par_contexttype integer, par_userstoremove text, par_userstoadd text)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
begin
    create temporary table tbluseridstoremove$updatelearningcontextmappings
    (userid integer);
    insert into tbluseridstoremove$updatelearningcontextmappings
    select
        value
        from string_split(par_userstoremove, ',');
    create temporary table tbluseridstoadd$updatelearningcontextmappings
    (userid integer);

    if (length(par_userstoadd) > 0) then
        insert into tbluseridstoadd$updatelearningcontextmappings
        select
            value
            from string_split(par_userstoadd, ',');
    end if;

    if (length(par_userstoremove) > 0) then
        insert into public.learning_context_user_mapping_deleted (context_id, context_type, user_id, updated_on)
        select
            context_id, context_type, user_id, timezone('utc', current_timestamp(6))
            from public.learning_context_user_mapping as lcum
            join tbluseridstoremove$updatelearningcontextmappings as ur
                on lcum.user_id = ur.userid
            where lcum.context_id = par_contextid and lcum.context_type = par_contexttype;
        delete from public.learning_context_user_mapping
            where user_id in (select
                userid
                from tbluseridstoremove$updatelearningcontextmappings) and context_type = par_contexttype and context_id = par_contextid;
    end if;

    if (exists (select
        userid
        from tbluseridstoadd$updatelearningcontextmappings)) then
        insert into public.learning_context_user_mapping (context_id, context_type, user_id, updated_on)
        select
            par_contextid, par_contexttype, userid, timezone('utc', current_timestamp(6))
            from tbluseridstoadd$updatelearningcontextmappings;
    end if;
    drop table if exists tbluseridstoremove$updatelearningcontextmappings;
    drop table if exists tbluseridstoadd$updatelearningcontextmappings;
end;
$function$
;