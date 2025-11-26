CREATE OR REPLACE FUNCTION public.fn_trgafterinsert_evaluation_responses()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$

DECLARE
    var_evaluationId INTEGER;
    var_evaluationRunId INTEGER;
    var_evaluatorUserId INTEGER;
    var_evaluationQuestionId INTEGER;
    var_externalQuestionId VARCHAR(100);
    var_points INTEGER;
    var_yesOrNo boolean;
    var_choice TEXT;
    evaluation_responses_insert_trg_cursor CURSOR FOR
    SELECT
        inserted.evaluation_id, inserted.evaluation_run_id, inserted.evaluator_user_id, inserted.evaluation_question_id, inserted.external_question_id, inserted.points, inserted.yes_or_no, inserted.choice
        FROM inserted
        JOIN public.evaluations AS e
            ON e.evaluation_id = inserted.evaluation_id
        WHERE
        /* restricting OJT checkpoints here to support partial save */
        e.evaluation_type NOT IN (3, 5);
    var_count INTEGER;
    var_sum NUMERIC(18, 0);
    var_choices TEXT;
    var_questionType INTEGER;
BEGIN
    OPEN evaluation_responses_insert_trg_cursor;
    FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO var_evaluationId, var_evaluationRunId, var_evaluatorUserId, var_evaluationQuestionId, var_externalQuestionId, var_points, var_yesOrNo, var_choice;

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

        IF var_questionType != 1 OR (var_questionType = 1 AND var_points IS NOT NULL) THEN
           
            UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = COALESCE(Aggregation_Value,0) + 1
            		where
            		Evaluation_Id  = var_evaluationId
            		and Evaluation_Run_Id is null
            		and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
            		and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
            		and Aggregation_Type = 1;
			select Aggregation_Value into var_count from Evaluation_Aggregations where
            		Evaluation_Id  = var_evaluationId
            		and Evaluation_Run_Id is null
            		and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
            		and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
            		and Aggregation_Type = 1;
           
            
            UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(),Aggregation_Value = COALESCE(Aggregation_Value,0) + ISNULL(var_points,0)
            		where
            		Evaluation_Id  = var_evaluationId
            		and Evaluation_Run_Id is null
            		and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
            		and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
            		and Aggregation_Type = 2;
             select   COALESCE(Aggregation_Value,0) + COALESCE(var_points,0) into var_sum from Evaluation_Aggregations where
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
        END IF;

        IF var_evaluationRunId IS NOT NULL THEN
            /* Count Aggregation */
            IF var_questionType != 1 OR (var_questionType = 1 AND var_points IS NOT NULL) THEN
                
                UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = ISNULL(Aggregation_Value,0) + 1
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
                
              
                UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(var_points,0)
                				where
                				Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id = var_evaluationRunId
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 2;
                select   ISNULL(Aggregation_Value,0) + ISNULL(var_points,0) into var_sum  from Evaluation_Aggregations where
                				Evaluation_Id  = var_evaluationId
                				and Evaluation_Run_Id = var_evaluationRunId
                				and (Evaluation_Question_Id = var_evaluationQuestionId or var_evaluationQuestionId is null)
                				and (External_Question_Id = var_externalQuestionId or var_externalQuestionId is null)
                				and Aggregation_Type = 2;
                
                UPDATE public.evaluation_aggregations
                SET updated_on = timezone('UTC', CURRENT_TIMESTAMP(6)), aggregation_value =
                CASE
                    WHEN var_count <> 0 THEN var_sum / var_count
                    ELSE 0
                END
                    WHERE evaluation_id = var_evaluationId AND evaluation_run_id = var_evaluationRunId AND (evaluation_question_id = var_evaluationQuestionId OR var_evaluationQuestionId IS NULL) AND (LOWER(external_question_id) = LOWER(var_externalQuestionId) OR var_externalQuestionId IS NULL) AND aggregation_type = 3;
            END IF;
        END IF;
        /* Updating Choices for COUNT */

        IF var_questionType = 1 THEN
            
            UPDATE Evaluation_Aggregations set Choices =
						jsonb_set(Choices,'{}', (select json_agg(temp1)::jsonb from 
            			(
            				select choice->>'label',
            				case
            				when choice->>'label' = var_points::varchar(5) then (choice->>'aggregateValue')::DECIMAL + 1
            				else (choice->>'aggregateValue')::DECIMAL
            				end as aggregateValue from jsonb_array_elements(Choices) choice
            				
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
                			jsonb_set(Choices,'{}', (select json_agg(temp1)::jsonb from (
                				select choice->>'label',
                				case
                				when choice->>'label' = 'yes' and var_yesOrNo = true then (choice->>'aggregateValue')::DECIMAL + 1
                				when choice->>'label' = 'no' and var_yesOrNo = false then (choice->>'aggregateValue')::DECIMAL + 1
                				else (Choices->>'aggregateValue')::DECIMAL
                				end as aggregateValue
                				from jsonb_array_elements(Choices) choice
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
                    			jsonb_set(Choices, '{}', (select json_agg(temp1)::jsonb from (
                    				select choice->>'label',
                    				case
                    				when
                    					choice->>'label' = var_choice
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
                    				then (choice->>'aggregateValue')::decimal + 1
                    				else (choice->>'aggregateValue')::decimal
                    				end as aggregateValue
                    				from jsonb_array_elements(Choices) choice
                    				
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
        FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO var_evaluationId, var_evaluationRunId, var_evaluatorUserId, var_evaluationQuestionId, var_externalQuestionId, var_points, var_yesOrNo, var_choice;
    END LOOP;
    RETURN NULL;
    CLOSE evaluation_responses_insert_trg_cursor;
    RETURN NULL;
END;
$function$
;