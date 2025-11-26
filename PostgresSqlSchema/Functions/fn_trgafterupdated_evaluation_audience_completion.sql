CREATE OR REPLACE FUNCTION public.fn_trgafterupdated_evaluation_audience_completion()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
/* - */
/* -<<< End of Script 4 >>>--- */
/* -<<< Start of Script 5 >>>--- */
/* - */
/* - filename: SqlSchema/Triggers/TrgAfterUpdated_Evaluation_Audience_Completion.sql */
/* - */
DECLARE
    update$Evaluation_Status BOOLEAN;
    var_evaluationId INTEGER;
    var_evaluationRunId INTEGER;
    var_evaluatorUserId INTEGER;
    var_evaluationQuestionId INTEGER;
    var_externalQuestionId VARCHAR(100);
    var_points INTEGER;
    var_yesOrNo NUMERIC(1, 0);
    var_choice TEXT;
    evaluation_responses_cursor CURSOR FOR
    SELECT
        er.evaluation_id, er.evaluation_run_id, er.evaluator_user_id, er.evaluation_question_id, er.external_question_id, er.points, er.yes_or_no, er.choice
        FROM inserted AS ea
        JOIN deleted AS dea
            ON ea.evaluation_audience_id = dea.evaluation_audience_id
        JOIN public.evaluations AS e
            ON e.evaluation_id = ea.evaluation_id
        JOIN public.evaluation_responses AS er
            ON er.evaluation_id = ea.evaluation_id AND er.evaluation_run_id = ea.evaluation_run_id AND er.evaluator_user_id = ea.evaluator_user_id AND er.evaluatee_user_id = ea.evaluatee_user_id
        WHERE
        /* including OJT type also to support partial save */
        e.evaluation_type IN (3, 5) AND ea.evaluation_status =
        CASE
            WHEN e.evaluation_type = 5 THEN 7
            ELSE 1
        END AND dea.evaluation_status <>
        CASE
            WHEN e.evaluation_type = 5 THEN 7
            ELSE 1
        END;
    var_count INTEGER;
    var_sum NUMERIC(18, 0);
    var_choices TEXT;
    var_questionType INTEGER;
BEGIN
    CASE TG_OP
        WHEN 'INSERT' THEN
            update$Evaluation_Status = TRUE;
        WHEN 'UPDATE' THEN
            update$Evaluation_Status = ((SELECT
                array_agg(Evaluation_Status)
                FROM deleted) != (SELECT
                array_agg(Evaluation_Status)
                FROM inserted));
        ELSE
            update$Evaluation_Status := FALSE;
    END CASE;

    IF update$Evaluation_Status THEN
        OPEN evaluation_responses_cursor;
        FETCH NEXT FROM evaluation_responses_cursor INTO var_evaluationId, var_evaluationRunId, var_evaluatorUserId, var_evaluationQuestionId, var_externalQuestionId, var_points, var_yesOrNo, var_choice;

        WHILE (CASE FOUND::INT
            WHEN 0 THEN - 1
            ELSE 0
        END) = 0 LOOP
            var_count := NULL;
            var_questionType := NULL;
            var_choices := NULL;
            var_sum := NULL;
            SELECT
                evaluation_question_type
                INTO var_questionType
                FROM public.evaluation_questions
                WHERE evaluation_id = var_evaluationId AND (evaluation_question_id = var_evaluationQuestionId OR var_evaluationQuestionId IS NULL) AND (LOWER(external_question_id) = LOWER(var_externalQuestionId) OR var_externalQuestionId IS NULL);
            /* Count Aggregation for NULL */
            
           
           
					
					
			UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = ISNULL(Aggregation_Value,0) + 1
                				where
                				Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id is null
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 1;
			select COALESCE(Aggregation_Value,0) + 1 from Evaluation_Aggregations into var_count WHERE
			Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id is null
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 1;
			
			
            
            /* SUM Aggregation  for NULL */
            
           
           
             UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(),Aggregation_Value = COALESCE(Aggregation_Value,0) + COALESCE(var_points,0)
                				where
                				Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id is null 
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 2;
			 select   COALESCE(Aggregation_Value,0) + COALESCE(var_points,0) into var_sum  from Evaluation_Aggregations where
			 Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id is null 
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 2;
			 
			 
            /* AVG Aggregation for NULL */
            UPDATE public.evaluation_aggregations
            SET updated_on = timezone('UTC', CURRENT_TIMESTAMP(6)), aggregation_value =
            CASE
                WHEN var_count <> 0 THEN var_sum / var_count
                ELSE 0
            END
                WHERE evaluation_id = var_evaluationId AND evaluation_run_id IS NULL AND (evaluation_question_id = var_evaluationQuestionId OR var_evaluationQuestionId IS NULL) AND (LOWER(external_question_id) = LOWER(var_externalQuestionId) OR var_externalQuestionId IS NULL) AND aggregation_type = 3;

            IF var_evaluationRunId IS NOT NULL THEN
                /* Count Aggregation */
                
                 UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = COALESCE(Aggregation_Value,0) + 1
                				where
                				Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id = var_evaluationRunId
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 1;
                select COALESCE(Aggregation_Value,0) + 1 from Evaluation_Aggregations into var_count where
                				Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id = var_evaluationRunId
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 1;
                
              
                UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(),Aggregation_Value = COALESCE(Aggregation_Value,0) + COALESCE(var_points,0)
                				where
                				Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id = var_evaluationRunId
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 2;
                select   COALESCE(Aggregation_Value,0) + COALESCE(var_points,0) into var_sum  from Evaluation_Aggregations where
                				Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id = var_evaluationRunId
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 2;
                /* AVG Aggregation */
                UPDATE public.evaluation_aggregations
                SET updated_on = timezone('UTC', CURRENT_TIMESTAMP(6)), aggregation_value =
                CASE
                    WHEN var_count <> 0 THEN var_sum / var_count
                    ELSE 0
                END
                    WHERE evaluation_id = var_evaluationId AND evaluation_run_id = var_evaluationRunId AND (evaluation_question_id = var_evaluationQuestionId OR var_evaluationQuestionId IS NULL) AND (LOWER(external_question_id) = LOWER(var_externalQuestionId) OR var_externalQuestionId IS NULL) AND aggregation_type = 3;
            END IF;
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
                    
                        BEGIN
                        END;
                    END IF;
                END IF;
            END IF;
            FETCH NEXT FROM evaluation_responses_cursor INTO var_evaluationId, var_evaluationRunId, var_evaluatorUserId, var_evaluationQuestionId, var_externalQuestionId, var_points, var_yesOrNo, var_choice;
        END LOOP;
        CLOSE evaluation_responses_cursor;
    END IF;
    RETURN NULL;
END;
$function$
;