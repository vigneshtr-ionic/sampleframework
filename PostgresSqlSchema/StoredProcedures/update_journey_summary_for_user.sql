CREATE OR REPLACE PROCEDURE public.update_journey_summary_for_user(IN par_userids text, IN par_journeyid integer, IN par_canmarkcomplete boolean DEFAULT true)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_userid integer;
    var_query text;
    var_elementcount integer;
    
begin
   
    create temporary table t$tmpjourneyelement
    (elementid integer,
        iscomplete boolean,
        userid integer,
        isparticipated boolean);
    create temporary table t$tmpjourneyevaluationinfo
    (journey_id integer,
        evaluation_id integer,
        evaluation_run_id integer,
        user_id integer);
    create temporary table t$tmpuserids
    (userid integer);
    create temporary table t$tbljourneydates
    (user_id integer,
        start_date timestamp without time zone,
        end_date timestamp without time zone);
    insert into t$tmpuserids
    select
        cast (value as integer)
        from string_split(par_userids, ',');
	select
        count(1) into var_elementcount
        from public.journey_mandatory_learning
        where journey_id = par_journeyid;
	

    if var_elementcount > 0 then
        /* module details */
        if exists (select
            1
            from public.journey_mandatory_learning
            where journey_id = par_journeyid and learning_item_type = 1) then
            insert into t$tmpjourneyelement
            select distinct
                jm.learning_item_id, ma.is_complete, ma.user_id,
                case
                    when ma.started_on is not null then true
                    else false
                end
                from public.journey_mandatory_learning as jm
                inner join public.module_audiences as ma
                    on jm.learning_item_id = ma.module_id
                inner join t$tmpuserids
                    on ma.user_id = t$tmpuserids.userid
                where jm.journey_id = par_journeyid and jm.learning_item_type = 1;
        end if;
        /* artifacts detais */

        if exists (select
            1
            from public.journey_mandatory_learning
            where journey_id = par_journeyid and learning_item_type = 2) then
            insert into t$tmpjourneyelement
            select distinct
                jm.learning_item_id, aa.is_complete, aa.user_id,
                case
                    when aa.started_on is not null then true
                    else false
                end
                from public.journey_mandatory_learning as jm
                inner join public.artifacts as ar
                    on ar.id = jm.learning_item_id
                inner join public.artifact_audiences as aa
                    on lower(ar.artifact_id) = lower(aa.artifact_id)
                inner join t$tmpuserids
                    on aa.user_id = t$tmpuserids.userid
                where jm.journey_id = par_journeyid and jm.learning_item_type = 2;
        end if;
        /* evaluation details */

        if exists (select
            1
            from public.journey_mandatory_learning
            where journey_id = par_journeyid and learning_item_type = 4) then
            
            insert into t$tmpjourneyevaluationinfo
                 Select  
	 jm.Journey_Id, 
  (jume->>'evaluationId')::int as Evaluation_Id,
	(jume->>'evaluationRunId')::int as Evaluation_Run_Id,
	    ju.User_Id  
    From  
    Journey_Mandatory_Learning jm  
	
    INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id  

	cross join lateral jsonb_array_elements(ju.Journey_User_Meta::jsonb->'evaluationRuns') as jum
	cross join lateral jsonb_array_elements(jum->'evaluations') jume

	where  ju.Journey_User_Meta is not null and  ju.Journey_User_Meta is json
                and  jm.journey_id = par_journeyid
                group by jm.journey_id, evaluation_id, evaluation_run_id, ju.user_id;
            
            insert into t$tmpjourneyelement
            select
                ea.evaluation_id,
                case
                    when avg(ea.evaluation_status) = 1 then 1
                    else 0
                end, ea.evaluatee_user_id,
                case
                    when min(ea.evaluation_status) = 1 then 1
                    else 0
                end
                from public.journey_mandatory_learning as jm
                left outer join t$tmpjourneyevaluationinfo as je
                    on je.journey_id = jm.journey_id and jm.learning_item_id = je.evaluation_id
                left outer join public.evaluation_audiences as ea
                    on ea.evaluation_id = je.evaluation_id and ea.evaluation_run_id = je.evaluation_run_id and ea.evaluatee_user_id = je.user_id
                inner join t$tmpuserids
                    on ea.evaluatee_user_id = t$tmpuserids.userid
                where jm.journey_id = par_journeyid and jm.learning_item_type = 4
                group by ea.evaluation_id, ea.evaluation_run_id, ea.evaluatee_user_id;
        end if;
       

        if exists (select
            1
            from public.journey_mandatory_learning
            where journey_id = par_journeyid and learning_item_type = 5) then
            insert into t$tmpjourneyelement
            select
                o.ojt_id,
                case
                    when coalesce(ea.evaluation_status, 0) = 7 then 1
                    else 0
                end, oas.audience_user_id,
                case
                    when oas.start_date is not null then 1
                    else 0
                end
                from public.journey_mandatory_learning as jml
                inner join public.ojt as o
                    on o.ojt_id = jml.learning_item_id
                inner join public.journey_users as ju
                    on ju.journey_id = jml.journey_id
                inner join public.ojt_audience_summary as oas
                    on o.ojt_id = oas.ojt_id and oas.audience_user_id = ju.user_id
                inner join t$tmpuserids
                    on oas.audience_user_id = t$tmpuserids.userid
                inner join public.evaluation_audiences as ea
                    on ea.evaluation_id = oas.evaluation_id and ea.evaluatee_user_id = oas.audience_user_id
                where jml.learning_item_type = 5 and jml.journey_id = par_journeyid and oas.isenrolled = 1;
        end if;
        create temporary table t$tmpjourneysummary
        (journey_id integer,
            user_id integer,
            learning_items_assigned integer,
            learning_items_completed integer,
            learning_items_count integer,
            is_complete boolean,
            learning_items_started integer);
        insert into t$tmpjourneysummary
        select
            par_journeyid, userid, (select
                count(1)
                from t$tmpjourneyelement
                where userid = t$tmpuserids.userid), (select
                coalesce(sum(case
                    when iscomplete = true then 1
                    else 0
                end), 0)
                from t$tmpjourneyelement
                where userid = t$tmpuserids.userid), var_elementcount, (select
                case
                    when (sum(case
                        when iscomplete = true then 1
                        else 0
                    end) = var_elementcount) then true
                    else false
                end
                from t$tmpjourneyelement
                where userid = t$tmpuserids.userid), (select
                coalesce(sum(case
                    when isparticipated = true then 1
                    else 0
                end), 0)
                from t$tmpjourneyelement
                where userid = t$tmpuserids.userid)
            from t$tmpuserids;
        /* update start date and end for the journey users */

