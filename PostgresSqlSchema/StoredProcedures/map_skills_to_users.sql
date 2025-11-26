CREATE OR REPLACE PROCEDURE public.map_skills_to_users(IN par_userids text, IN par_skillids text, IN par_usercontext integer, IN par_userrolename character varying, IN par_isselfenrolled numeric, IN par_competencylevel integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
/* --- */
declare
    var_useridcount integer;
    var_skillidcount integer;
    var_userloopcounter integer default 1;
    var_skillloopcounter integer default 1;
    var_userid integer;
    var_skillid integer;
    var_skillassignmentcount integer default 0;
begin
    create temporary table tbluserids$mapskillstousers
    (id bigint generated always as identity (start with 1 increment by 1),
        user_id integer not null);
    create temporary table tblskillids$mapskillstousers
    (id bigint generated always as identity (start with 1 increment by 1),
        skill_id integer not null);
    insert into tbluserids$mapskillstousers (user_id)
    select
        cast (item as integer)
        from public.util_splitstring(par_userids, ',');
    insert into tblskillids$mapskillstousers (skill_id)
    select
        cast (item as integer)
        from public.util_splitstring(par_skillids, ',');
    var_useridcount := (select
        count(user_id)
        from tbluserids$mapskillstousers);
    var_skillidcount := (select
        count(skill_id)
        from tblskillids$mapskillstousers);

    while (var_userloopcounter <= var_useridcount) loop
        var_userid := (select
            user_id
            from tbluserids$mapskillstousers
            where id = var_userloopcounter);

        while (var_skillloopcounter <= var_skillidcount) loop
            var_skillid := (select
                skill_id
                from tblskillids$mapskillstousers
                where id = var_skillloopcounter);

            if not exists (select
                user_id
                from public.skill_users_mapping
                where user_id = var_userid and skill_id = var_skillid and lower(skill_user_role_name) = lower(par_userrolename)) then
                insert into public.skill_users_mapping (skill_id, user_id, user_context_id, is_user_self_enrolled, updated_on, skill_user_role_name, current_competency_level)
                values (var_skillid, var_userid, par_usercontext, aws_sqlserver_ext.tomsbit(par_isselfenrolled), timezone('utc', current_timestamp(6)), par_userrolename, par_competencylevel);
                var_skillassignmentcount := (var_skillassignmentcount + 1)::int;
            end if;
            var_skillloopcounter := (var_skillloopcounter + 1)::int;
        end loop;
        var_skillloopcounter := 1;
        var_userloopcounter := (var_userloopcounter + 1)::int;
    end loop;
    open p_refcur for
    select
        var_skillassignmentcount;
    drop table if exists tbluserids$mapskillstousers;
    drop table if exists tblskillids$mapskillstousers;
end;
$procedure$
;