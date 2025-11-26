CREATE OR REPLACE FUNCTION public.get_user_defined_fields_summary(par_fieldtype character varying, par_foruserids text, par_returnvalues boolean, par_returnallowedvalues boolean, par_returnisassignedtousers boolean, par_forfieldids text = NULL)
 RETURNS TABLE(fieldid integer, fieldname character varying, fieldtype character varying, ismandatory boolean, issystemdefined boolean, valuesjson text, allowedvaluesjson json)
 LANGUAGE plpgsql
AS $function$
BEGIN
	DROP TABLE IF EXISTS t$tbluserids;
    CREATE TEMPORARY TABLE t$tbluserids
    (user_id INTEGER);
    INSERT INTO t$tbluserids
    SELECT
        value
        FROM public.string_split(par_foruserids, ',');

	DROP TABLE IF EXISTS t$tblfieldids;
    CREATE TEMPORARY TABLE t$tblfieldids
    (field_id INTEGER);
    IF par_forfieldids IS NOT NULL THEN
        INSERT INTO t$tblfieldids
        SELECT value::INTEGER FROM public.string_split(par_forfieldids, ',');
    END IF;

  return query
    select
    		Field_Id as fieldId,
    		Field_Name as fieldName,
    		Field_Type as fieldType,
    		Is_Mandatory as isMandatory,
    		Is_System_Defined as isSystemDefined,
    		case when par_returnvalues = true
    		then
    		
    			case when Field_Type = 'List' then
	(
    		select
    				concat ('[', string_agg( distinct  concat('"', List_Item_Value, '"') ,','),']') as val
    					from User_Defined_Fields_List_Master
    					inner join User_Meta_Data on User_Defined_Fields_List_Master.Field_Id = User_Meta_Data.Field_Id and cast(User_Defined_Fields_List_Master.List_Item_Id as varchar(10)) = User_Meta_Data.Field_Value
    					where
    					User_Defined_Fields_List_Master.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
    					and Field_Value != ''
    					and
    					(
    						par_foruserids is null
    						or
    						(
    						User_Id in
    							(
    								SELECT User_Id FROM t$tbluserids
    							)
    						)
    					)
    					--group by List_Item_Value
    					order by
    					COUNT(1) desc)
			
    			else
	(
    			select concat('[',string_agg( concat( '"', fieldValue,'"') ,','),']') from (
select  Field_Value as fieldValue from User_Meta_Data
    				where  Field_Value is not null and Field_Value != ''
    				and
    				(
    					par_foruserids is null
    						or
    					
    					(
    					User_Id in
    						(
				
    								SELECT User_Id FROM t$tbluserids
    						)
    					)
    				)
    				group by Field_Value
    				order by COUNT(1) desc)
	)
    			end
    		
    		else null
    		end
    		as valuesJson,
	
    		case when  Field_Type = 'List' and par_returnallowedvalues = true then
    		(
	select json_agg(temp1) from (
    			select
    			Field_Id as fieldId,
    			List_Item_Id as listItemId,
    			List_Item_Value as listItemValue,
    			List_Item_Condition as listItemCondition,
    			case when par_returnisassignedtousers =  true then
    			
    				case when  Field_Type = 'List' and exists
    				(
    					select Field_Value from User_Meta_Data where Field_Id = User_Defined_Fields_List_Master.Field_Id
    					and Field_Value = List_Item_Id::varchar
    				)
    				then true
    				else false
    				end
    
    			
    			else null
    			end
    			as isAssignedToUsers,
                (
                    select COUNT(1) from User_Meta_Data where Field_Id = User_Defined_Fields_List_Master.Field_Id
    					and Field_Value = List_Item_Id::varchar
                ) as assignedUsersCount
    			from
    			User_Defined_Fields_List_Master
    			where Field_Id = Organisation_Meta_Data_Definitions.Field_Id
    			) as temp1
    		 ) end as allowedValuesJson
    		from Organisation_Meta_Data_Definitions
    		where Field_Type = coalesce(par_fieldtype,Field_Type)
			AND (par_forfieldids IS NULL OR EXISTS (
			SELECT 1 FROM t$tblfieldids 
			WHERE t$tblfieldids.field_id = Organisation_Meta_Data_Definitions.Field_Id
    ));
    DROP TABLE IF EXISTS t$tbluserids;
    DROP TABLE IF EXISTS t$tblfieldids;
END;
$function$
;