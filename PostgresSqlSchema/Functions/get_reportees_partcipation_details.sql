CREATE OR REPLACE FUNCTION public.get_reportees_partcipation_details(par_managerid integer, par_managertypeid integer, par_udffilterjson text)
 RETURNS TABLE(registeredusercount integer, activeinlast30daysusercount integer, inactiveformorethan30daysusercount integer, neverloggedinusercount integer, averageparticipationpercentage numeric)
 LANGUAGE plpgsql
AS $function$
declare
    var_registeredusercount integer;
    var_activeinlast30daysusercount integer;
    var_inactiveformorethan30daysusercount integer;
    var_neverloggedinusercount integer;
    var_averageparticipationpercentage numeric(18, 2);
begin
    /* drop table if exists #tblreporteeuserids */
    create temporary table t$tblreporteeuserids
    (user_id integer);
    call public.filteruserids$tmp(par_udffilterjson, par_managerid, par_managertypeid, 1, null, null, null, null, null, null, null, null, null, null, null);
    insert into t$tblreporteeuserids
    select
        *
        from filteruserids$tmptbl;
    var_registeredusercount := (select
        count(1)
        from t$tblreporteeuserids);
    var_activeinlast30daysusercount := (select
        count(distinct user_sessions.user_id)
        from public.user_sessions
        inner join t$tblreporteeuserids
            on user_sessions.user_id = t$tblreporteeuserids.user_id
        where login_time > cast ((timezone('utc', current_timestamp(6)))::timestamp + (- 29::numeric || ' day')::interval as date));
    var_inactiveformorethan30daysusercount := (select
        count(distinct user_sessions.user_id)
        from public.user_sessions
        inner join t$tblreporteeuserids
            on user_sessions.user_id = t$tblreporteeuserids.user_id
        where user_sessions.user_id not in (select
            user_sessions.user_id
            from public.user_sessions
            inner join t$tblreporteeuserids
                on user_sessions.user_id = t$tblreporteeuserids.user_id
            where login_time > cast ((timezone('utc', current_timestamp(6)))::timestamp + (- 29::numeric || ' day')::interval as date)));
    var_neverloggedinusercount := (select
        count(distinct t$tblreporteeuserids.user_id)
        from t$tblreporteeuserids
        left outer join public.user_sessions
            on t$tblreporteeuserids.user_id = user_sessions.user_id
        where user_sessions.user_id is null);

    if (var_registeredusercount > 0) then
        var_averageparticipationpercentage := cast (cast (var_activeinlast30daysusercount as numeric(18, 2)) / var_registeredusercount * 100 as numeric(18, 2));
    end if;
    return query
    select
        var_registeredusercount as registeredusercount, var_activeinlast30daysusercount as activeinlast30daysusercount, var_inactiveformorethan30daysusercount as inactiveformorethan30daysusercount, var_neverloggedinusercount as neverloggedinusercount, var_averageparticipationpercentage as averageparticipationpercentage;
    
    
    drop table if exists t$tblreporteeuserids;
    
end;
$function$
;