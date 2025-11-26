CREATE OR REPLACE PROCEDURE public.recompute_self_paced_module_progress_with_completion(IN par_moduleid integer, IN par_userid integer DEFAULT NULL::integer)
 LANGUAGE plpgsql
AS $procedure$
declare
 var_module_type integer;
 var_totalactivitiescount integer;
 var_mandatoryactivitiescount integer;
begin
 /*
 *
 this procedure recomputes:
 - learner_module_summary table - completed_activities count
 - module_audiences table - percentage_completion column using activity counts - completed / total
 - module_audiences table - is_complete column using mandatory activity counts - mandatory-completed / mandatory-total
 - module_audiences table - cumulative_time_spent column using individual activity-level times spent
 - module_audiences table - completed_on column using the info on recent activity completion date
 for all users in a module
 */
 select
  module_type
  into var_module_type
  from public.modules
  where module_id = par_moduleid;

 if (var_module_type = 4) then
  update public.module_audiences
  set last_accessed_on = timezone('utc', current_timestamp(6)) 
where module_id = par_moduleid and user_id = par_userid;
  return;
 end if;
 create temporary table t$tblmoduleactivityids
 (activity_id integer,
  is_mandatory boolean,
  groupid varchar(100));
 
 insert into t$tblmoduleactivityids 
select   map.activity_id, act.is_mandatory,mapping_meta_data->>'groupId'  as groupid 
from  module_activities_mapping map 
inner join  activities act on act.activity_id = map.activity_id 
where    map.module_id = par_moduleid;
 
 var_totalactivitiescount := 0;
 select
  count(distinct groupid)
  into var_totalactivitiescount
  from t$tblmoduleactivityids;
 select
  count(distinct groupid)
  into var_mandatoryactivitiescount
  from t$tblmoduleactivityids
  where is_mandatory = true;

 if (var_totalactivitiescount > 0) then
  /* prepare this data set for user completion on activities in the module */
  /* for updating analytics tables */
  create temporary table t$useractivitiescompletionmetrics
  (user_id integer, 
accessed_activities_count integer, 
accessed_mandatory_activities_count integer, 
activities_total_time_spent_mins integer, 
recent_activity_completed_on timestamp without time zone null, 
completed_activities_count integer, 
completed_mandatory_activities_count integer, 
started_on timestamp without time zone, 
last_accessed_on timestamp without time zone);
  insert into t$useractivitiescompletionmetrics
  select distinct 
ma.user_id, coalesce(act_access_data.accessed_activities_count, 0), coalesce(act_access_mandant_data.accessed_mandatory_activities_count, 0), coalesce(act_access_data.activities_total_time_spent_mins, 0), act_comp_mandant_data.recent_activity_completed_on, coalesce(act_comp_data.completed_activities_count, 0), coalesce(act_comp_mandant_data.completed_mandatory_activities_count, 0), act_access_data.started_on, act_access_data.last_accessed_on 
from public.module_audiences as ma 
left outer join (select
comp.user_id, count(distinct ids.groupid) as completed_activities_count
from public.learner_activity_completion as comp
inner join t$tblmoduleactivityids as ids
on ids.activity_id = comp.activity_id
where comp.is_complete = true and (par_userid is null or comp.user_id = par_userid)
group by comp.user_id) as act_comp_data
on ma.user_id = act_comp_data.user_id 
left outer join (select
comp.user_id, max(comp.completed_on) as recent_activity_completed_on, count(distinct ids.groupid) as completed_mandatory_activities_count
from public.learner_activity_completion as comp
inner join t$tblmoduleactivityids as ids
on ids.activity_id = comp.activity_id
where comp.is_complete = true and ids.is_mandatory = true and (par_userid is null or comp.user_id = par_userid)
group by comp.user_id) as act_comp_mandant_data
on ma.user_id = act_comp_mandant_data.user_id 
left outer join (select
anals.user_id, count(distinct ids.groupid) as accessed_mandatory_activities_count
from public.learner_activity_analytics as anals
inner join t$tblmoduleactivityids as ids
on ids.activity_id = anals.activity_id
where ids.is_mandatory = true and (par_userid is null or anals.user_id = par_userid)
group by anals.user_id) as act_access_mandant_data
on ma.user_id = act_access_mandant_data.user_id 
left outer join (select
anals.user_id, count(distinct ids.groupid) as accessed_activities_count,
case
when sum(coalesce(qp.timespent / 1000, anals.timediff)) / 60 = 0 then 1
else sum(coalesce(qp.timespent / 1000, anals.timediff)) / 60
end as activities_total_time_spent_mins, min(anals.started_on) as started_on, max(anals.last_accessed_on) as last_accessed_on
from t$tblmoduleactivityids as ids
join (select
anals.user_id, anals.activity_id, sum(extract('second' from  end_time::timestamp - start_time::timestamp )) as timediff, min(start_time) as started_on, max(start_time) as last_accessed_on
from public.learner_activity_analytics as anals
where (par_userid is null or anals.user_id = par_userid)
group by anals.user_id, anals.activity_id) as anals
on ids.activity_id = anals.activity_id
left outer join public.quiz_participants as qp
on qp.quiz_id = anals.activity_id and qp.participant_user_id = anals.user_id
group by anals.user_id) as act_access_data
on ma.user_id = act_access_data.user_id 
where ma.module_id = par_moduleid and (par_userid is null or ma.user_id = par_userid);
  /* update all learner_module_summary records */
  update public.learner_module_summary
  set completed_activities = act.completed_activities_count, updated_on = timezone('utc', current_timestamp(6))
  from t$useractivitiescompletionmetrics as act 
