CREATE OR REPLACE FUNCTION public.get_skills_for_user_and_program(par_userid integer, par_programid integer, par_programcategoryid integer DEFAULT NULL::integer)
 RETURNS TABLE(skillid integer, name character varying, description text, imageurl character varying, learnerscount integer, modulescount integer, peerscount integer, skillmasterscount integer, programname character varying, programdescription text, programid integer, programcategoryid integer, programcategoryname character varying, skilluserrolename character varying, competencylevel integer, isaccessible boolean, isselfenrolled boolean, explorablemodulescount bigint, isskillpinned boolean, disprzskillid integer)
 LANGUAGE plpgsql
AS $function$
begin
    
  return query  
    select
            skills.skill_id as skillid,
            skill_name as name,
            skill_description as description,
            skill_image_url as imageurl,
            skill_learners_count as learnerscount,
            skill_modules_count as modulescount,
            (case when skill_learners_count > 0 then skill_learners_count - 1 else 0 end) as peerscount,
            skill_masters_count as skillmasterscount,
            program_name as programname,
            program_description as programdescription,
            programs.program_id as programid,
            program_category_id as programcategoryid,
            program_categories.category_name as programcategoryname,
            skill_user_role_name as skilluserrolename,
            current_competency_level as competencylevel,
            true as isaccessible,
            is_user_self_enrolled as isselfenrolled,
            (select count(module_id) from modules where skill_id = skill_users_mapping.skill_id and (module_state in (2,4)  or (module_type = 4 and module_state in (2,3)) or (module_type =  2 and module_state = 1))) as explorablemodulescount,
    		case when skill_users_mapping.meta_data is not null and skill_users_mapping.meta_data is json  and skill_users_mapping.meta_data->'isSkillPinned' is not null
            then (skill_users_mapping.meta_data->>'isSkillPinned')::boolean    end as isskillpinned,
            skills.disprz_skill_id as disprzskillid
        from skill_users_mapping
            inner join skills on skill_users_mapping.skill_id = skills.skill_id
            inner join programs on skills.program_id = programs.program_id
            left join program_categories on program_categories.category_id = programs.program_category_id
        where user_id = par_userid
            and user_context_id = 2
            and programs.program_id = coalesce(par_programid,programs.program_id)
            and ( par_programcategoryid is null or program_categories.category_id = par_programcategoryid);
    
    
end;
$function$
;