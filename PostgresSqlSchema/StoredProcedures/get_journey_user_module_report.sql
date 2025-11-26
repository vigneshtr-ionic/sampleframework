CREATE OR REPLACE PROCEDURE public.get_journey_user_module_report(IN par_journeyid integer, IN par_offset integer DEFAULT 0, IN par_rowcount integer DEFAULT NULL::integer, INOUT par_totalusercount integer DEFAULT NULL::integer, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    create temporary table t$journeyusermodules
    (user_id integer,
        module_id integer);
    create temporary table t$tblfilteredusermodules
    (user_id integer,
        module_id integer);
    insert into t$journeyusermodules
    select
        ju.user_id, ma.module_id
        from public.journey_users as ju
        join public.journey_modules as jm
            on ju.journey_id = jm.journey_id
        join public.module_audiences as ma
            on jm.module_id = ma.module_id and ju.user_id = ma.user_id
        where ju.journey_id = par_journeyid and jm.order_no != 0 and jm.order_no is not null
        group by ju.user_id, ma.module_id;
    par_totalusercount := (select
        count(user_id)
        from t$journeyusermodules);

    if par_rowcount > 0 then
        insert into t$tblfilteredusermodules
        select
            *
            from t$journeyusermodules
            group by user_id, module_id
            order by user_id nulls first, module_id nulls first
            offset (par_offset) limit (par_rowcount);
    else
        insert into t$tblfilteredusermodules
        select
            *
            from t$journeyusermodules
            group by user_id, module_id
            order by user_id nulls first, module_id nulls first;
    end if;
    open p_refcur for
    select
        jum.user_id as userid, u.user_name as username, u.display_name as userfullname, m.module_name as modulename, jum.module_id as moduleid, ma.published_on as enrolledon, ma.completed_on as completedon, ma.completion_percentage as completionlevel, s.skill_name as skillname, m.module_type as moduletype, m.module_metadata as metainformation, m.module_lessonid as lessonid, m.module_state as state
        from t$tblfilteredusermodules as jum
        join public.module_audiences as ma
            on jum.module_id = ma.module_id and jum.user_id = ma.user_id
        join public.modules as m
            on jum.module_id = m.module_id
        join public.skills as s
            on m.skill_id = s.skill_id
        join public.users as u
            on jum.user_id = u.user_id;
    /*
    
    drop table if exists t$journeyusermodules;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblfilteredusermodules;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;