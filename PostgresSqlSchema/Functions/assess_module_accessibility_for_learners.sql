CREATE OR REPLACE FUNCTION public.assess_module_accessibility_for_learners(par_moduleids text, par_userid integer, par_programid integer DEFAULT NULL::integer)
 RETURNS TABLE(moduleid integer)
 LANGUAGE plpgsql
AS $function$
/* - */
/* -<<< end of script 5 >>>--- */
/* -<<< start of script 6 >>>--- */
/* - */
/* - filename: sqlschema/procedures/dbo.assessmoduleaccessibilityforlearners.storedprocedure.sql */
/* - */
begin
    drop table if exists t$tblmoduleudfassociations;
	 
    create temporary table t$tblmoduleudfassociations
    (module_id integer,
        field_id_count integer,
        user_field_id_count integer);

    if par_moduleids is not null then
        drop table if exists t$tblmoduleids;
        create temporary table t$tblmoduleids
        (module_id integer not null);
        insert into t$tblmoduleids
        select
            value
            from string_split(par_moduleids, ',');
        
        insert into t$tblmoduleudfassociations
        	select
        	modules.module_id,
        	(
        		select count(distinct field_id)
        		from module_user_defined_field_associations
        		where module_id = modules.module_id
        	),
        	(
        		select count(distinct module_user_defined_field_associations.field_id)
        		from module_user_defined_field_associations
        		inner join user_meta_data on module_user_defined_field_associations.field_id = user_meta_data.field_id
        		and cast(module_user_defined_field_associations.list_item_id as varchar(300)) = user_meta_data.field_value
        		where user_id = par_userid and module_id = modules.module_id
        	)
        	from modules
        	inner join t$tblmoduleids on modules.module_id = t$tblmoduleids.module_id
        	where
        	(
        		(module_type = 1 and module_state in (2, 4)) or -- only published/republished sp modules should be included
        		(module_type in (3, 4) and module_state > 1) or -- published mooc, published/completed ilt
        		(module_type = 2) -- both scheduled/concluded live modules should be included
        	)
        	and allow_self_enrollment = true
			and (module_metadata->>'targetaudiencefor')::int in (1,3);
        	
        
        
        return query
        select modules.module_id as moduleid from modules
        	inner join t$tblmoduleids on modules.module_id = t$tblmoduleids.module_id
        	left join t$tblmoduleudfassociations on modules.module_id = t$tblmoduleudfassociations.module_id
        	where
        	(
        		(module_type = 1 and module_state in (2, 4)) or -- only published/republished sp modules should be included
        		(module_type in (3, 4) and module_state > 1) or -- published mooc, published/completed ilt
        		(module_type = 2) -- both scheduled/concluded live modules should be included
        	)
        	and allow_self_enrollment = true
        	and
        	(
        		(
        			module_metadata is null 
        		)
        		or
        		(
        			 (module_metadata->>'targetaudiencefor')::int not in (1,3)
        		)
        		or  -- self_only = 1, push_only = 2, both = 3
        		(
        			-- means udf criteria should be checked
        			field_id_count =
        			user_field_id_count
        		)
        	);
        
    else
        
       
        insert into t$tblmoduleudfassociations
        	select
        	module_id,
        	(
        		select count(distinct field_id)
        		from module_user_defined_field_associations
        		where module_id = modules.module_id
        	),
        	(
        		select count(distinct module_user_defined_field_associations.field_id)
        		from module_user_defined_field_associations
        		inner join user_meta_data on module_user_defined_field_associations.field_id = user_meta_data.field_id
        		and cast(module_user_defined_field_associations.list_item_id as varchar(300)) = user_meta_data.field_value
        		where user_id = par_userid and module_id = modules.module_id
        	)
        	from modules
        	inner join skills on modules.skill_id = skills.skill_id
        	inner join programs on programs.program_id = skills.program_id
        	where
        	programs.program_id = coalesce(par_programid,programs.program_id)
        	and  modules.module_id not in (select module_id from module_audiences where user_id = par_userid)
        	and
        	(
        		(module_type = 1 and module_state in (2, 4)) or -- only published/republished sp modules should be included
        		(module_type in (3, 4) and module_state > 1) or -- published mooc, published/completed ilt
        		(module_type = 2) -- both scheduled/concluded live modules should be included
        	)
        	and allow_self_enrollment = true
        	and (module_metadata->>'targetaudiencefor')::int in (1,3);
        
		return query
        select modules.module_id as moduleid from modules
        	inner join skills on modules.skill_id = skills.skill_id
        	inner join programs on programs.program_id = skills.program_id
        	left join module_audiences on modules.module_id = module_audiences.module_id and  module_audiences.user_id = par_userid
        	left join t$tblmoduleudfassociations on modules.module_id = t$tblmoduleudfassociations.module_id
        	where
        	programs.program_id = coalesce(par_programid,programs.program_id)
        	and module_audiences.module_id is null
        	and
        	(
        		(module_type = 1 and module_state in (2, 4)) or -- only published/republished sp modules should be included
        		(module_type in (3, 4) and module_state > 1) or -- published mooc, published/completed ilt
        		(module_type = 2) -- both scheduled/concluded live modules should be included
        	)
        	and allow_self_enrollment = true
        	and
        	(
        		(
        			module_metadata is null 
        		)
        		or
        		(
        			 (module_metadata->>'targetaudiencefor')::int not in (1,3)
        		)
        		or  -- self_only = 1, push_only = 2, both = 3
        		(
        			-- means udf criteria should be checked
        			field_id_count =
        			user_field_id_count
        		)
        	);
        
        begin
        end;
    end if;
   
    drop table if exists t$tblmoduleudfassociations;
   
    
    
    drop table if exists t$tblmoduleids;
   
   
end;
$function$
;