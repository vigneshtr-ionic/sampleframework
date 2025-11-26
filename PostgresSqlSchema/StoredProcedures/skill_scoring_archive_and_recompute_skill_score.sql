CREATE OR REPLACE PROCEDURE public.skill_scoring_archive_and_recompute_skill_score(IN par_userid integer, IN par_skillid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
/* -- end of script 2 */
declare
    var_archivedskillscore numeric(18, 2) default (select
        current_skill_score
        from public.skill_users_mapping
        where user_id = par_userid and skill_id = par_skillid and user_context_id = 2);
    var_new360assessmentsscore numeric(18, 2) default 0;
    var_newlearningdisciplinescore numeric(18, 2) default 0;
    var_newlearningcuriosityscore numeric(18, 2) default 0;
    var_newlearningeffectivenessscore numeric(18, 2) default 0;
    var_newlearningagilityscore numeric(18, 2) default 0;
    var_deg_360_score numeric(18, 2) default (select
        deg_360_assessments_score
        from public.user_skill_scoring_components
        where user_id = par_userid and skill_id = par_skillid);
    var_newskillscore numeric(18, 2) default (select
        current_skill_score
        from public.skill_users_mapping
        where user_context_id = 2 and user_id = par_userid and skill_id = par_skillid);
begin
    select
        deg_360_assessments_score, learning_discipline_score, learning_curiosity_score, learning_effectiveness_score, learning_agility_score
        into var_new360assessmentsscore, var_newlearningdisciplinescore, var_newlearningcuriosityscore, var_newlearningeffectivenessscore, var_newlearningagilityscore
        from public.user_skill_scoring_components
        where user_id = par_userid and skill_id = par_skillid;
    /* check if record exists in user_skill_scoring_history */

    if exists (select
        1
        from public.user_skill_scoring_history
        where user_id = par_userid and skill_id = par_skillid and aws_sqlserver_ext.conv_string_to_date(updated_on) = aws_sqlserver_ext.conv_string_to_date(timezone('utc', current_timestamp(6)))) then
        /* update user_skill_scoring_history with new values */
        update public.user_skill_scoring_history
        set skill_score = var_archivedskillscore, deg_360_assessments_score = var_new360assessmentsscore, learning_discipline_score = var_newlearningdisciplinescore, learning_curiosity_score = var_newlearningcuriosityscore, learning_effectiveness_score = var_newlearningeffectivenessscore, learning_agility_score = var_newlearningagilityscore, updated_on = timezone('utc', current_timestamp(6))
            where user_id = par_userid and skill_id = par_skillid and aws_sqlserver_ext.conv_string_to_date(updated_on) = aws_sqlserver_ext.conv_string_to_date(timezone('utc', current_timestamp(6)));
    else
        /* else if no user_skill_scoring_history record exists */
        /* insert into user_skill_scoring_history */
        insert into public.user_skill_scoring_history (user_id, skill_id, skill_score, deg_360_assessments_score, learning_discipline_score, learning_curiosity_score, learning_effectiveness_score, learning_agility_score, updated_on)
        values (par_userid, par_skillid, var_archivedskillscore, var_new360assessmentsscore, var_newlearningdisciplinescore, var_newlearningcuriosityscore, var_newlearningeffectivenessscore, var_newlearningagilityscore, timezone('utc', current_timestamp(6)));
    end if;
    /* execute stored procedure to recompute the skillscore */
    call public.skillscoring_checkandupdateskillscoreforuser(par_userid := par_userid, par_skillid := par_skillid, par_deg_360_score := var_deg_360_score);
    open p_refcur for
    select
        var_archivedskillscore as archivedskillscore, var_newskillscore as newskillscore;
end;
$procedure$
;