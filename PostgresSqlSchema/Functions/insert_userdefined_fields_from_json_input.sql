CREATE OR REPLACE FUNCTION public.insert_userdefined_fields_from_json_input(par_userid integer, par_inputjson text, INOUT p_refcur refcursor DEFAULT NULL::refcursor, INOUT p_refcur_2 refcursor DEFAULT NULL::refcursor)
 RETURNS record
 LANGUAGE plpgsql
AS $function$

declare
    var_userids text default '[' || cast (par_userid as varchar(10)) || ']';
	var_count int;
	var_fieldname text;
begin
    begin
         drop table if exists t$tbludfdetails;
   
    
    drop table if exists t$insertedlistitemids;
   
    
    drop table if exists t$tbluserudfs;
	
        create temporary table t$tbludfdetails
        (fieldid integer,
            fieldname varchar(300),
            fieldtype varchar(100),
            fieldvalue varchar(300),
            listitemid varchar(300),
            fieldtext varchar(300));
        create temporary table t$insertedlistitemids
        (fieldid integer,
            listitemid integer,
            listitemvalue varchar(1000));
        create temporary table t$tbluserudfs
        (fieldid integer,
            fieldname varchar(300),
            fieldvalue varchar(300),
            fieldtype varchar(100),
            userid integer);
        
		
        insert into t$tbluserudfs
        select
            *
            from get_user_udf_details(par_userid::text);
        
        insert into t$tbludfdetails
        		select
        		(
        			select field_id from organisation_meta_data_definitions where field_id = (ij->>'fieldId')::int or trim(field_name) = trim(ij->>'fieldName')
        		) as fieldid,
        		ij->>'fieldName',
        		(
        			select field_type from organisation_meta_data_definitions where field_id = (ij->>'fieldId')::int or trim(field_name) = trim(ij->>'fieldName')
        		) as fieldtype,
        		ij->>'fieldValue',
        		(
        			case when (ij->>'fieldValue' is null or ij->>'fieldValue'= '') then ''
        			when (select field_type from organisation_meta_data_definitions where field_id = (ij->>'fieldId')::int or trim(field_name) = trim(ij->>'fieldName')) = 'list'
        			then
        				(
        					select  list_item_id::varchar from user_defined_fields_list_master where field_id =
        					(
        						select field_id from organisation_meta_data_definitions where field_id = (ij->>'fieldId')::int or rtrim(ltrim(field_name)) = trim(ij->>'fieldName')
        					)
        					and list_item_value =  trim(ij->>'fieldValue') limit 1
        				)
        			else
        			null
        			end
        		) as listitemid from 
				 json_array_elements(par_inputjson::json) ij;
		 select count(1) into var_count from t$tbludfdetails;
        raise notice '%', var_count;
	 select t$tbludfdetails.fieldtype into var_fieldname from t$tbludfdetails where t$tbludfdetails.fieldid is null;
        raise notice '%', var_fieldname;
        
        if exists (select
            1
            from t$tbludfdetails
            where t$tbludfdetails.fieldid is null) then
            raise 'error %, severity %, state % was raised. message: %.', '50000', 11, -1, 'user defined field dosen''t exist' using errcode = '50000';
        end if;
        with ins_stat (fieldid, listitemid, listitemvalue)
        as (insert into public.user_defined_fields_list_master (field_id, list_item_value, updated_on)
        select
            fieldid, rtrim(ltrim(fieldvalue)), timezone('utc', current_timestamp(6))
            from t$tbludfdetails
            where lower(fieldtype) = lower('list') and listitemid is null
        returning field_id, list_item_id, list_item_value)
        insert into t$insertedlistitemids (fieldid, listitemid, listitemvalue)
        select
            *
            from ins_stat;
        update t$tbludfdetails
        set listitemid = t$insertedlistitemids.listitemid, fieldtext = t$insertedlistitemids.listitemvalue
        from t$insertedlistitemids
            where t$tbludfdetails.fieldid = t$insertedlistitemids.fieldid and lower(fieldvalue) = lower(t$insertedlistitemids.listitemvalue);

        if par_userid is null then
             OPEN p_refcur FOR
            select
                field_id as fieldid, field_name as fieldname, field_type as fieldtype, coalesce((case
                    when lower(field_type) = lower('string') then fieldvalue
                    else listitemid
                end), '') as fieldvalue, coalesce(fieldtext, '') as fieldtext, is_mandatory as ismandatory
                from public.organisation_meta_data_definitions
                left outer join t$tbludfdetails
                    on organisation_meta_data_definitions.field_id = t$tbludfdetails.fieldid;
        else
 	OPEN p_refcur FOR
	select
                organisation_meta_data_definitions.field_id as fieldid, field_name as fieldname, field_type as fieldtype, coalesce((case
                    when lower(field_type) = lower('string') then (coalesce((select
                        fieldvalue
                        from t$tbludfdetails
                        where fieldid = organisation_meta_data_definitions.field_id), (select
                        fieldvalue
                        from t$tbluserudfs
                        where fieldid = organisation_meta_data_definitions.field_id)))
                    else (coalesce((select
                        listitemid::text
                        from t$tbludfdetails
                        where fieldid = organisation_meta_data_definitions.field_id), (select
                        list_item_id::text
                        from public.user_defined_fields_list_master
                        inner join t$tbluserudfs
                            on user_defined_fields_list_master.field_id = t$tbluserudfs.fieldid and lower(user_defined_fields_list_master.list_item_value) = lower(t$tbluserudfs.fieldvalue)
                        where fieldid = organisation_meta_data_definitions.field_id
                        limit 1)))
                end), '') as fieldvalue, coalesce((select
                    fieldvalue
                    from t$tbluserudfs
                    where fieldid = organisation_meta_data_definitions.field_id), '') as fieldtext,
                /* this will return the existing list item text for the user and not the new list item id */
                is_mandatory as ismandatory
                from public.organisation_meta_data_definitions
                left outer join t$tbludfdetails
                    on organisation_meta_data_definitions.field_id = t$tbludfdetails.fieldid;
        end if;
        OPEN p_refcur_2 FOR
        select
            count(1)
            from t$insertedlistitemids;
       
        exception
            when others then
                
                raise;
    end;
   
    
   
   
end;
$function$
;