CREATE OR REPLACE FUNCTION public.get_learning_hours_completed_on_skill_by_learner(par_userid integer, par_skillid integer, par_duedate timestamp without time zone, par_ismoduleallowed numeric DEFAULT 0, par_isartifactallowed numeric DEFAULT 0)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$

declare
    var_learninghourscompleted numeric(18, 2) default 0;
    var_learninghourscompletedonallmodules numeric(18, 2) default 0;
    var_learninghourscompletedonallartefacts numeric(18, 2) default 0;
    var_disprzskillid integer default (select
        disprz_skill_id
        from public.skills
        where skill_id = par_skillid);
begin
    if par_ismoduleallowed = 1 then
        create temporary table getlearninghourscompletedonskillbylearner
        (module_id integer,
            learninghourscompleted numeric(18, 2),
            enrollment_type integer);

        if var_disprzskillid is null or var_disprzskillid = 0 then
            insert into getlearninghourscompletedonskillbylearner
            select
                ma.module_id, public.getlearninghourscompletedonmodulebylearner(par_userid, ma.module_id),
                /* mins */
                ma.enrollment_type
                from public.module_audiences as ma
                inner join public.modules as m
                    on m.module_id = ma.module_id
                where ma.user_id = par_userid and m.skill_id = par_skillid and (par_duedate is null or ma.published_on > par_duedate) and ma.is_complete = 1;
        else
            /* @disprzskillid has valid value */
            
          
            insert into getlearninghourscompletedonskillbylearner
            		select ma.module_id,
            				public.getlearninghourscompletedonmodulebylearner(par_userid, ma.module_id), -- mins
            				ma.enrollment_type
            		from module_audiences ma
            		inner join modules m on m.module_id = ma.module_id
            		where ma.user_id = par_userid  and ma.is_complete = 1 and (par_duedate is null or ma.published_on > par_duedate) and (
            			(m.skill_id = par_skillid)
            			or
            			(m.all_skill_ids is not null and len(m.all_skill_ids) > 0
            				and exists(
								select  v.value from modules
cross join lateral json_array_elements_text(all_skill_ids::json) as v where v.value::int = var_disprzskillid
							))
            		);
           
            begin
            end;
        end if;
        var_learninghourscompletedonallmodules := (select
            coalesce(sum(learninghourscompleted), 0)
            from getlearninghourscompletedonskillbylearner);
        drop table if exists getlearninghourscompletedonskillbylearner;
    end if;

    if par_isartifactallowed = 1 then
           var_learninghourscompletedonallartefacts= (select  coalesce(sum(a.estimated_duration_seconds), 0)
        	from artifact_audiences aa
        	inner join artifacts a on aa.artifact_id = a.artifact_id
        	where user_id = par_userid and aa.is_complete = 1 and (
        		(((associated_disprz_skills is null or len(associated_disprz_skills) = 0) and client_skill_id = pa_skillid))
        		or
        		(associated_disprz_skills is not null and len(associated_disprz_skills) > 0 and exists(
					select v.value from artifact_audiences
cross join lateral 
json_array_elements_text(associated_disprz_skills::json) as v
where v.value::int = var_disprzskillid)
				)
        	) and (par_duedate is null or enrolled_on > par_duedate));
        
        var_learninghourscompletedonallartefacts := (var_learninghourscompletedonallartefacts/60)::numeric(18, 2);
    end if;
    var_learninghourscompleted := var_learninghourscompletedonallmodules + var_learninghourscompletedonallartefacts;
    return var_learninghourscompleted;
end;
$function$
;