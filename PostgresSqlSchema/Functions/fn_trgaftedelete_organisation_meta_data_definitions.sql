CREATE OR REPLACE FUNCTION public.fn_trgaftedelete_organisation_meta_data_definitions()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_fieldId INTEGER;
    var_Query TEXT;
    var_ColumnName TEXT;
BEGIN
    SELECT
        field_id
        INTO var_fieldId
        FROM deleted;
    EXECUTE 'DROP INDEX IF EXISTS NonCl_Index_UDF_Summary_Field_Value_' || var_fieldId::varchar(10) || ' ;';
    
    var_ColumnName := ' Field_Value_' || var_fieldId::varchar(150) || ' , DROP COLUMN List_Item_Value_' || var_fieldId::varchar(150);
    EXECUTE '
			ALTER TABLE UDF_Summary
			DROP COLUMN	' || var_ColumnName;
    
    RETURN NULL;
END;
$function$
;