where act.user_id = learner_module_summary.user_id and (learner_module_summary.module_id = par_moduleid and (par_userid is null or learner_module_summary.user_id = par_userid)); 

update module_audiences 
set completion_percentage =  
(case when var_mandatoryactivitiescount <= act.completed_mandatory_activities_count
then 100
when act.completed_mandatory_activities_count > 0
then 100 * (cast (act.completed_mandatory_activities_count as decimal(18,2)) / var_mandatoryactivitiescount)
when act.accessed_mandatory_activities_count > 0
then -- each accessed activity gets 50% completion
50 * (cast (act.accessed_mandatory_activities_count as decimal(18,2)) / var_mandatoryactivitiescount)
else 0 end 
), is_complete = ( 
case
when var_mandatoryactivitiescount > 0 then
case
when var_mandatoryactivitiescount <= act.completed_mandatory_activities_count then true else false
end
else
case
 when var_totalactivitiescount <= act.completed_activities_count then true else false
end 
end), 
cumulative_time_spent = act.activities_total_time_spent_mins,
started_on = act.started_on,
last_accessed_on =  act.last_accessed_on,
completed_on =
( 
case
when var_mandatoryactivitiescount > 0 then
case
when var_mandatoryactivitiescount <= act.completed_mandatory_activities_count then act.recent_activity_completed_on else null
end
else
case
when var_totalactivitiescount <= act.completed_activities_count then act.recent_activity_completed_on else null
end 
end), 
audience_metadata = (
case
when (var_mandatoryactivitiescount > 0 and var_mandatoryactivitiescount <= act.completed_mandatory_activities_count)
or var_totalactivitiescount <= act.completed_activities_count
then
case
when audience_metadata is not null and (audience_metadata->>'isTrainerCompletion')::boolean = true
then audience_metadata
else
jsonb_set(audience_metadata, '{isTrainerCompletion}','false'::jsonb)
end
else
case
when (var_mandatoryactivitiescount > act.completed_mandatory_activities_count
or var_totalactivitiescount > act.completed_activities_count)
then
jsonb_set(audience_metadata, '{isTrainerCompletion}','false'::jsonb)
else
audience_metadata
end 
end 
), 
average_score = 
(select avg(activity_score) from  learner_activity_completion lac join module_activities_mapping mam on 
lac.activity_id = mam.activity_id 
where mam.module_id= par_moduleid and lac.user_id=module_audiences.user_id group by lac.user_id, mam.module_id
),
pass_percentage = (select case when count(activity_result) > 0
then cast(count(case when activity_result = 'pass' then 1 else null end) / cast(count(activity_result) as decimal(18,2)) * 100 as int)
else NULL
end as passpercentage from  learner_activity_completion lac join module_activities_mapping mam on 
lac.activity_id = mam.activity_id where mam.module_id= par_moduleid and lac.user_id=module_audiences.user_id group by lac.user_id, mam.module_id
),
	updated_on = getutcdate()  
from t$useractivitiescompletionmetrics act
where
module_audiences.module_id = par_moduleid 
and (par_userid is null or module_audiences.user_id = par_userid) and  act.user_id = module_audiences.user_id 
and  module_audiences.user_id in (select user_id from  t$useractivitiescompletionmetrics act);

  
  drop table if exists t$useractivitiescompletionmetrics;
 else
  /* update all module_audience records */
  update public.module_audiences
  set completion_percentage = 0, is_complete = false, started_on = null, last_accessed_on = null, completed_on = null, cumulative_time_spent = 0, updated_on = timezone('utc', current_timestamp(6)), audience_metadata = null, average_score = null, pass_percentage = null 
where module_id = par_moduleid and (par_userid is null or user_id = par_userid);
  /* update all learner_module_summary records */
  update public.learner_module_summary
  set completed_activities = 0 
where module_id = par_moduleid and (par_userid is null or user_id = par_userid);
 end if;
 drop table if exists t$tblmoduleactivityids;
end;
$procedure$
;