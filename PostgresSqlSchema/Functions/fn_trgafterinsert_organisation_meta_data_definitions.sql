CREATE OR REPLACE FUNCTION public.fn_trgafterinsert_organisation_meta_data_definitions()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_fieldId INTEGER;
    var_fieldType VARCHAR(50);
    var_Query TEXT;
    var_ColumnName TEXT;
BEGIN
    SELECT
        field_id, field_type
        INTO var_fieldId, var_fieldType
        FROM inserted;
    var_ColumnName := ' field_value_' ||var_fieldId::varchar(10);
    CASE  WHEN LOWER(var_fieldType) = LOWER('String') THEN
	EXECUTE '	ALTER TABLE UDF_Summary ADD COLUMN ' ||  var_ColumnName || ' int , ADD COLUMN list_item_value_' || var_fieldId::varchar(10) || ' character varying(500)' ;
	ELSE
	EXECUTE ' ALTER TABLE UDF_Summary ADD COLUMN ' ||  var_ColumnName || ' character varying(150), ADD COLUMN list_item_value_' || var_fieldId::varchar(10) || ' character varying(500)' ;
    END case; 
       
    EXECUTE 'CREATE  INDEX noncl_index_udf_summary_field_value_' || var_fieldId::varchar(10) || ' ON UDF_Summary (' || 'field_value_' || var_fieldId::varchar(10) || ') INCLUDE(list_item_value_' || var_fieldId::varchar(10) || ')';
    
       
    
    RETURN NULL;
END;
$function$
;