CREATE OR REPLACE PROCEDURE public.get_journey_analytics_by_learning_hours(IN par_journeyid integer, IN par_adminuserid integer DEFAULT NULL::integer, IN par_includeinactiveusers numeric DEFAULT 0, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_userscount integer default (select
        count(1)
        from t$tblfiltereduserids);
    var_recommendedlearninghours numeric(18, 2) default (select
        sum(target_learning_hours)
        from public.journey_skill_enrollments
        inner join t$tblfiltereduserids
            on t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
        where journey_id = par_journeyid) / var_userscount;
    var_minimumrecommendedlearninghours numeric(18, 2) default (select
        min(totalrecommendedlearninghrs)
        from t$tmpjourneyuserdetails);
    var_maximunrecommendedlearninghours numeric(18, 2) default (select
        max(totalrecommendedlearninghrs)
        from t$tmpjourneyuserdetails);
begin
    create temporary table t$tblfiltereduserids
    (user_id integer);
    call public.filteruserids$tmp(null, null, null, null, null, par_adminuserid, null, null, null, null, null, null, par_journeyid, par_includeinactiveusers, null, null);
    insert into t$tblfiltereduserids
    select
        *
        from filteruserids$tmptbl;
    create temporary table t$tmpjourneyskilldetails
    (skillid integer,
        disprzskillid integer,
        skillname text,
        totalrecommendedlearninghrs numeric(18, 2));
    create temporary table t$tmpjourneyuserdetails
    (userid integer,
        totalrecommendedlearninghrs numeric(18, 2));
    insert into t$tmpjourneyuserdetails
    select
        t$tblfiltereduserids.user_id, sum(target_learning_hours)
        from public.journey_skill_enrollments
        inner join t$tblfiltereduserids
            on t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
        where journey_id = par_journeyid
        group by t$tblfiltereduserids.user_id;
    insert into t$tmpjourneyskilldetails
    select
        s.skill_id, s.disprz_skill_id, s.skill_name, (select
            sum(target_learning_hours)
            from public.journey_skill_enrollments
            inner join t$tblfiltereduserids
                on t$tblfiltereduserids.user_id = journey_skill_enrollments.user_id
            where journey_id = par_journeyid and skill_id = s.skill_id)
        from public.journey_skills_plan as jsp
        inner join public.skills as s
            on jsp.skill_id = s.skill_id
        where jsp.journey_id = par_journeyid;
    open p_refcur for
    select
        skillid, skillname, cast ((totalrecommendedlearninghrs / var_userscount) as numeric(18, 2)) as avgrecommendedlearninghours, var_recommendedlearninghours as journeyrecommendedlearninghours, cast (((cast ((totalrecommendedlearninghrs / var_userscount) as numeric(18, 5)) / var_recommendedlearninghours) * 100) as numeric(18, 5)) as skillpercentage, var_minimumrecommendedlearninghours as minrecommendedlearninghours, var_maximunrecommendedlearninghours as maxrecommendedlearinghours
        from t$tmpjourneyskilldetails;
    /*
    
    drop table if exists t$tblfiltereduserids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tmpjourneyskilldetails;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tmpjourneyuserdetails;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;