insert into t$tbljourneydates
select
a.user_id,
min(start_date),
max(end_date)
from
(
    select journey_users.user_id as user_id, learning_item_id, module_audiences.started_on as start_date, completed_on as end_date from
    journey_mandatory_learning
    inner join journey_users on journey_users.journey_id = journey_mandatory_learning.journey_id
    inner join t$tmpuserids on journey_users.user_id = t$tmpuserids.userid
    left join module_audiences on module_audiences.module_id = journey_mandatory_learning.learning_item_id and module_audiences.user_id = journey_users.user_id where learning_item_type = 1 and journey_mandatory_learning.journey_id = par_journeyid 
    union
    select journey_users.user_id as user_id, learning_item_id, artifact_audiences.started_on as start_date, completed_on as end_date from
    journey_mandatory_learning
    inner join journey_users on journey_users.journey_id = journey_mandatory_learning.journey_id
    inner join t$tmpuserids on journey_users.user_id = t$tmpuserids.userid
    inner join artifacts on artifacts.id = journey_mandatory_learning.learning_item_id
    left join artifact_audiences on artifact_audiences.artifact_id = artifacts.artifact_id and artifact_audiences.user_id = journey_users.user_id
    where learning_item_type = 2 and journey_mandatory_learning.journey_id = par_journeyid 
    union
    select journey_users.user_id as user_id, learning_item_id, oas.start_date, oas.end_date
    from journey_mandatory_learning
    inner join journey_users on journey_users.journey_id = journey_mandatory_learning.journey_id
    inner join t$tmpuserids on journey_users.user_id = t$tmpuserids.userid
    left join ojt_audience_summary oas on oas.ojt_id = journey_mandatory_learning.learning_item_id and oas.audience_user_id = t$tmpuserids.userid
    where learning_item_type = 5 and journey_mandatory_learning.journey_id = par_journeyid 
)a
inner join journey_users on journey_users.user_id = a.user_id
inner join learner_journeys on learner_journeys.journey_id = journey_users.journey_id
inner join users on users.user_id = a.user_id
where learner_journeys.journey_id = par_journeyid group by a.user_id;

