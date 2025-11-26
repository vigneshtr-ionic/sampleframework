CREATE OR REPLACE FUNCTION public.fn_trgafterdelete_evaluation_responses()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
/* - */
/* -<<< End of Script 2 >>>--- */
/* -<<< Start of Script 3 >>>--- */
/* - */
/* - filename: SqlSchema/Triggers/TrgAfterDelete_Evaluation_Responses.sql */
/* - */
DECLARE
    var_evaluationId INTEGER;
    var_evaluationRunId INTEGER;
    var_evaluatorUserId INTEGER;
    var_evaluationQuestionId INTEGER;
    var_externalQuestionId VARCHAR(100);
    var_points INTEGER;
    var_yesOrNo INTEGER;
    var_choice TEXT;
    evaluation_responses_delete_trg_cursor CURSOR FOR
    SELECT
        deleted.evaluation_id, deleted.evaluation_run_id, deleted.evaluator_user_id, deleted.evaluation_question_id, deleted.external_question_id, deleted.points, deleted.yes_or_no, deleted.choice
        FROM deleted
        JOIN public.evaluations AS e
            ON e.evaluation_id = deleted.evaluation_id
        WHERE
        /* restricting OJT checkpoints here to support partial save */
        e.evaluation_type NOT IN (3, 5) OR (e.evaluation_type = 3 AND (SELECT
            evaluation_status
            FROM public.evaluation_audiences
            WHERE evaluation_id = deleted.evaluation_id AND evaluator_user_id = deleted.evaluator_user_id AND evaluation_run_id = deleted.evaluation_run_id
            LIMIT 1) = 1);
    var_count INTEGER;
    var_sum NUMERIC(18, 0);
    var_questionType INTEGER;
