CREATE OR REPLACE PROCEDURE public.util_check_and_add_new_terminology(IN par_termidentifier character varying, IN par_termconfig text)
 LANGUAGE plpgsql
AS $procedure$
/* Added by Vasanth for DIS-3513 - START */
DECLARE
    var_Terminology TEXT;
BEGIN
    IF NOT EXISTS (SELECT
        *
        FROM public.organization_information
        WHERE LOWER(terminology_information) LIKE LOWER(CONCAT('%', par_TermIdentifier, '%'))) THEN
        RAISE NOTICE '%', 'Adding Terminology for "' || par_TermIdentifier || '"...';
        SELECT
            terminology_information
            INTO var_Terminology
            FROM public.organization_information;

            DROP TABLE if exists public.t$Terminology_By_Language;
 
		create temp table  t$Terminology_By_Language as 
        SELECT x.key AS Term_Identifier, x.value::json  AS Term_Config
			from json_each(var_Terminology) x ;
        		
        		
        
        
        UPDATE t$Terminology_By_Language
        		SET Term_Config = Term_Config || par_termconfig::json;
        
        var_Terminology := '';
        SELECT
            STRING_AGG(col1, '')
            FROM (SELECT
                var_Terminology || CONCAT('"', term_identifier, '": ', term_config, ',') AS col1
                INTO var_Terminology
                FROM t$terminology_by_language) AS subq;
        var_Terminology := '{' || SUBSTR(var_Terminology, 0, LENGTH(var_Terminology)) || '}';
        UPDATE public.organization_information
        SET terminology_information = var_Terminology;
        RAISE NOTICE '%', 'Terminology added for "' || par_TermIdentifier || '"!';
    ELSE
        RAISE NOTICE '%', 'Terminology for "' || par_TermIdentifier || '" already added!';
    END IF;
    
    
    DROP TABLE IF EXISTS t$terminology_by_language;
   
END;
$procedure$
;