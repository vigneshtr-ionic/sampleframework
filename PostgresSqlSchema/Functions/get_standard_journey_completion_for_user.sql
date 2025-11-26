CREATE OR REPLACE FUNCTION public.get_standard_journey_completion_for_user(par_userid integer, par_journeyid integer)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
/* -- end of script 3 */
declare
    var_completionpercentage numeric(18, 2) default 0;
    var_journeylearningitemcount integer default (select
        count(1)
        from public.journey_mandatory_learning
        where journey_id = par_journeyid);
    var_journeyitemscompletedcount integer default (select
        sum(iscomplete)
        from useritemcompletions$getstandardjourneycompletionforuser);
begin
    if (var_journeylearningitemcount > 0) then
        create temporary table useritemcompletions$getstandardjourneycompletionforuser
        (id text,
            iscomplete integer);
        insert into useritemcompletions$getstandardjourneycompletionforuser
        select
            learning_item_id,
            case
                when learning_item_type = 1 then (select
                    case
                        when is_complete = 1 then 1
                        else 0
                    end
                    from public.module_audiences
                    where module_id = cast (learning_item_id as integer) and user_id = par_userid)
                when learning_item_type = 2 then (select
                    case
                        when is_complete = 1 then 1
                        else 0
                    end
                    from public.artifact_audiences as aa
                    inner join public.artifacts as a
                        on lower(aa.artifact_id) = lower(a.artifact_id)
                    where a.id = cast (learning_item_id as integer) and aa.user_id = par_userid)
                when learning_item_type = 4 then (select
                    case
                        when evaluation_status = 1 then 1
                        else 0
                    end
                    from public.evaluation_audiences
                    where evaluation_run_id = cast (learning_item_id as integer) and evaluator_user_id = par_userid and evaluatee_user_id = par_userid)
            end
            from public.journey_mandatory_learning
            where journey_id = par_journeyid;
        var_completionpercentage := var_journeyitemscompletedcount / var_journeylearningitemcount;
        drop table if exists useritemcompletions$getstandardjourneycompletionforuser;
    end if;
    return var_completionpercentage * 100;
end;
$function$
;