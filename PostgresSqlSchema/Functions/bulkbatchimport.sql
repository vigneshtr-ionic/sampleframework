CREATE OR REPLACE FUNCTION public.bulkbatchimport(par_batchdetails text, par_userid integer)
 RETURNS TABLE(batch_id integer)
 LANGUAGE plpgsql
AS $function$
/* - */
/* -<<< end of script 1 >>>--- */
/* -<<< start of script 2 >>>--- */
/* - */
/* - filename: sqlschema/procedures/dbo.bulkbatchsessionimport.storedprocedure.sql */
/* - */
DECLARE
	var_batch_id int;
	var_module_id int;

begin
    drop table if exists t$temptable;
    create temporary table t$temptable
    (batchid integer,
        moduleid integer,
        sessiondetails text);
	drop table if exists t$module_batches;
	create temporary table t$module_batches
	(
	batch_id int, module_id int, created_by text, batch_start_date timestamp, 
	batch_end_date timestamp, batch_name text,batch_status int, batch_metadata jsonb, 
	session_details text
	);
	drop table if exists t$temptable3;
	create temporary table t$temptable2
	(
	batch_id int);
	
	insert into t$temptable3 
	select batch_id from module_batches;
	
	insert into t$module_batches
	select (bd->>'Batch_Id')::int as batch_id ,
		(bd->>'Module_Id')::int as module_id,
		bd->>'Created_By' as created_by,
		(bd->>'Batch_Start_Date')::timestamp as batch_start_date,
		(bd->>'Batch_End_Date')::timestamp as batch_end_date,
		bd->>'Batch_Name' as batch_name,
		(bd->>'Batch_Status')::int as batch_status,
		(bd->>'Batch_MetaData')::jsonb as batch_metadata,
		bd->>'Session_Details' as session_details	
	from 
	jsonb_array_elements  (par_batchdetails::jsonb);
	
	update t$module_batches set batch_metadata= jsonb_set( batch_metadata, 'rownum',row_number() over()::text);
	
	delete from t$module_batches where batch_id in (select batch_id from t$temptable3 );
	
    insert into module_batches 
	(module_id, updated_on, created_by, created_on, batch_start_date, batch_end_date,   
          batch_name, batch_status, batch_metadata )
		select 
		module_id, getutcdate(),created_by, getutcdate(),
		batch_start_date,batch_end_date, batch_name, batch_status, batch_metadata	from t$module_batches;
	
	update t$module_batches as tmb set tmb.batch_id= mb.batch_id from module_batches as mb where mb.batch_metadata->'rownnum'=	tmb.batch_metadata->>'rownnum';
	
	insert into t$temptable
		select batch_id, module_id , session_details from  t$module_batches;
		
		
   
    begin
        if ((select
            count(1)
            from t$temptable
            where sessiondetails is not null and lower(sessiondetails) <> lower('')) > 0) then
            
            insert into batch_sessions (module_id, session_name, session_start_date, session_end_date, updated_on, batch_id, session_metadata)
            			 select
            			 (sd->>'moduleId')::int as moduleid,
            			 sd->>sessionName as sessionname,
            			 (sd->>'sessionStartDate')::timestamp as sessionstartdate,
            			 (sd->>'sessionEndDate')::timestamp as sessionenddate,
            			 getutcdate(),
            			 batch_id,
            			 sd->>'iltBatchSessionMeta' as sessionmetadata
            			 from
            			 t$temptable
            			 cross join lateral  jsonb_array_elements(sessiondetails) sd;
           
        end if;

        if ((select
            count(1)
            from t$temptable) > 0) then
            insert into public.module_batch_instructors (module_id, batch_id, instructor_user_id, updated_on, instructor_rating)
            select
                moduleid, batchid, par_userid, timezone('utc', current_timestamp(6)), 0
                from t$temptable;
        end if;
        
        exception
            when others then
                rollback;
    end;
    return query
    select
        batch_id
        from t$temptable;
   
    
    drop table if exists t$temptable;
   
end;
$function$
;