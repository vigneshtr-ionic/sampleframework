CREATE OR REPLACE FUNCTION public.map_skill_to_users(par_userids text, par_skillid text, par_usercontext integer, par_userrolename text, par_isselfenrolled boolean, par_competencylevel integer, par_metadata text DEFAULT NULL::text, tenant_id character varying DEFAULT 'devlms'::character varying, par_users_to_target_proficiency_level_map text DEFAULT NULL::text)
 RETURNS TABLE(user_id integer)
 LANGUAGE plpgsql
AS $function$

begin
    create temporary table t$tbluserids
    (user_id integer);
    insert into t$tbluserids    
       select       
         unnest(STRING_TO_ARRAY(par_userids, ','))::int;
    create temporary table t$tbluseridstoinsert
    (user_idr integer, target_proficiency_level integer);
    insert into t$tbluseridstoinsert
    select
        t$tbluserids.user_id,
        uttp.value::integer
        from t$tbluserids
        left outer join public.skill_users_mapping
            on t$tbluserids.user_id = skill_users_mapping.user_id and skill_users_mapping.skill_id = par_skillid::integer and skill_users_mapping.user_context_id = par_usercontext
        left outer join jsonb_each(coalesce(par_users_to_target_proficiency_level_map::JSONB, '{}'::JSONB)) uttp ON uttp.key::integer = t$tbluserids.user_id
        where skill_users_mapping.user_id is null;
    insert into public.skill_users_mapping (skill_id, user_id, user_context_id, is_user_self_enrolled, updated_on, skill_user_role_name, current_competency_level, meta_data, tenant_id, target_proficiency_level)
    select
        par_skillid::integer, t$tbluseridstoinsert.user_idr, par_usercontext, par_isselfenrolled, timezone('utc', current_timestamp(6)), par_userrolename, par_competencylevel, par_metadata::JSONB, tenant_id, target_proficiency_level
        from t$tbluseridstoinsert;

    if (par_usercontext = 2) then
        /* 2 - learner */
        update public.skills
        set skill_learners_count = (skill_learners_count + (select
            count(*)
            from t$tbluseridstoinsert)), updated_on = timezone('utc', current_timestamp(6))
            where skill_id = par_skillid::integer;
    end if;
    
   return query select
        user_idr
        from t$tbluseridstoinsert;

    
    drop table if exists t$tbluserids;
   
    drop table if exists t$tbluseridstoinsert;
   
end;
$function$
;