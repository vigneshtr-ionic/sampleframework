CREATE OR REPLACE FUNCTION public.filter_enrollable_class_room_modules(par_moduleids text)
 RETURNS TABLE(moduleid integer)
 LANGUAGE plpgsql
AS $function$
/* -- end of script 5 */
begin
    create temporary table t$tblmoduleids
    (moduleid integer);
    create temporary table t$tblfilteredmodulesids
    (moduleid integer);
    create temporary table t$tblmodulebatches
    (moduleid integer,
        batchid integer,
        batchmeta text,
        registrationclosingdate timestamp without time zone,
        allowedenrollmenttype integer,
        allowwaitlist numeric(1, 0),
        capacity integer,
        waitlistcapacity integer,
        isnominationbatch numeric(1, 0),
        batchenddate timestamp without time zone);
    create temporary table t$tblclassroommoduleusers
    (module_id integer,
        batch_id integer,
        batch_user_status integer);
    insert into t$tblmoduleids
    select
        item
        from unnest(STRING_TO_ARRAY(par_moduleids, ','));
    
		insert into t$tblmodulebatches
    	select module_id as moduleid,
    	batch_id as batchid,
    	batch_metadata as batchmeta,
    	case
    	when LENGTH(batch_metadata->>'registrationClosingDate') > 0 then 
		batch_metadata->>'registrationClosingDate'::timestamp
		else null end as registrationclosingdate,
    	(batch_metadata->>'allowedEnrollmentType')::int as allowedenrollmenttype,
    	(batch_metadata->>'allowWaitList')::numeric as allowwaitlist,
    	(batch_metadata->>'capacity')::int as capacity,
    	(batch_metadata->>'waitlistCapacity')::int as waitlistcapacity,
    	(batch_metadata,'$.isNominationBatch')::numeric as isnominationbatch,
    	 batch_end_date as batchenddate
    	from module_batches where module_id in (select * from t$tblmoduleids)
    	and batch_status != 3
    	and batch_metadata is not null    	
    	and batch_metadata is json;
    
    
    insert into t$tblclassroommoduleusers
    select ma.module_id, t$tblmodulebatches.batchid,
  case when (ma.audience_metadata is not null and ma.audience_metadata is json) 
    then (ma.audience_metadata->>'participantMode')::int
	else 0 end as batch_user_status
    from module_audiences ma
    cross join lateral
    (
    	select (am->>'batchId')::int as batchid	
		from jsonb_array_elements(audience_metadata->'additionalBatches') am
    	union
    	select
    		(abl->>'batchId')::int as batchid
		from jsonb_array_elements(audience_metadata->'additionalBatches')  as abl
    		
    ) audiencebatch
    inner join t$tblmodulebatches on ma.module_id = t$tblmodulebatches.moduleid and audiencebatch.batchid = t$tblmodulebatches.batchid;
    
    insert into t$tblfilteredmodulesids
    select
        moduleid
        from t$tblmodulebatches
        where
        /* nomination batches-- */
        ((isnominationbatch = 1 and ((registrationclosingdate is null or registrationclosingdate = '') or (registrationclosingdate is not null and registrationclosingdate != '' and registrationclosingdate > timezone('utc', current_timestamp(6)))) and ((waitlistcapacity is null or waitlistcapacity = 0) or waitlistcapacity > (select
            count(1)
            from t$tblclassroommoduleusers
            where batch_id = batchid and batch_user_status = 2))) or
        /* normal batches -- */
        (((registrationclosingdate is null or registrationclosingdate = '') or (registrationclosingdate is not null and registrationclosingdate != '' and registrationclosingdate > timezone('utc', current_timestamp(6)))) and ((batchenddate is null) or (batchenddate is not null and batchenddate > timezone('utc', current_timestamp(6)))) and ((allowedenrollmenttype = 0 and (allowwaitlist = 1 and ((capacity = 0 or capacity > (select
            count(1)
            from t$tblclassroommoduleusers
            where batch_id = batchid and batch_user_status = 1)) or (waitlistcapacity = 0 or waitlistcapacity > (select
            count(1)
            from t$tblclassroommoduleusers
            where batch_id = batchid and batch_user_status = 2)))) or (allowwaitlist = 0 and (capacity = 0 or capacity > (select
            count(1)
            from t$tblclassroommoduleusers
            where batch_id = batchid and batch_user_status = 1)))) or (allowedenrollmenttype = 1 and (waitlistcapacity = 0 or waitlistcapacity > (select
            count(1)
            from t$tblclassroommoduleusers
            where batch_id = batchid and batch_user_status = 2))))));
    
    return query
	select distinct
        moduleid
        from t$tblfilteredmodulesids;
    
    
    drop table if exists t$tblmoduleids;
    
    
    drop table if exists t$tblfilteredmodulesids;
  
    
    drop table if exists t$tblmodulebatches;
   
    
    drop table if exists t$tblclassroommoduleusers;
   
end;
$function$
;