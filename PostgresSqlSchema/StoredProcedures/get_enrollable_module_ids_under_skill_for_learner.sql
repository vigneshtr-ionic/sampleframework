CREATE OR REPLACE PROCEDURE public.get_enrollable_module_ids_under_skill_for_learner(IN par_userid integer, IN par_skillid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
/* dis-3563 - learner navigation to skill modules pages should default to explore as needed */
declare
    var_unenrolledmoduleids text default '';
begin
    select
        string_agg(cast (modules.module_id as text), ',')
        into var_unenrolledmoduleids
        from public.modules
        where skill_id = coalesce(par_skillid, skill_id) and modules.module_id not in (select
            module_id
            from public.module_audiences
            where user_id = par_userid);
    create temporary table t$tblexplorablemoduleids
    (module_id integer not null);

    if length(var_unenrolledmoduleids) > 0 then
        call public.assessmoduleaccessibilityforlearners$tmp(var_unenrolledmoduleids, par_userid);
        insert into t$tblexplorablemoduleids (module_id)
        select
            *
            from assessmoduleaccessibilityforlearners$tmptbl;
    end if;
    open p_refcur for
    select
        module_id
        from t$tblexplorablemoduleids;
    /*
    
    drop table if exists t$tblexplorablemoduleids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;