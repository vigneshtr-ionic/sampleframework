CREATE OR REPLACE FUNCTION public.fn_trgafterdelete_evaluation_audiences()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
declare
    var_evaluatoruserid integer;
    var_evaluteeuserid integer;
    var_evaluationid integer;
    var_evaluationrunid integer;
    var_evaluationstatus integer;
    evaluation_audiences_delete_trg_cursor cursor for
    select
        evaluation_id, evaluation_run_id, evaluator_user_id, evaluatee_user_id, evaluation_status
        from deleted;
begin
    open evaluation_audiences_delete_trg_cursor;
    fetch next from evaluation_audiences_delete_trg_cursor into var_evaluationid, var_evaluationrunid, var_evaluatoruserid, var_evaluteeuserid, var_evaluationstatus;

    while (case found::int
        when 0 then - 1
        else 0
    end) = 0 loop
        delete from public.evaluation_responses
            where evaluation_id = var_evaluationid and evaluation_run_id = var_evaluationrunid and evaluator_user_id = var_evaluatoruserid and evaluatee_user_id = var_evaluteeuserid;
        update public.evaluation_runs
        set audience_count = audience_count - 1
            where evaluation_run_id = var_evaluationrunid and audience_count is not null;

        if var_evaluationstatus = 1 then
            update public.evaluation_runs
            set audience_completed = audience_completed - 1
                where evaluation_run_id = var_evaluationrunid and audience_completed is not null;
        end if;
        fetch next from evaluation_audiences_delete_trg_cursor into var_evaluationid, var_evaluationrunid, var_evaluatoruserid, var_evaluteeuserid, var_evaluationstatus;
    end loop;
    return null;
    close evaluation_audiences_delete_trg_cursor;
    return null;
end;
$function$
;