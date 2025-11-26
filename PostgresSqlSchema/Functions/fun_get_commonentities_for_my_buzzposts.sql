CREATE OR REPLACE FUNCTION public.fun_get_commonentities_for_my_buzzposts(par_userid integer)
 RETURNS TABLE(programsjson json, skillsjson json, teamsjson json)
 LANGUAGE plpgsql
AS $function$
begin
    return query
    select
        (select
            json_agg(temp_1)
            from (select distinct
                programs.program_id, program_name, program_image_url
                from public.programs
                inner join public.skills
                    on programs.program_id = skills.program_id
                inner join public.skill_users_mapping
                    on skills.skill_id = skill_users_mapping.skill_id
                where programs.program_id in (select
                    buzz_context_id
                    from public.buzzposts
                    where buzzpost_share_type = 1 and buzz_context_id > 0 and status = 2) and user_id = par_userid
                order by program_name nulls first) as temp_1) as programsjson, (select
            json_agg(temp_2)
            from (select distinct
                skills.skill_id, skill_name, skill_image_url
                from public.skills
                inner join public.skill_users_mapping
                    on skills.skill_id = skill_users_mapping.skill_id
                where (skills.skill_id in (select
                    buzz_context_id
                    from public.buzzposts
                    where buzzpost_share_type = 3 and buzz_context_id > 0 and status = 2) or skills.program_id in (select
                    program_id
                    from public.programs
                    where program_id in (select
                        buzz_context_id
                        from public.buzzposts
                        where buzzpost_share_type = 1 and buzz_context_id > 0 and status = 2))) and user_id = par_userid
                order by skill_name nulls first) as temp_2) as skillsjson, (select
            json_agg(temp_3)
            from (select distinct
                teams.team_id, team_name, team_image_url
                from public.teams
                inner join public.team_members
                    on teams.team_id = team_members.team_id
                where teams.team_id in (select
                    buzz_context_id
                    from public.buzzposts
                    where buzzpost_share_type = 4 and buzz_context_id > 0 and status = 2) and member_id = par_userid
                order by team_name nulls first) as temp_3) as teamsjson;
end;
$function$
;