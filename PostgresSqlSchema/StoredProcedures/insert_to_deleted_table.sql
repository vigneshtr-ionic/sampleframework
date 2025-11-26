CREATE OR REPLACE PROCEDURE public.insert_to_deleted_table(IN par_tablename character varying, IN par_wherecondition text)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
declare
    var_modulesurvey varchar(10) default '1';
    var_standalonesurvey varchar(10) default '3';
    var_columns text;
	var_eval_columns text;
    var_query text;
begin
    begin
      SELECT string_agg(column_name,',') into var_columns
  FROM information_schema.columns   where table_name   = par_tablename and  column_name not in ('global_row_id','updated_on','id') and is_generated<>'ALWAYS'   ;
      
        if not lower(par_tablename) like lower('evaluation%') then
            /* for archived table we are not managing separate deleted table */
            if lower(par_tablename) = lower('user_sessions_archived') then
                var_query := 'insert into user_sessions_deleted (' || var_columns || ',updated_on) select ' || var_columns || ',getutcdate() from ' || par_tablename || ' ' || par_wherecondition || ';';
            else
                var_query := 'insert into ' || par_tablename || '_deleted (' || var_columns || ',updated_on) select ' || var_columns || ',getutcdate() from ' || par_tablename || ' ' || par_wherecondition || ';';
            end if;
        else
            /* for evaluation we have to insert in delete tables based on evaluation type */
			var_eval_columns:= replace(var_columns,'evaluation_',par_tablename ||'.'|| 'evaluation_' );
			var_eval_columns:= replace(var_eval_columns,'tenant_id',par_tablename ||'.'|| 'tenant_id' );
            var_query := 'insert into ' || par_tablename || '_deleted (' || var_columns || ',updated_on) select ' || var_eval_columns || ',getutcdate() 
			from ' || par_tablename || ' inner join evaluations on ' || par_tablename || '.evaluation_id = evaluations.evaluation_id ' || par_wherecondition || ' and evaluation_type in (' || var_modulesurvey || ',' || var_standalonesurvey || ')';
        end if;
        EXECUTE  var_query;
        
        exception
            when others then
               
                raise;
    end;
end;
$procedure$
;