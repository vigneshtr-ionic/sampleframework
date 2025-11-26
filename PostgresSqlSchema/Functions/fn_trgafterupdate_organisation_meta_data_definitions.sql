CREATE OR REPLACE FUNCTION public.fn_trgafterupdate_organisation_meta_data_definitions()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
/* DIS-3503 When a udf name is renamed all the values are coming as empty in user dump */
DECLARE
    var_fieldId INTEGER;
    var_fieldType VARCHAR(50);
    var_oldFieldId INTEGER;
    var_oldFieldType VARCHAR(50);
    var_Query TEXT;
    var_ColumnName TEXT;
    var_RestrictedColumns TEXT;
BEGIN
    SELECT
        field_id, field_type
        INTO var_fieldId, var_fieldType
        FROM inserted;
    SELECT
        field_id, field_type
        INTO var_oldFieldId, var_oldFieldType
        FROM deleted;

    IF LOWER(var_fieldType) <> LOWER(var_oldFieldType) THEN
        EXECUTE 'DROP INDEX NonCl_Index_UDF_Summary_Field_Value_' || var_fieldId::varchar(10) ||  ' ;';
        
        EXECUTE ' ALTER TABLE UDF_Summary DROP COLUMN Field_Value_' ||var_fieldId::varchar(20) || ', DROP COLUMN List_Item_Value_' || var_fieldId::VARCHAR(10);
        
     var_ColumnName := ' field_value_' ||var_fieldId::varchar(10);
    CASE  WHEN LOWER(var_fieldType) = LOWER('String') THEN
	EXECUTE '	ALTER TABLE UDF_Summary ADD COLUMN ' ||  var_ColumnName || ' int , ADD COLUMN list_item_value_' || var_fieldId::varchar(10) || ' character varying(500)' ;
	ELSE
	EXECUTE ' ALTER TABLE UDF_Summary ADD COLUMN ' ||  var_ColumnName || ' character varying(150), ADD COLUMN list_item_value_' || var_fieldId::varchar(10) || ' character varying(500)' ;
    END case;
       
      EXECUTE 'CREATE  INDEX noncl_index_udf_summary_field_value_' || var_fieldId::varchar(10) || ' ON UDF_Summary (' || 'field_value_' || var_fieldId::varchar(10) || ') INCLUDE(list_item_value_' || var_fieldId::varchar(10) || ')';
	  
    END IF;
    RETURN NULL;
    
END;
$function$
;