CREATE OR REPLACE FUNCTION public.skillscoring_get_learning_curiosity_score_for_user_skill(p_userid integer, p_skillid integer)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$      

	declare v_timespentonselfenrolledmodules decimal(18,2);
	declare v_timespentonallmodules decimal(18,2);
	declare  v_timespentonselfenrolledartefacts decimal(18,2) = 0;
declare  v_timespentonallartefacts decimal(18,2) = 0;
declare	 v_modulestimespentscore decimal (18,2) default 0;
declare v_modulelearningcuriosity decimal(18,2);
declare v_artefactstimespentscore decimal (18,2) default 0;
declare v_artefactlearningcuriosity decimal(18,2);
declare  v_learningcuriosityscore decimal(18,2);


	declare v_disprzskillid int = (
		select disprz_skill_id from skills where skill_id = p_skillid);
begin

	--  spent data on modules and compute @modulelearningcuriosity
	--  ble since temp tables are not allowed in a function
	create temporary table tmp_usersmodulestimespent (
		module_id int, timespent decimal(18,2), enrollment_type int
	);
	if v_disprzskillid is null or v_disprzskillid = 0
	then
		insert into tmp_usersmodulestimespent
		select ma.module_id, 
			   gettimespentonmodulebylearner(p_userid, ma.module_id), -- min... 
			   ma.enrollment_type
		from module_audiences ma
		inner join modules m on m.module_id = ma.module_id
		where ma.user_id = p_userid and m.skill_id = p_skillid;
	else --  s valid value
		insert into tmp_usersmodulestimespent
		select ma.module_id,
        			   public.gettimespentonmodulebylearner(par_userid, ma.module_id), -- mins
        			   ma.enrollment_type
        		from module_audiences ma
        		inner join modules m on m.module_id = ma.module_id
        		where ma.user_id = @userid and (
        			((m.all_skill_ids is null or len(m.all_skill_ids) = 0)
        				and m.skill_id =par_skillid)
        			or
        			(m.all_skill_ids is not null and len(m.all_skill_ids) > 0
        				and exists(							
select  v.value from modules
cross join lateral json_array_elements_text(all_skill_ids::json) as v where v.value::int = var_disprzskillid						))
        		);
	end if;

 v_timespentonselfenrolledmodules  = (
		select coalesce(sum(timespent), 0) from tmp_usersmodulestimespent 
		where enrollment_type = 2 -- se... 
	);
 v_timespentonallmodules  = (
		select coalesce(sum(timespent), 0) from tmp_usersmodulestimespent
	);

	if (v_timespentonallmodules > 0)
	then
		v_modulestimespentscore :=
			(300 * v_timespentonselfenrolledmodules / v_timespentonallmodules);
	end if;
 v_modulelearningcuriosity  = 
		iif(100 < v_modulestimespentscore, 100, v_modulestimespentscore);

	--  spent data on artefacts
	--  of enrollment type in artefacts to compute @artefactlearningcuriosity

	select coalesce(sum(cumulative_time_spent), 0),
 coalesce(sum(cumulative_time_spent), 0) into v_timespentonselfenrolledartefacts, v_timespentonallartefacts
	from artifact_audiences 
	where user_id = p_userid and (
		(((associated_disprz_skills is null and  associated_disprz_skills is not json) and client_skill_id = p_skillid))
		or
		(associated_disprz_skills is not null and associated_disprz_skills is json
		 and exists(
			 select  v.value from modules
cross join lateral json_array_elements_text(associated_disprz_skills::json) as v where v.value::int = v_disprzskillid
		 ))
	);

	if (v_timespentonallartefacts > 0)
	then
		v_artefactstimespentscore := 
			(300 * v_timespentonselfenrolledartefacts / v_timespentonallartefacts);
	end if;
 v_artefactlearningcuriosity = 
		iif_sql(100 < v_artefactstimespentscore, 100, v_artefactstimespentscore);

	--  te learning curiosity from #1 annd #2
 v_learningcuriosityscore  = 
		(0.75 * v_modulelearningcuriosity) + (0.25 * v_artefactlearningcuriosity);

	return v_learningcuriosityscore;

end;
$function$
;