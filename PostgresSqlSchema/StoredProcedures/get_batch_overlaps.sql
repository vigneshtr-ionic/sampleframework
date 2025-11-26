CREATE OR REPLACE PROCEDURE public.get_batch_overlaps(IN par_userids text, IN par_startdate timestamp without time zone, IN par_enddate timestamp without time zone, IN par_batchid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
begin
    create temporary table t$tbluserids
    (userid integer);
    insert into t$tbluserids
    select
        value
        from string_split(par_userids, ',');
    open p_refcur for
    select
        u.user_id as userid, u.user_name as username, u.display_name as userfullname, mb.batch_id as batchid, mb.batch_name as batchname, m.module_name as modulename, mb.batch_start_date as batchstartdate, mb.batch_end_date as batchenddate
        from public.classroom_module_users as cmu
        join public.module_batches as mb
            on cmu.batch_id = mb.batch_id
        join t$tbluserids
            on cmu.user_id = t$tbluserids.userid
        join public.modules as m
            on mb.module_id = m.module_id
        join public.users as u
            on cmu.user_id = u.user_id
        where mb.batch_start_date between par_startdate and par_enddate or mb.batch_end_date between par_startdate and par_enddate or mb.batch_start_date < par_startdate and mb.batch_end_date > par_enddate and cmu.batch_id != par_batchid;
    /*
    
    drop table if exists t$tbluserids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;