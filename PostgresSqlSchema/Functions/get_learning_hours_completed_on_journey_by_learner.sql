CREATE OR REPLACE FUNCTION public.get_learning_hours_completed_on_journey_by_learner(par_userid integer, par_journeyid integer)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
declare
    var_timespent numeric(18, 2) default 0;
    var_journeylauncheddate timestamp without time zone
     = (select (journey_metadata->>'publishedOn')::timestamp from learner_journeys where journey_id = par_journeyid);
   
begin
    create temporary table getlearninghourscompletedonjourneybylearner
    (skill_id integer,
        timespent numeric(18, 2),
        targetlearning numeric(18, 2));
    insert into getlearninghourscompletedonjourneybylearner
    select
        jsp.skill_id, public.getlearninghourscompletedonskillbylearner(par_userid, jsp.skill_id, var_journeylauncheddate, 1, 1),
        /* mins */
        jse.target_learning_hours * 60
        from public.journey_skills_plan as jsp
        inner join public.journey_skill_enrollments as jse
            on jsp.journey_id = jse.journey_id and jsp.skill_id = jse.skill_id and jse.user_id = par_userid
        where jsp.journey_id = par_journeyid;
    var_timespent := (select
        sum(case
            when timespent > targetlearning then targetlearning
            else timespent
        end)
        from getlearninghourscompletedonjourneybylearner);
    drop table if exists getlearninghourscompletedonjourneybylearner;
    return var_timespent;
end;
$function$
;