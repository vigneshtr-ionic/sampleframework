CREATE OR REPLACE PROCEDURE public.can_user_access_buzzpost(IN par_userid integer, IN par_buzzid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_isaccessible numeric(1, 0) default 0;
begin
    create temporary table t$tblbuzzdetail
    (created_by integer,
        share_type integer,
        context_id integer,
        context_type integer,
        buzz_meta text);
    /* basic detail of buzzposts -- */
    insert into t$tblbuzzdetail
    select
        created_by, buzzpost_share_type, buzz_context_id, buzz_context_type, buzzpost_metadata
        from public.buzzposts
        where buzzpost_id = par_buzzid
        limit 1;
    /* program level buzz posts -- */

    if ((select
        share_type
        from t$tblbuzzdetail
        limit 1) = 1) then
        var_isaccessible := aws_sqlserver_ext.tomsbit(case
            when exists (select
                su.user_id
                from public.skill_users_mapping as su
                join public.skills as s
                    on su.skill_id = s.skill_id and su.user_id = par_userid
                where s.program_id in (select
                    context_id
                    from t$tblbuzzdetail)
                group by su.user_id) then 1
            else 0
        end);
    end if;
    /* direct buzzpost -- */

    if ((select
        share_type
        from t$tblbuzzdetail
        limit 1) = 2 or (select
        share_type
        from t$tblbuzzdetail
        limit 1) = 6) then
        var_isaccessible :=(case
            when exists (select
                user_id
                from public.buzzpost_audience
                where buzzpost_id = par_buzzid and user_id = par_userid and (lower((select
                    buzz_meta
                    from t$tblbuzzdetail
                    limit 1)) not like lower('%journey%'))) then true
            else false
        end);
    end if;
    /* module level buzz posts -- */

    if ((select
        share_type
        from t$tblbuzzdetail
        limit 1) = 7) then
        var_isaccessible := (case
            when exists (select
                user_id
                from public.module_audiences
                where user_id = par_userid and module_id = (select
                    context_id
                    from t$tblbuzzdetail
                    limit 1)) then true
            else false
        end);

        if (var_isaccessible = true) then
            var_isaccessible := (case
                when exists (select
                    user_id
                    from public.skill_users_mapping
                    join public.modules
                        on modules.skill_id = skill_users_mapping.skill_id
                    where user_id = par_userid and modules.module_id = (select
                        context_id
                        from t$tblbuzzdetail
                        limit 1)) then true
                else false
            end);
        end if;
    end if;
    /* skill level buzz posts -- */

    if ((select
        share_type
        from t$tblbuzzdetail
        limit 1) = 3) then
        var_isaccessible := (case
            when exists (select
                user_id
                from public.skill_users_mapping
                where user_id = par_userid and skill_id = (select
                    context_id
                    from t$tblbuzzdetail
                    limit 1)) then true
            else false
        end);
    end if;
    /* team level buzz posts -- */

    if ((select
        share_type
        from t$tblbuzzdetail
        limit 1) = 4) then
        var_isaccessible := (case
            when exists (select
                member_id
                from public.team_members
                where team_id = (select
                    context_id
                    from t$tblbuzzdetail
                    limit 1) and member_id = par_userid and member_status = 2) then true
            else false
        end);
    end if;
    /* to all -- */

    if ((select
        share_type
        from t$tblbuzzdetail
        limit 1) = 5) then
        var_isaccessible := true;
    end if;
    /* created by the current user -- */

    if ((select
        created_by
        from t$tblbuzzdetail
        limit 1) = par_userid) then
        var_isaccessible := true;
    end if;
    open p_refcur for
    select
        var_isaccessible;
    /*
    
    drop table if exists t$tblbuzzdetail;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;