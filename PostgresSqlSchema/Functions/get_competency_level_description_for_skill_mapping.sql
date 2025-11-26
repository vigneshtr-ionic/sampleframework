CREATE OR REPLACE FUNCTION public.get_competency_level_description_for_skill_mapping(par_inputjson text)
 RETURNS TABLE(associatedskillid integer, level integer, leveldescription character varying)
 LANGUAGE plpgsql
AS $function$
begin
	return query
    select
    		(mappingskills->>'skillId')::int as associatedskillid,
    		(mappingskills->>'competencylevel')::int as level,
    		competency_level_description as leveldescription
    		from
    		competency_levels				
			cross join lateral json_array_elements(par_inputjson::json) as mappingskills    		    		 
			where  competency_levels.associated_skill_id = (mappingskills->>'skillId')::int and competency_levels.competency_level = (mappingskills->>'competencylevel')::int;
    
    
end;
$function$
;