CREATE OR REPLACE FUNCTION public.get_applicable_filters_for_buzz(par_userid integer, par_programid integer, par_buzzposttype integer, par_contextids text, par_sharetype integer, par_isdraftincluded numeric DEFAULT 1)
 RETURNS TABLE(temp1 json, temp2 json, temp3 json, temp4 json, temp5 json)
 LANGUAGE plpgsql
AS $function$

declare
    var_inludeallsharetypes numeric(1, 0) default 0;
    var_tblcontextidscount integer default 0;
begin
    if (par_sharetype is null) then
        var_inludeallsharetypes := 1;
    end if;
    create temporary table tblcontextids$getapplicablefiltersforbuzz
    (context_id integer);

    if (par_contextids is not null and length(par_contextids) > 0) then
        insert into tblcontextids$getapplicablefiltersforbuzz
        select
            item
			from unnest(STRING_TO_ARRAY(par_contextids, ','));            
        select
            count(*)
            into var_tblcontextidscount
            from tblcontextids$getapplicablefiltersforbuzz;
    end if;
    create temporary table t$tblprogramids
    (program_id integer);
    create temporary table t$tblbuzzposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300));
    create temporary table t$tblprogrambuzzposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300));
    create temporary table t$tblskillbuzzposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300));
    create temporary table t$tblmodulebuzzposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300));
    create temporary table t$tbldirectprogrambuzzposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300));
    create temporary table t$tblteambuzzposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300));
    create temporary table t$tblopenbuzzposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300));
    create temporary table t$tbldirectbuzzposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300));
    create temporary table t$tbldraftposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300));
    create temporary table t$tblfilterskills
    (skillid integer,
        skillname varchar(500),
        buzzcount integer);
    create temporary table t$tblfiltermodules
    (moduleid integer,
        modulename varchar(500),
        buzzcount integer);
    create temporary table t$tblfilterteams
    (teamid integer,
        teamname varchar(500),
        buzzcount integer);
    create temporary table t$tbldatefilters
    (filtersection integer,
        filtervalueid integer,
        filtercount integer);
    create temporary table t$tblrelevancefilters
    (filtersection integer,
        filtervalueid integer,
        filtercount integer);

    if par_programid is not null then
        insert into t$tblprogramids
        select
            par_programid as program_id;
    else
        insert into t$tblprogramids
        select distinct
            program_id
            from public.skill_users_mapping
            inner join public.skills
                on skill_users_mapping.skill_id = skills.skill_id
            where user_id = par_userid;
    end if;

    if var_inludeallsharetypes = 1 or par_sharetype = 1 then
        insert into t$tblprogrambuzzposts
        select
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_on, buzzposts.created_by, buzzposts.status, (select
                program_name
                from public.programs
                where program_id = buzzposts.buzz_context_id
                limit 1) as contextname
            from public.buzzposts
            where buzzpost_share_type = 1 and ((var_tblcontextidscount = 0 and buzz_context_id in (select
                program_id
                from t$tblprogramids)) or buzz_context_id in (select
                context_id
                from tblcontextids$getapplicablefiltersforbuzz)) and status = 2 and buzzpost_type = par_buzzposttype;
    end if;
    /* skill level buzzposts */
    if var_inludeallsharetypes = 1 or par_sharetype = 3 then
        insert into t$tblskillbuzzposts
        select
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_on, buzzposts.created_by, buzzposts.status, skill_name as contextname
            from public.buzzposts
            inner join public.skill_users_mapping
                on buzzposts.buzz_context_id = skill_users_mapping.skill_id and buzzpost_share_type = 3
            inner join public.skills
                on skill_users_mapping.skill_id = skills.skill_id
            where buzzpost_share_type = 3 and skill_users_mapping.user_id = par_userid and ((var_tblcontextidscount = 0) or buzz_context_id in (select
                context_id
                from tblcontextids$getapplicablefiltersforbuzz)) and status = 2 and buzzpost_type = par_buzzposttype;
    end if;
    /* module level buzzposts */
    if var_inludeallsharetypes = 1 or par_sharetype = 7 then
        insert into t$tblmodulebuzzposts
        select
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_on, buzzposts.created_by, buzzposts.status, module_name as contextname
            from public.buzzposts
            inner join public.module_audiences
                on buzzposts.buzz_context_id = module_audiences.module_id and buzzpost_share_type = 7
            inner join public.modules
                on modules.module_id = module_audiences.module_id
            where buzzpost_share_type = 7 and module_audiences.user_id = par_userid and ((var_tblcontextidscount = 0) or buzz_context_id in (select
                context_id
                from tblcontextids$getapplicablefiltersforbuzz)) and status = 2 and buzzpost_type = par_buzzposttype;
        /* --this is for trainer to see the post */
        insert into t$tblmodulebuzzposts
        select
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_on, buzzposts.created_by, buzzposts.status, module_name as contextname
            from public.buzzposts
            inner join public.modules
                on modules.module_id = buzzposts.buzz_context_id
            inner join public.skill_users_mapping as su
                on su.skill_id = modules.skill_id and user_context_id = 1
            inner join public.skills as s
                on s.skill_id = su.skill_id
            where buzzpost_share_type = 7 and su.user_id = par_userid and ((var_tblcontextidscount = 0) or buzz_context_id in (select
                context_id
                from tblcontextids$getapplicablefiltersforbuzz)) and status = 2 and buzzpost_type = par_buzzposttype;
    end if;
    /* direct posts to specific users inside a program */
    if var_inludeallsharetypes = 1 or par_sharetype = 2 or par_sharetype = 1 then /* checking sharetype 1 here inorder to list buzz under the program */
        insert into t$tbldirectprogrambuzzposts
        select
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_on, buzzposts.created_by, buzzposts.status, null as contextname
            from public.buzzposts
            inner join public.buzzpost_audience
                on buzzposts.buzzpost_id = buzzpost_audience.buzzpost_id
            where buzzpost_share_type = 2 and (buzzpost_audience.user_id = par_userid or buzzposts.created_by = par_userid) and (buzzpost_type != 1 or buzz_context_id in (select
                program_id
                from t$tblprogramids)) and status = 2 and buzzpost_type = par_buzzposttype;
    end if;
    /* team level buzzposts */
    if var_inludeallsharetypes = 1 or par_sharetype = 4 then
        insert into t$tblteambuzzposts
        select
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_on, buzzposts.created_by, buzzposts.status, team_name as contextname
            from public.buzzposts
            inner join public.team_members
                on buzzposts.buzz_context_id = team_members.team_id and buzzpost_share_type = 4
            inner join public.teams
                on team_members.team_id = teams.team_id
            where buzzpost_share_type = 4 and (var_tblcontextidscount = 0 or teams.team_id in (select
                context_id
                from tblcontextids$getapplicablefiltersforbuzz)) and member_id = par_userid and member_status = 2 and status = 2 and buzzpost_type = par_buzzposttype;
    end if;
    /* open to all system users - type buzzposts */
    if var_inludeallsharetypes = 1 or par_sharetype = 5 then
        insert into t$tblopenbuzzposts
        select
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_on, buzzposts.created_by, buzzposts.status, null as contextname
            from public.buzzposts
            where buzzpost_share_type = 5 and status = 2 and buzzpost_type = par_buzzposttype;
    end if;
    /* specific system users - buzzposts */
    if var_inludeallsharetypes = 1 or par_sharetype = 6 then
        insert into t$tblopenbuzzposts
        select
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_on, buzzposts.created_by, buzzposts.status, null as contextname
            from public.buzzposts
            inner join public.buzzpost_audience
                on buzzposts.buzzpost_id = buzzpost_audience.buzzpost_id
            where buzzpost_share_type = 6 and (buzzpost_audience.user_id = par_userid or (buzzposts.created_by = par_userid and lower(buzzpost_metadata) not like lower('%journey%'))) and status = 2 and buzzpost_type = par_buzzposttype;
    end if;
    /* draft buzz created by the current user */
    if par_isdraftincluded = 1 then
        insert into t$tbldraftposts
        select
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_on, buzzposts.created_by, buzzposts.status, null as contextname
            from public.buzzposts
            where (var_inludeallsharetypes = 1 or buzzposts.buzzpost_share_type = par_sharetype) and (var_tblcontextidscount = 0 or (buzzposts.buzz_context_id in (select
                context_id
                from tblcontextids$getapplicablefiltersforbuzz))) and buzzposts.created_by = par_userid and status = 1;
    end if;
    /* results table */
    begin
        insert into t$tblbuzzposts
        select
            *
            from t$tblprogrambuzzposts
        union
        select
            *
            from t$tblskillbuzzposts
        union
        select
            *
            from t$tbldirectbuzzposts
        union
        select
            *
            from t$tbldirectprogrambuzzposts
        union
        select
            *
            from t$tblteambuzzposts
        union
        select
            *
            from t$tblopenbuzzposts
        union
        select
            *
            from t$tbldraftposts
        union
        select
            *
            from t$tblmodulebuzzposts;
        drop table if exists tblcontextids$getapplicablefiltersforbuzz;
    end;
    insert into t$tblfilterskills
    select distinct
        skillid, skillname, count(1) as buzzcount
        from (select
            contextid as skillid, contextname as skillname
            from t$tblskillbuzzposts) as tfs
        where tfs.skillid != 0
        group by tfs.skillid, tfs.skillname;
    insert into t$tblfiltermodules
    select distinct
        moduleid, modulename, count(1) as buzzcount
        from (select
            contextid as moduleid, contextname as modulename
            from t$tblmodulebuzzposts) as tfs
        where tfs.moduleid != 0
        group by tfs.moduleid, tfs.modulename;
    insert into t$tblfilterteams
    select distinct
        teamid, teamname, count(1) as buzzcount
        from (select
            contextid as teamid, contextname as teamname
            from t$tblteambuzzposts) as tfs
        where tfs.teamid != 0
        group by tfs.teamid, tfs.teamname;
    insert into t$tbldatefilters
    select distinct
        filtersection, filtervalueid, count(buzzid) as filtercount
        from (select
            100 as filtersection, (case
                when
					
				extract(day from current_timestamp(3)::timestamp- created_on::timestamp) = 0 then 2
            /* today */
                when extract(day from current_timestamp(3)::timestamp- created_on::timestamp) = 1 then 1
            /* yesterday */
                when extract(day from current_timestamp(3)::timestamp- created_on::timestamp) <= 7 then 4
            /* last 7 days */
                when extract(day from current_timestamp(3)::timestamp- created_on::timestamp) <= 30 then 5
            /* last 30 days */
                when extract(day from current_timestamp(3)::timestamp- created_on::timestamp) <= 90 then 6
            /* last 90 days */
                when extract(day from current_timestamp(3)::timestamp- created_on::timestamp) <= 180 then 7
            /* last 180 days */
                when extract(day from current_timestamp(3)::timestamp- created_on::timestamp) <= 365 then 8
            /* last 365 days */
                when extract(day from current_timestamp(3)::timestamp- created_on::timestamp) > 365 then 9
                else 0
                /* before 365 days */
            end) as filtervalueid, buzzpost_id as buzzid
            from t$tblbuzzposts) as a
        where filtervalueid != 0
        group by a.filtersection, a.filtervalueid;
    insert into t$tblrelevancefilters
    select distinct
        filtersection, filtervalueid, count(buzzid) as filtercount
        from (select
            101 as filtersection, (case
                when created_by = par_userid and status = 2 then 1
            /* my posts (not drafts) */
                when created_by != par_userid then 2
                /* other's posts */
            end) as filtervalueid, buzzpost_id as buzzid
            from t$tblbuzzposts) as a
        where filtervalueid != 0
        group by a.filtersection, a.filtervalueid
    union
    select distinct
        filtersection, filtervalueid, count(buzzid) as filtercount
        from (select distinct
            bv.buzzpost_id as buzzid, 101 as filtersection, 3 as filtervalueid
            from t$tblbuzzposts
            join public.buzzpost_comments as bc
                on t$tblbuzzposts.buzzpost_id = bc.buzzpost_id
            join public.buzzpost_views as bv
                on bc.view_id = bv.view_id
            where bv.user_id = par_userid) as a
        where filtervalueid != 0
        group by a.filtersection, a.filtervalueid;
    return query
    select
        (select
            json_agg(temp_1)
            from (select
                *
                from t$tblfilterskills) as temp_1) as skillsjson, (select
            json_agg(temp_2)
            from (select
                *
                from t$tblfilterteams) as temp_2) as teamsjson, (select
            json_agg(temp_3)
            from (select
                *
                from t$tbldatefilters) as temp_3) as datefiltersjson, (select
            json_agg(temp_4)
            from (select
                *
                from t$tblrelevancefilters) as temp_4) as relevancefiltersjson, (select
            json_agg(temp_5)
            from (select
                *
                from t$tblfiltermodules) as temp_5) as modulejson;

    
    drop table if exists t$tblprogramids;
   
    drop table if exists t$tblbuzzposts;
   
    
    drop table if exists t$tblprogrambuzzposts;
   
    
    drop table if exists t$tblskillbuzzposts;
   
    
    drop table if exists t$tblmodulebuzzposts;
   
    
    drop table if exists t$tbldirectprogrambuzzposts;
   
    
    drop table if exists t$tblteambuzzposts;
   
    
    drop table if exists t$tblopenbuzzposts;
  
    
    drop table if exists t$tbldirectbuzzposts;
   
    drop table if exists t$tbldraftposts;
   
    
    drop table if exists t$tblfilterskills;
   
    
    drop table if exists t$tblfiltermodules;
   
    
    drop table if exists t$tblfilterteams;
   
    
    drop table if exists t$tbldatefilters;
   
    
    drop table if exists t$tblrelevancefilters;
  
end;
$function$
;