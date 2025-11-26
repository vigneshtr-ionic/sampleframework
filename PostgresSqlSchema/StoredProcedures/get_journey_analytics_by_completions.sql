CREATE OR REPLACE PROCEDURE public.get_journey_analytics_by_completions(IN par_journeyid integer DEFAULT NULL::integer, IN par_adminuserid integer DEFAULT NULL::integer, IN par_includeinactiveusers numeric DEFAULT 0, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    create temporary table t$tblfiltereduserids
    (user_id integer);
    call public.filteruserids$tmp(null, null, null, null, null, par_adminuserid, null, null, null, null, null, null, par_journeyid, par_includeinactiveusers, null, null);
    insert into t$tblfiltereduserids
    select
        *
        from filteruserids$tmptbl;
    create temporary table t$tmptargetskillscores
    (userid integer,
        targetlearninghours numeric(18, 2));
    insert into t$tmptargetskillscores
    select
        journey_skill_enrollments.user_id, coalesce(sum(target_learning_hours), 0)
        from public.journey_skill_enrollments
        inner join t$tblfiltereduserids
            on t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
        where journey_id = par_journeyid
        group by journey_skill_enrollments.user_id;
    open p_refcur for
    select
        journey_users.user_id as userid, (public.getlearninghourscompletedonjourneybylearner(journey_users.user_id, par_journeyid) / 60) as timespent, targetlearninghours
        from public.journey_users
        inner join t$tblfiltereduserids
            on t$tblfiltereduserids.user_id = journey_users.user_id
        join t$tmptargetskillscores
            on journey_users.user_id = t$tmptargetskillscores.userid
        where journey_id = par_journeyid;
    /*
    
    drop table if exists t$tblfiltereduserids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tmptargetskillscores;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;