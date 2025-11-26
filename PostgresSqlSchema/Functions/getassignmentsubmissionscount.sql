CREATE OR REPLACE FUNCTION public.getassignmentsubmissionscount(par_assignmentid integer, par_adminuserid integer)
 RETURNS TABLE(participantstatus integer, statuscount integer, attachmentcount integer)
 LANGUAGE plpgsql
AS $function$

declare
    var_moduleid integer default (select
        module_id
        from public.module_activities_mapping
        where activity_id = par_assignmentid
        limit 1);
    var_moduleauthorid integer default (select
        module_author
        from public.modules
        where module_id = var_moduleid
        limit 1);
    var_ismoduleauthor BOOLEAN default
    case
        when var_moduleauthorid = par_adminuserid then true
        else false
    end;
    var_evaluatortype integer default (select
    								(a.activity_meta_information->>'evaluatorType')::int
    							  from activities a where a.activity_meta_information is json     							  
    							  and a.activity_id = par_assignmentid);
    
    var_attachmentcount integer default (select
        count(1)
        from public.question_collection as qc
        join public.file_attachments as fa
            on qc.question_id = fa.attachment_context_id
        where question_context_type = 2 and attachment_context_type = 4 and qc.question_context_id = par_assignmentid);
    var_allowgrading numeric(1, 0) default (
    select grading_settings->>'allowGrading'
    							 from assignments where assignment_id  = par_assignmentid
    							 and grading_settings is json);
    
    var_isevaluator numeric(1, 0) default (select
        case
            when exists (select
                1
                from t$tbladditionalevaluators
                where evaluatorid = par_adminuserid) or exists (select
                1
                from t$tblmanagerevaluators
                where evaluatorid = par_adminuserid) then 1
            else 0
        end);
begin
    /* drop table if exists #tblassignmentparticipantstatus */
    /* drop table if exists #tbladditionalevaluators */
    /* drop table if exists #tblmanagerevaluators */
    /* drop table if exists #tbluserids */
    create temporary table t$tbladditionalevaluators
    (evaluatorid integer);
    create temporary table t$tblmanagerevaluators
    (evaluatorid integer,
        participantuserid integer);
    create temporary table t$tblassignmentparticipantstatus
    (assignmentid integer,
        participantuserid integer,
        participantstatus integer);
    create temporary table t$tbluserids
    (userid integer);
    /* handling subadmin case */
    insert into t$tbluserids
    select
        user_id
        from public.module_audiences
        where module_id = var_moduleid and user_id in (select
            user_id
            from public.getalloweduseridsforadminaccess(par_adminuserid));

    if not exists (select
        1
        from t$tbluserids) then
        insert into t$tbluserids
        select
            user_id
            from public.module_audiences
            where module_id = var_moduleid;
    end if;
    /*
    get all assignment evaluators to check whether the current user is evaluator or not.
    hence to update the participant status
    */
    if var_ismoduleauthor = 0 and var_allowgrading = 1 then
        if var_evaluatortype > 0 then
            insert into t$tblmanagerevaluators
            select
                e->>'evaluatorid' as evaluatorid,
                ap.participant_user_id
            from 
                assignment_participants ap
            cross join lateral 
                jsonb_array_elements(ap.participant_metadata::jsonb) as e
            where 
                ap.assignment_id = par_assignmentid
                and e->>'evaluatorid' = par_adminuserid;
        else
            
            insert into t$tbladditionalevaluators
            				select
            					e->>'evaluators'
            				from activities a
            				cross join lateral jsonb_array_elements(a.activity_meta_information) e
            				where a.activity_meta_information is json
            				and a.activity_id = par_assignmentid;
            
            begin
            end;
        end if;
    end if;

    if (var_isevaluator = 1 and var_evaluatortype = 0) or var_ismoduleauthor = 1 then
        
        insert into t$tblassignmentparticipantstatus
        	select
        		assignment_id,
        		participant_user_id,
        		(case  when participant_status = 1 then 1
        			   when var_allowgrading = 1 and len(pm->>'isevaluated')>0  and participant_status > 1
        					then
        						case when isevaluated = 1
        								then 4
        								else 3
        						end -- 3 - submitted and not graded, 4 - submitted and graded
        					else
        						case when participant_status = 4
        								then 6
        								else 5
        						end -- 5 - submitted and not viewed, 6 - submitted and viewed
        		end) as participantstatus
        	from assignment_participants        	
		cross join lateral jsonb_array_elements(participant_metadata) pm
	where assignment_id=par_assignmentid
        	and (pm->'evaluatorId' = par_adminuserid  or evaluatorid is null)
        	and ( var_allowgrading = 0
                  or (
                    var_allowgrading= 1
                    and (
        			participant_status = 1
        			or
        			(participant_status > 1 and
                      participant_metadata is not null
                      and participant_metadata is json
                    ))));
                
        
    else
        if var_isevaluator = 1 and var_evaluatortype > 0 then
            insert into t$tblassignmentparticipantstatus
            select
                ap.assignment_id, ap.participant_user_id, (case
                    when ap.participant_status = 1 then 1
                /* 1 - inprogress */
                    when ap.participant_status = 7 and tme.evaluatorid = par_adminuserid then 4
                /* 4 - submitted and graded */
                    else 3
                end) as participantstatus
                from public.assignment_participants as ap
                left outer join t$tblmanagerevaluators as tme
                    on tme.participantuserid = ap.participant_user_id
                where assignment_id = par_assignmentid;
        else
            insert into t$tblassignmentparticipantstatus
            select
                assignment_id, participant_user_id,
                case
                    when participant_status = 1 then 1
                /* 1 - inprogress */
                    when var_allowgrading = 0 then 5
                /* 5 - submitted and not viewed */
                    else 3
                    /* 3 - submitted and not graded */
                end as participantstatus
                from public.assignment_participants
                where assignment_id = par_assignmentid;
        end if;
    end if;
    return query
    select
        coalesce(participantstatus, 0) as participantstatus, count(1) as statuscount, var_attachmentcount as attachmentcount
        from public.module_audiences as ma
        join public.module_activities_mapping as mam
            on mam.module_id = ma.module_id
        left outer join t$tblassignmentparticipantstatus as ap
            on mam.activity_id = ap.assignmentid and ma.user_id = ap.participantuserid
        join t$tbluserids as user_ids
            on user_ids.userid = ma.user_id
        where mam.activity_id = par_assignmentid
        group by participantstatus;
    
    
    drop table if exists t$tbladditionalevaluators;
   
    
    drop table if exists t$tblmanagerevaluators;
    
    drop table if exists t$tblassignmentparticipantstatus;
    
    
    drop table if exists t$tbluserids;
    
end;
$function$
;