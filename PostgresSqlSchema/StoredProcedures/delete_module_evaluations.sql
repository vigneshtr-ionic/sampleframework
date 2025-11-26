CREATE OR REPLACE PROCEDURE public.delete_module_evaluations(IN par_moduleid text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_moduleevaluationids text default '';
    var_whereconditionforevaluation_id text;
begin
    begin
        
        var_moduleevaluationids := (select distinct
            string_agg(evaluation_id::text, ',')
            from public.evaluations
            where evaluation_entity_id = par_moduleid::integer and evaluation_type = 1);

        if (var_moduleevaluationids is not null and lower(var_moduleevaluationids) <> lower('')) then
            /* drop table if exists #tempevaluations */
            create temporary table t$tempevaluations
            (evaluation_id integer);
            insert into t$tempevaluations
            select
                value
                from string_split(var_moduleevaluationids, ',');
            var_whereconditionforevaluation_id := 'where evaluation_audiences.evaluation_id in (' || var_moduleevaluationids || ')';
            call public.insert_to_deleted_table('evaluation_audiences', var_whereconditionforevaluation_id);
            delete from public.evaluation_audiences
            using t$tempevaluations
                where t$tempevaluations.evaluation_id = evaluation_audiences.evaluation_id;
            var_whereconditionforevaluation_id := 'where evaluation_runs.evaluation_id in (' || var_moduleevaluationids || ')';
            call public.insert_to_deleted_table('evaluation_runs', var_whereconditionforevaluation_id);
            delete from public.evaluation_runs
            using t$tempevaluations
                where t$tempevaluations.evaluation_id = evaluation_runs.evaluation_id;
            var_whereconditionforevaluation_id := 'where evaluation_responses.evaluation_id in (' || var_moduleevaluationids || ')';
            call public.insert_to_deleted_table('evaluation_responses', var_whereconditionforevaluation_id);
            delete from public.evaluation_responses
            using t$tempevaluations
                where t$tempevaluations.evaluation_id = evaluation_responses.evaluation_id;
            var_whereconditionforevaluation_id := 'where evaluation_aggregations.evaluation_id in (' || var_moduleevaluationids || ')';
            call public.insert_to_deleted_table('evaluation_aggregations', var_whereconditionforevaluation_id);
            delete from public.evaluation_aggregations
            using t$tempevaluations
                where t$tempevaluations.evaluation_id = evaluation_aggregations.evaluation_id;
            /* evaluation_audiences_import_deleted table missing, so skipping adding deletion part */
            /* set @whereconditionforevaluation_id = 'where evaluation_audiences_import.evaluation_id in (' + @moduleevaluationids +')' */
            /* exec inserttodeletedtable 'evaluation_audiences_import',@whereconditionforevaluation_id; */
            delete from public.evaluation_audiences_import
            using t$tempevaluations
                where t$tempevaluations.evaluation_id = evaluation_audiences_import.evaluation_id;
            /* evaluation_questions_deleted column mismatch with evaluation_questions table, so skipping adding deletion part */
            delete from public.evaluation_questions
            using t$tempevaluations
                where t$tempevaluations.evaluation_id = evaluation_questions.evaluation_id;
            /* evaluations_deleted column mismatch with evaluations table, so skipping adding deletion part */
            /* set @whereconditionforevaluation_id = 'where evaluation.evaluation_id in (' + @moduleevaluationids +')' */
            /* exec inserttodeletedtable 'evaluations',@whereconditionforevaluation_id; */
            delete from public.evaluations
            using t$tempevaluations
                where t$tempevaluations.evaluation_id = evaluations.evaluation_id;
        end if;
       
        /* related evaluations for the module */
        exception
            when others then
                
                raise;
    end;
    
    
    drop table if exists t$tempevaluations;
    
end;
$procedure$
;