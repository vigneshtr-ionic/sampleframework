CREATE OR REPLACE PROCEDURE public.self_paced_audience_bulkinsert(IN par_useridsjson text, IN par_moduleid integer, IN par_duedate timestamp without time zone, IN par_publishedon timestamp without time zone, IN par_enrollmenttype integer)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_now timestamp without time zone default timezone('utc', current_timestamp(6));
begin
    create temporary table t$tblinputuserids
    (user_id integer);
    create temporary table t$tblusertoinsert
    (user_id integer);
    
    insert into t$tblinputuserids
    	   select value::int from json_array_elements_text(par_useridsjson::json);
    
    insert into t$tblusertoinsert
    select
        t$tblinputuserids.user_id
        from t$tblinputuserids
        left outer join public.module_audiences
            on t$tblinputuserids.user_id = module_audiences.user_id and module_audiences.module_id = par_moduleid
        where module_audiences.user_id is null;
    insert into public.module_audiences (user_id, module_id, completion_due_date, published_on, updated_on, is_replay_accessible, enrollment_type)
    select
        user_id, par_moduleid, par_duedate, par_publishedon, var_now, true, par_enrollmenttype
        from t$tblusertoinsert;
    
    
    drop table if exists t$tblinputuserids;
   
    drop table if exists t$tblusertoinsert;
   
end;
$procedure$
;