update journey_user_summary  
	set 
	is_complete = case when par_canmarkcomplete = true then
          t$tmpjourneysummary.is_complete
       else journey_user_summary.is_complete
    end ,
    
	learning_items_assigned = t$tmpjourneysummary.learning_items_assigned,  
	learning_items_completed = t$tmpjourneysummary.learning_items_completed,  
	learning_items_count =  t$tmpjourneysummary.learning_items_count,
	started_on = t$tbljourneydates.start_date,
	completed_on = case when t$tmpjourneysummary.is_complete = true then t$tbljourneydates.end_date else null end,
   learning_items_started = t$tmpjourneysummary.learning_items_started
	--from journey_user_summary  
	from t$tmpjourneysummary  
	join t$tbljourneydates on t$tmpjourneysummary.user_id = t$tbljourneydates.user_id
	where journey_user_summary.journey_id =  par_journeyid 
	and  journey_user_summary.user_id = t$tmpjourneysummary.user_id ;
	
      
     
        insert into public.journey_user_summary (journey_id, user_id, learning_items_assigned, learning_items_completed, learning_items_count, is_complete, started_on, completed_on, learning_items_started)
        select
            t$tmpjourneysummary.journey_id, t$tmpjourneysummary.user_id, t$tmpjourneysummary.learning_items_assigned, t$tmpjourneysummary.learning_items_completed, t$tmpjourneysummary.learning_items_count, t$tmpjourneysummary.is_complete, t$tbljourneydates.start_date,
            case
                when t$tmpjourneysummary.is_complete = true then t$tbljourneydates.end_date
                else null
            end, t$tmpjourneysummary.learning_items_started
            from t$tmpjourneysummary
            inner join t$tbljourneydates
                on t$tmpjourneysummary.user_id = t$tbljourneydates.user_id
            left outer join public.journey_user_summary
                on t$tmpjourneysummary.journey_id = journey_user_summary.journey_id and t$tmpjourneysummary.user_id = journey_user_summary.user_id
            where journey_user_summary.user_id is null;
    else
        insert into t$tmpuserids
        select
            cast (value as integer)
            from string_split(par_userids, ',');
        /* updating the existing records counts to 0 when journey has no items. */
        update public.journey_user_summary
        set is_complete = false, learning_items_assigned = 0, learning_items_completed = 0, learning_items_count = 0, started_on = null, completed_on = null, learning_items_started = 0
        from t$tmpuserids
            where journey_user_summary.user_id = t$tmpuserids.userid and journey_user_summary.journey_id = par_journeyid;
    end if;
    
    drop table if exists t$tmpjourneyelement;
   
    
    drop table if exists t$tmpjourneyevaluationinfo;
   
    
    drop table if exists t$tmpuserids;
   
    drop table if exists t$tbljourneydates;
   
    
    drop table if exists t$tmpjourneysummary;
   
end;
$procedure$
;