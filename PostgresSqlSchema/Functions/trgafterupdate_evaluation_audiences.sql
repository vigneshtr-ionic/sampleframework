CREATE OR REPLACE FUNCTION public.trgafterupdate_evaluation_audiences()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_userId INTEGER;
    var_evaluationRunId INTEGER;
    var_evaluationStatus INTEGER;
    var_oldEvaluationStatus INTEGER;
    evaluation_audiences_update_trg_cursor CURSOR FOR
    SELECT
        inserted.evaluation_run_id, inserted.evaluator_user_id, inserted.evaluation_status, deleted.evaluation_status
        FROM inserted
        INNER JOIN deleted
            ON inserted.evaluation_id = deleted.evaluation_id AND inserted.evaluation_run_id = deleted.evaluation_run_id AND inserted.evaluator_user_id = deleted.evaluator_user_id AND inserted.evaluatee_user_id = deleted.evaluatee_user_id;
BEGIN
    OPEN evaluation_audiences_update_trg_cursor;
    FETCH NEXT FROM evaluation_audiences_update_trg_cursor INTO var_evaluationRunId, var_userId, var_evaluationStatus, var_oldEvaluationStatus;

    WHILE (CASE FOUND::INT
        WHEN 0 THEN - 1
        ELSE 0
    END) = 0 LOOP
        IF var_evaluationStatus = 1 AND var_oldEvaluationStatus = 0 THEN
            UPDATE public.evaluation_runs
            SET audience_completed = COALESCE(audience_completed, 0) + 1
                WHERE evaluation_run_id = var_evaluationRunId;
        ELSE
            IF var_evaluationStatus = 0 AND var_oldEvaluationStatus = 1 THEN
                UPDATE public.evaluation_runs
                SET audience_completed = COALESCE(audience_completed, 1) - 1
                    WHERE evaluation_run_id = var_evaluationRunId;
            END IF;
        END IF;
        FETCH NEXT FROM evaluation_audiences_update_trg_cursor INTO var_evaluationRunId, var_userId, var_evaluationStatus, var_oldEvaluationStatus;
    END LOOP;
    RETURN NULL;
    CLOSE evaluation_audiences_update_trg_cursor;
    RETURN NULL;
END;
$function$
;