BEGIN
    OPEN evaluation_responses_delete_trg_cursor;
    FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO var_evaluationId, var_evaluationRunId, var_evaluatorUserId, var_evaluationQuestionId, var_externalQuestionId, var_points, var_yesOrNo, var_choice;

    WHILE (CASE FOUND::INT
        WHEN 0 THEN - 1
        ELSE 0
    END) = 0 LOOP
        var_questionType := NULL;
        SELECT
            evaluation_question_type
            INTO var_questionType
            FROM public.evaluation_questions
            WHERE evaluation_id = var_evaluationId AND (evaluation_question_id = var_evaluationQuestionId OR var_evaluationQuestionId IS NULL) AND (LOWER(external_question_id) = LOWER(var_externalQuestionId) OR var_externalQuestionId IS NULL);
        /* Update Count Aggregate */
        
       
        UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = ISNULL(Aggregation_Value,0) - 1
        	where
        	Evaluation_Id  = var_evaluationId
        	and (Evaluation_Run_Id = var_evaluationRunId or Evaluation_Run_Id is null)
        	and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
        	and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
        	and Aggregation_Type = 1
        	and ISNULL(Aggregation_Value,0) <> 0;
			
			select  ISNULL(Aggregation_Value,0) - 1 into var_count from Evaluation_Aggregations		  
        	where
        	Evaluation_Id  = var_evaluationId
        	and (Evaluation_Run_Id = var_evaluationRunId or Evaluation_Run_Id is null)
        	and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
        	and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
        	and Aggregation_Type = 1
        	and ISNULL(Aggregation_Value,0) <> 0;
        
        /* Update SUM Aggregate */
        
        
        UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(),Aggregation_Value = ISNULL(Aggregation_Value,0) - ISNULL(var_points,0)
        	where
        	Evaluation_Id  = var_evaluationId
        	and (Evaluation_Run_Id = var_evaluationRunId or Evaluation_Run_Id is null)
        	and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
        	and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
        	and Aggregation_Type = 2
        	and ISNULL(Aggregation_Value,0) <> 0;
			
        select  (ISNULL(Aggregation_Value,0) - ISNULL(var_points,0)) into var_sum   from  Evaluation_Aggregations
        	where
        	Evaluation_Id  = var_evaluationId
        	and (Evaluation_Run_Id = var_evaluationRunId or Evaluation_Run_Id is null)
        	and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
        	and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
        	and Aggregation_Type = 2
        	and ISNULL(Aggregation_Value,0) <> 0;
        /* Update AVG Aggregate */
        UPDATE public.evaluation_aggregations
        SET updated_on = timezone('UTC', CURRENT_TIMESTAMP(6)), aggregation_value =
        CASE
            WHEN var_count <> 0 THEN var_sum / var_count
            ELSE 0
        END
            WHERE evaluation_id = var_evaluationId AND (evaluation_run_id = var_evaluationRunId OR evaluation_run_id IS NULL) AND (evaluation_question_id = var_evaluationQuestionId OR var_evaluationQuestionId IS NULL) AND (LOWER(external_question_id) = LOWER(var_externalQuestionId) OR var_externalQuestionId IS NULL) AND aggregation_type = 3 AND COALESCE(aggregation_value, 0) <> 0;
        /* Updating Choices for COUNT */

        IF var_questionType = 1 THEN
            
            UPDATE Evaluation_Aggregations set Choices =
						jsonb_set(Choices, (select json_agg(temp1) from 
            			(
            				select Choices->>'label',
            				case
            				when Choices->>'label' = var_points::varchar(5) then (Choices->>'aggregateValue')::DECIMAL + 1
            				else Choices->>'aggregateValue'
            				end as aggregateValue from jsonb_elements(Choices)
            				
            			) as temp1)),
            			Updated_On = GETUTCDATE()
            			where
            			Evaluation_Id  = var_evaluationId
            			and (Evaluation_Run_Id = var_evaluationRunId or Evaluation_Run_Id is null)
            			and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
            			and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
            			and Aggregation_Type in (1,3);
            

        ELSE
            IF var_questionType = 2 THEN
                UPDATE Evaluation_Aggregations set Choices =
                			jsonb_set(Choices, (select json_agg(temp1) from (
                				select Choices->>'label',
                				case
                				when Choices->>'label' = 'yes' and var_yesOrNo = true then (Choices->>'aggregateValue')::DECIMAL + 1
                				when Choices->>'label' = 'no' and var_yesOrNo = false then (Choices->>'aggregateValue')::DECIMAL + 1
                				else (Choices->>'aggregateValue')
                				end as aggregateValue
                				from jsonb_elements(Choices)
                			) as temp1)),
                			Updated_On = GETUTCDATE()
                			where
                			Evaluation_Id  = var_evaluationId
                			and (Evaluation_Run_Id = var_evaluationRunId or Evaluation_Run_Id is null)
                			and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                			and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                			and Aggregation_Type in (1,3);
              
            ELSE
                IF var_questionType = 3 THEN
                    UPDATE Evaluation_Aggregations set Choices =
                    			jsonb_set(Choices, (select json_agg(temp1) from (
                    				select Choices->>'label',
                    				case
                    				when
                    					Choices->>'label' = var_choice
                    					or
                    					(
                    						var_choice is json
                    						and
                    						exists
                    						(
                    							select
                    							ch->>'value'
                    							from
                    							json_elements(var_choice) as ch
                    							where ch->>'value' = label
                    						)
                    					)
                    				then (Choices->>'aggregateValue') + 1
                    				else (Choices->>'aggregateValue')
                    				end as aggregateValue
                    				from jsonb_elements(Choices)
                    				
                    			) as temp1)),
                    			Updated_On = GETUTCDATE()
                    			where
                    			Evaluation_Id  = var_evaluationId
                    			and (Evaluation_Run_Id = var_evaluationRunId or Evaluation_Run_Id is null)
                    			and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                    			and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                    			and Aggregation_Type in (1,3);
                END IF;
            END IF;
        END IF;
        FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO var_evaluationId, var_evaluationRunId, var_evaluatorUserId, var_evaluationQuestionId, var_externalQuestionId, var_points, var_yesOrNo, var_choice;
    END LOOP;
    RETURN NULL;
    CLOSE evaluation_responses_delete_trg_cursor;
    RETURN NULL;
END;
$function$
;