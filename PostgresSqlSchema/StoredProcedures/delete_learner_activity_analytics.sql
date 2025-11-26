CREATE OR REPLACE PROCEDURE public.delete_learner_activity_analytics(IN par_activityids text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_wherecondition text;
begin
    begin
      
        create temporary table tblactivityids$deletelearneractivityanalytics
        (id bigint generated always as identity (start with 1 increment by 1),
            activity_id integer not null);
        insert into tblactivityids$deletelearneractivityanalytics (activity_id)
        select   unnest(STRING_TO_ARRAY(par_activityids, ','))::int;
        var_wherecondition := 'where activity_id in (' || par_activityids || ')';
        call public.insert_to_deleted_table('learner_activity_analytics', var_wherecondition);
        delete from public.learner_activity_analytics
            where activity_id in (select
                activity_id
                from tblactivityids$deletelearneractivityanalytics);
        call public.insert_to_deleted_table('learner_activity_completion', var_wherecondition);
        delete from public.learner_activity_completion
            where activity_id in (select
                activity_id
                from tblactivityids$deletelearneractivityanalytics);
        call public.insert_to_deleted_table('participant_activity_engagement_analytics', var_wherecondition);
        delete from public.participant_activity_engagement_analytics
            where activity_id in (select
                activity_id
                from tblactivityids$deletelearneractivityanalytics);
        call public.insert_to_deleted_table('activity_view_log', var_wherecondition);
        delete from public.activity_view_log
            where activity_id in (select
                activity_id
                from tblactivityids$deletelearneractivityanalytics);
        
        exception
            when others then
               
                raise;
        
    end;
        drop table if exists tblactivityids$deletelearneractivityanalytics;
end;
$procedure$
;