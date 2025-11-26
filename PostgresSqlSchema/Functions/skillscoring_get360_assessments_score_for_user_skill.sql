CREATE OR REPLACE FUNCTION public.skillscoring_get360_assessments_score_for_user_skill(par_userid integer, par_skillid integer, par_evaluationid integer DEFAULT 0, par_evaluationrunid integer DEFAULT 0)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
declare
    var_normalized_360degreefeedback_score numeric(18, 2) default 0;
    var_json varchar(4000) default (select
        setting_value
        from public.application_settings
        where setting_id = 47
        limit 1);
    var_leadershiproleudfid integer default(
	select var_json::json->'leadershiproleudfid'::int
	);
   
    var_leadershiprolelistitemid integer default (select
        cast (field_value as integer)
        from public.user_meta_data
        where field_id = var_leadershiproleudfid and user_id = par_userid);
    var_selfappraisalweight numeric(18, 2) default 0;
    var_peerappraisalweight numeric(18, 2) default 0;
    var_reporteeappraisalweight numeric(18, 2) default 0;
    var_managerappraisalweight numeric(18, 2) default 0;
    var_selfappraisalscore numeric(18, 2) default public.skillscoring_getappraisalscoreforevaluationcategoryanduserskill(par_userid, par_skillid, 1, par_evaluationid, par_evaluationrunid);
    var_peerappraisalscore numeric(18, 2) default public.skillscoring_getappraisalscoreforevaluationcategoryanduserskill(par_userid, par_skillid, 2, par_evaluationid, par_evaluationrunid);
    var_reporteeappraisalscore numeric(18, 2) default public.skillscoring_getappraisalscoreforevaluationcategoryanduserskill(par_userid, par_skillid, 4, par_evaluationid, par_evaluationrunid);
    var_managerappraisalscore numeric(18, 2) default public.skillscoring_getappraisalscoreforevaluationcategoryanduserskill(par_userid, par_skillid, 3, par_evaluationid, par_evaluationrunid);
    var_nr numeric(18, 2) default 0;
    var_dr numeric(18, 2) default 0;
    var_360degreefeedbackscore numeric(18, 2) default 0;
    var_max_360feedback_score numeric(18, 2) default 125;
begin
    /* gets the appraisal weightages based of leadership role */
    select
        feedback_self_weightage, feedback_peer_weightage, feedback_manager_weightage, feedback_reportee_weightage
        into var_selfappraisalweight, var_peerappraisalweight, var_managerappraisalweight, var_reporteeappraisalweight
        from public.leadership_role_weightages
        where list_item_id = var_leadershiprolelistitemid;
    /* self */
    /* peer */
    /* reportee, using 4 as we need this data from evaluatee perspective */
    /* manager, using 3 as we need this data from evaluatee perspective */

    if var_selfappraisalscore is not null then
        var_nr := var_nr + (var_selfappraisalweight * var_selfappraisalscore);
        var_dr := var_dr + var_selfappraisalweight;
        /* print concat('@selfappraisalweight * @selfappraisalscore = ', @selfappraisalweight, ' * ', @selfappraisalscore); */
    end if;

    if var_peerappraisalscore is not null then
        var_nr := var_nr + (var_peerappraisalweight * var_peerappraisalscore);
        var_dr := var_dr + var_peerappraisalweight;
        /* print concat('@peerappraisalweight * @peerappraisalscore = ', @peerappraisalweight, ' * ', @peerappraisalscore); */
    end if;

    if var_reporteeappraisalscore is not null then
        var_nr := var_nr + (var_reporteeappraisalweight * var_reporteeappraisalscore);
        var_dr := var_dr + var_reporteeappraisalweight;
        /* print concat('@reporteeappraisalweight * @reporteeappraisalscore = ', @reporteeappraisalweight, ' * ', @reporteeappraisalscore); */
    end if;

    if var_managerappraisalscore is not null then
        var_nr := var_nr + (var_managerappraisalweight * var_managerappraisalscore);
        var_dr := var_dr + var_managerappraisalweight;
        /* print concat('@managerappraisalweight * @managerappraisalscore = ', @managerappraisalweight, ' * ', @managerappraisalscore); */
    end if;

    if var_dr > 0 then
        var_360degreefeedbackscore := var_nr / var_dr;
        var_normalized_360degreefeedback_score := (var_360degreefeedbackscore / var_max_360feedback_score) * 100;
        /* normalize 360 degree score to 100 out of 125 */
    end if;
    return var_normalized_360degreefeedback_score;
end;
$function$
;