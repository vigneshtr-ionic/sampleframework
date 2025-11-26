CREATE OR REPLACE FUNCTION public.trgafterinsert_evaluation_audiences()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_userId INTEGER;
    var_evaluationRunId INTEGER;
    evaluation_audiences_insert_trg_cursor CURSOR FOR
    SELECT
        evaluation_run_id, evaluator_user_id
        FROM inserted;
BEGIN
    OPEN evaluation_audiences_insert_trg_cursor;
    FETCH NEXT FROM evaluation_audiences_insert_trg_cursor INTO var_evaluationRunId, var_userId;

    WHILE (CASE FOUND::INT
        WHEN 0 THEN - 1
        ELSE 0
    END) = 0 LOOP
        UPDATE public.evaluation_runs
        SET audience_count = COALESCE(audience_count, 0) + 1
            WHERE evaluation_run_id = var_evaluationRunId;
        FETCH NEXT FROM evaluation_audiences_insert_trg_cursor INTO var_evaluationRunId, var_userId;
    END LOOP;
    RETURN NULL;
    CLOSE evaluation_audiences_insert_trg_cursor;
    RETURN NULL;
END;
$function$
;