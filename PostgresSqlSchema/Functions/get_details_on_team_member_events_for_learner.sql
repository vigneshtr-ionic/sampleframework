CREATE OR REPLACE FUNCTION public.get_details_on_team_member_events_for_learner(par_userid integer)
 RETURNS TABLE(userid integer, firstname text, lastname text, profilepic text, usereventdata json)
 LANGUAGE plpgsql
AS $function$
begin
    /* if object_id('tempdb..#myteammembers') is not null */
    /* drop table #myteammembers */
    /* if object_id('tempdb..#memberevents') is not null */
    /* drop table #memberevents */
    /* if object_id('tempdb..#myteamids') is not null */
    /* drop table #myteamids */
    create temporary table t$myteammembers
    (userid integer);
    create temporary table t$memberevents
    (eventid integer null,
        eventtype integer null,
        /* 1 - module completion, 2 - module enrollment, 3 - quiz 100%, 4 - buzz posted, 5 - buzz commented */
        eventname varchar(200) null,
        eventdate timestamp without time zone null,
        memberid integer null);
    create temporary table t$myteamids
    (teamid integer null);
    insert into t$myteamids
    select distinct
        team_id as teamid
        from public.teams
        where (created_by = par_userid or team_id in (select
            team_id
            from public.team_members
            where member_id = par_userid and member_status = 2)) and is_disabled != 1;
    insert into t$myteammembers
    select distinct
        member_id
        from public.team_members
        join public.users
            on users.user_id = team_members.member_id and users.user_status = 1
        join t$myteamids
            on t$myteamids.teamid = team_members.team_id
        where member_id != par_userid and member_status = 2;
    /* insert module completions of team members into #memberevents */
    insert into t$memberevents
    select
        ma.module_id as eventid, 1 as eventtype, modules.module_name as eventname, completed_on as eventdate, a.userid as memberid
        from public.module_audiences as ma
        join t$myteammembers as a
            on a.userid = ma.user_id
        join public.modules
            on modules.module_id = ma.module_id
        where is_complete = 1 and extract(day from getutctime() - completed_on::timestamp) <= 7
        order by completed_on desc nulls last
        limit 10;
    /* insert module enrollments of team members into #memberevents */
    insert into t$memberevents
    select
        ma.module_id as eventid, 2 as eventtype, modules.module_name as eventname, published_on as eventdate, a.userid as memberid
        from public.module_audiences as ma
        join t$myteammembers as a
            on a.userid = ma.user_id
        join public.modules
            on modules.module_id = ma.module_id
        where is_complete = 0 and extract(day from getutctime()-   published_on::timestamp) <= 7
        order by published_on desc nulls last
        limit 10;
    /* insert quiz 100% scored by team members */
    insert into t$memberevents
    select
        lac.activity_id as eventid, 3 as eventtype, m.module_name as eventname, lac.completed_on as eventdate, a.userid as memberid
        from public.learner_activity_completion as lac
        inner join public.module_activities_mapping as map
            on map.activity_id = lac.activity_id
        inner join public.modules as m
            on m.module_id = map.module_id
        join t$myteammembers as a
            on a.userid = lac.user_id
        where lac.is_complete = 1 and lac.activity_score = 100 and extract(day from getutctime()-  lac.completed_on) <= 7
        order by lac.completed_on desc nulls last
        limit 1;
    /* insert buzz posts by team members */
    insert into t$memberevents
    select
        buzzposts.buzzpost_id as eventid, 4 as eventtype, teams.team_name as eventname, buzzposts.created_on as eventdate, a.userid as memberid
        from public.buzzposts
        join t$myteammembers as a
            on a.userid = buzzposts.created_by
        join public.teams
            on teams.team_id = buzzposts.buzz_context_id
        join t$myteamids
            on t$myteamids.teamid = buzzposts.buzz_context_id
        where buzz_context_type = 4 and extract(day from getutctime() - buzzposts.created_on::timestamp) <= 7
        order by buzzposts.created_on desc nulls last
        limit 1;
    /* insert buzz comments by team members */
    insert into t$memberevents
    select
        bp.buzzpost_id as eventid, 5 as eventtype, teams.team_name as eventname, bc.commented_on as eventdate, a.userid as memberid
        from public.buzzpost_comments as bc
        inner join public.buzzpost_views as bv
            on bv.view_id = bc.view_id and bv.buzzpost_id = bc.buzzpost_id
        inner join public.buzzposts as bp
            on bp.buzzpost_id = bv.buzzpost_id
        join t$myteammembers as a
            on a.userid = bv.user_id
        join public.teams
            on teams.team_id = bp.buzz_context_id
        join t$myteamids
            on t$myteamids.teamid = bp.buzz_context_id
        where bp.buzz_context_type = 4 and extract(day from getutctime()-  bc.commented_on::timestamp ) <= 7
        order by commented_on desc nulls last
        limit 1;
    return query 
    select
     us.user_id as userid,
     us.first_name as firstname,
     us.last_name as lastname,
     us.profile_pic as profilepic,
	 (select json_agg(temp1) from
     (select me.*  order by eventdate desc )as temp1 )as usereventdata
     from t$myteammembers tm
     inner join t$memberevents me on me.memberid = tm.userid  and me.eventid is not null
     inner join users us on us.user_id = tm.userid;
   
    
    drop table if exists t$myteammembers;
    
    drop table if exists t$memberevents;
   
    
    drop table if exists t$myteamids;

end;
$function$
;