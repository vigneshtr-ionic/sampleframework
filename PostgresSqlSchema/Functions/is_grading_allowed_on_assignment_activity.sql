CREATE OR REPLACE FUNCTION public.is_grading_allowed_on_assignment_activity(par_assignmentid integer)
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
declare
    var_allowgrading boolean;
begin
  var_allowgrading =
    	(
    		select grading_settings->'allowGrading'
    		from assignments
    		where
    		assignment_id = par_assignmentid and
    		grading_settings is not null 
    		 and grading_settings is json
    		
    	);
    
    if var_allowgrading is null then
        var_allowgrading := false;
    end if;
    return var_allowgrading;
end;
$function$
;