CREATE OR REPLACE FUNCTION public.get_assessment_pending_feedback_count(par_evaluatorid integer)
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
begin
    
    if exists (
      select 1
      from assignments ass	  
      inner join assignment_participants ap on ass.assignment_id = ap.assignment_id	  	  
	  cross join lateral json_array_elements(ass.grading_settings)
      where ass.grading_settings is json
	  and ass.grading_settings->'allowGrading'=1	          
        and ap.participant_status > 1
        and exists (
         select 1
         from 
		 jsonb_array_elements(ap.participant_metadata) as apm
		 where apm->'evaluatorid'=par_evaluatorid and 	
        evaluator.isevaluated = 0
        )
     ) then     
      return true;
     else     
      return false;
     end   if; 
    
end;
$function$
;