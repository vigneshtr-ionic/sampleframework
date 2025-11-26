CREATE OR REPLACE FUNCTION public.evaluations_getavgandcountaggregatesforentity(par_entityid integer, par_runentityid integer, par_evaluationtype integer, INOUT p_refcur refcursor, INOUT p_refcur_2 refcursor)
 RETURNS record
 LANGUAGE plpgsql
AS $function$
/* - */
/* -<<< End of Script 1 >>>--- */
/* -<<< Start of Script 2 >>>--- */
/* - */
/* - filename: SqlSchema/Procedures/dbo.Evaluations_GetAvgAndCountAggregatesForEntity.StoredProcedure.sql */
/* - */
DECLARE
    var_syncedEntityId INTEGER DEFAULT 0;
BEGIN
    IF (par_evaluationType = 4) THEN
        
		select  Journey_Id  into var_syncedEntityId from Learner_Journeys where Journey_Id = @entityId and Journey_MetaData is not null and Journey_MetaData <> '' and Journey_MetaData is json  and (Journey_MetaData->>'syncedToEvaluations')::BOOLEAN = true limit 1;      
        BEGIN
        END;
    ELSE
        IF par_runEntityId IS NULL THEN
            var_syncedEntityId := (SELECT
                module_id
                FROM public.modules
                WHERE module_id = par_entityId
                LIMIT 1);
        ELSE
            var_syncedEntityId := (SELECT
                batch_id
                FROM public.module_batches
                WHERE module_id = par_entityId AND batch_id = par_runEntityId
                LIMIT 1);
        END IF;
    END IF;

    IF par_runEntityId IS NULL THEN
        IF (var_syncedEntityId > 0) THEN
            OPEN p_refcur FOR
            SELECT
                question.evaluation_question_id AS questionid, question.external_question_id AS externalquestionid, evaluation_question AS question, evaluation_question_type AS questiontype, avgaggregate.aggregation_value AS avgvalue, avgaggregate.choices AS avgvalueofchoices, countaggregate.aggregation_value AS countvalue, countaggregate.choices AS countvalueofchoices,
                CASE
                    WHEN evaluation_question_type = 4 THEN (SELECT
                        string_agg(response_text, '~~~')
                        FROM public.evaluation_responses
                        WHERE evaluation_id = question.evaluation_id AND evaluation_question_id = question.evaluation_question_id)
                END AS allresponsetexts, group_name AS groupname, runs.audience_completed AS audiencecompleted
                FROM public.evaluations
                INNER JOIN public.evaluation_runs AS runs
                    ON evaluations.evaluation_id = runs.evaluation_id
                INNER JOIN public.evaluation_questions AS question
                    ON evaluations.evaluation_id = question.evaluation_id
                INNER JOIN public.evaluation_aggregations AS avgaggregate
                    ON evaluations.evaluation_id = avgaggregate.evaluation_id AND (question.evaluation_question_id = avgaggregate.evaluation_question_id OR LOWER(question.external_question_id) = LOWER(avgaggregate.external_question_id))
                INNER JOIN public.evaluation_aggregations AS countaggregate
                    ON evaluations.evaluation_id = countaggregate.evaluation_id AND (question.evaluation_question_id = countaggregate.evaluation_question_id OR LOWER(question.external_question_id) = LOWER(countaggregate.external_question_id))
                WHERE evaluation_entity_id = par_entityId AND evaluation_type = par_evaluationType AND countaggregate.aggregation_type = 1 AND avgaggregate.aggregation_type = 3 AND countaggregate.evaluation_run_id IS NULL AND avgaggregate.evaluation_run_id IS NULL;
        END IF;
    ELSE
        IF (var_syncedEntityId > 0) THEN
            OPEN p_refcur_2 FOR
            SELECT
                question.evaluation_question_id AS questionid, question.external_question_id AS externalquestionid, evaluation_question AS question, evaluation_question_type AS questiontype, avgaggregate.aggregation_value AS avgvalue, avgaggregate.choices AS avgvalueofchoices, countaggregate.aggregation_value AS countvalue, countaggregate.choices AS countvalueofchoices,
                CASE
                    WHEN evaluation_question_type = 4 THEN (SELECT
                        string_agg(response_text, '~~~')
                        FROM public.evaluation_responses
                        WHERE evaluation_id = question.evaluation_id AND evaluation_run_id = avgaggregate.evaluation_run_id AND evaluation_question_id = question.evaluation_question_id)
                END AS allresponsetexts, group_name AS groupname, runs.audience_completed AS audiencecompleted
                FROM public.evaluations
                INNER JOIN public.evaluation_runs AS runs
                    ON evaluations.evaluation_id = runs.evaluation_id
                INNER JOIN public.evaluation_questions AS question
                    ON evaluations.evaluation_id = question.evaluation_id
                INNER JOIN public.evaluation_aggregations AS avgaggregate
                    ON evaluations.evaluation_id = avgaggregate.evaluation_id AND runs.evaluation_run_id = avgaggregate.evaluation_run_id AND (question.evaluation_question_id = avgaggregate.evaluation_question_id OR LOWER(question.external_question_id) = LOWER(avgaggregate.external_question_id))
                INNER JOIN public.evaluation_aggregations AS countaggregate
                    ON evaluations.evaluation_id = countaggregate.evaluation_id AND runs.evaluation_run_id = countaggregate.evaluation_run_id AND (question.evaluation_question_id = countaggregate.evaluation_question_id OR LOWER(question.external_question_id) = LOWER(countaggregate.external_question_id))
                WHERE evaluation_entity_id = par_entityId AND evaluation_type = par_evaluationType AND countaggregate.aggregation_type = 1 AND avgaggregate.aggregation_type = 3 AND runs.evaluation_run_entity_id = par_runEntityId;
        END IF;
    END IF;
END;
$function$
;