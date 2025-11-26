CREATE OR REPLACE PROCEDURE public.map_skill_to_users(IN par_userids text, IN par_skillid text, IN par_usercontext integer, IN par_userrolename character varying, IN par_isselfenrolled numeric, IN par_competencylevel integer, IN par_metadata text DEFAULT NULL::text, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 LANGUAGE plpgsql
AS $procedure$
/* - */
/* -<<< end of script 5 >>>--- */
/* -<<< start of script 6 >>>--- */
/* - */
/* - filename: sqlschema/procedures/dbo.mapskilltousers.storedprocedure.sql */
/* - */
begin
    create temporary table t$tbluserids
    (user_id integer);
    insert into t$tbluserids
    select
        cast (value as integer)
        from string_split(par_userids, ',');
    create temporary table t$tbluseridstoinsert
    (user_id integer);
    insert into t$tbluseridstoinsert
    select
        t$tbluserids.user_id
        from t$tbluserids
        left outer join public.skill_users_mapping
            on t$tbluserids.user_id = skill_users_mapping.user_id and skill_users_mapping.skill_id = par_skillid::integer and skill_users_mapping.user_context_id = par_usercontext
        where skill_users_mapping.user_id is null;
    insert into public.skill_users_mapping (skill_id, user_id, user_context_id, is_user_self_enrolled, updated_on, skill_user_role_name, current_competency_level, meta_data)
    select
        par_skillid, user_id, par_usercontext, par_isselfenrolled, timezone('utc', current_timestamp(6)), par_userrolename, par_competencylevel, par_metadata
        from t$tbluseridstoinsert;

    if (par_usercontext = 2) then
        /* 2 - learner */
        update public.skills
        set skill_learners_count = (skill_learners_count + (select
            count(*)
            from t$tbluseridstoinsert)), updated_on = timezone('utc', current_timestamp(6))
            where skill_id = par_skillid::integer;
    end if;
    open p_refcur for
    select
        *
        from t$tbluseridstoinsert;
    /*
    
    drop table if exists t$tbluserids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tbluseridstoinsert;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;