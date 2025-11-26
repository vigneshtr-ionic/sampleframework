CREATE OR REPLACE FUNCTION public.skillscoring_archive_and_recompute_skill_score(par_userid integer, par_skillid integer)
 RETURNS TABLE(archivedskillscore numeric, newskillscore numeric)
 LANGUAGE plpgsql
AS $function$
/* -- End of Script 2 */
DECLARE
    var_ArchivedSkillScore NUMERIC(18, 2) DEFAULT (SELECT
        current_skill_score
        FROM public.skill_users_mapping
        WHERE user_id = par_UserId AND skill_id = par_SkillId AND user_context_id = 2);
    var_New360AssessmentsScore NUMERIC(18, 2) DEFAULT 0;
    var_NewLearningDisciplineScore NUMERIC(18, 2) DEFAULT 0;
    var_NewLearningCuriosityScore NUMERIC(18, 2) DEFAULT 0;
    var_NewLearningEffectivenessScore NUMERIC(18, 2) DEFAULT 0;
    var_NewLearningAgilityScore NUMERIC(18, 2) DEFAULT 0;
    var_DEG_360_Score NUMERIC(18, 2) DEFAULT (SELECT
        deg_360_assessments_score
        FROM public.user_skill_scoring_components
        WHERE user_id = par_UserId AND skill_id = par_SkillId);
    var_NewSkillScore NUMERIC(18, 2) DEFAULT (SELECT
        current_skill_score
        FROM public.skill_users_mapping
        WHERE user_context_id = 2 AND user_id = par_UserId AND skill_id = par_SkillId);
BEGIN
    SELECT
        deg_360_assessments_score, learning_discipline_score, learning_curiosity_score, learning_effectiveness_score, learning_agility_score
        INTO var_New360AssessmentsScore, var_NewLearningDisciplineScore, var_NewLearningCuriosityScore, var_NewLearningEffectivenessScore, var_NewLearningAgilityScore
        FROM public.user_skill_scoring_components
        WHERE user_id = par_UserId AND skill_id = par_SkillId;
    /* Check if record exists in User_Skill_Scoring_History */

    IF EXISTS (SELECT
        1
        FROM public.user_skill_scoring_history
        WHERE user_id = par_UserId AND skill_id = par_SkillId AND  updated_on::date = CURRENT_DATE) THEN
        /* Update User_Skill_Scoring_History with new values */
        UPDATE public.user_skill_scoring_history
        SET skill_score = var_ArchivedSkillScore, deg_360_assessments_score = var_New360AssessmentsScore, learning_discipline_score = var_NewLearningDisciplineScore, learning_curiosity_score = var_NewLearningCuriosityScore, learning_effectiveness_score = var_NewLearningEffectivenessScore, learning_agility_score = var_NewLearningAgilityScore, updated_on =  CURRENT_TIMESTAMP            WHERE user_id = par_UserId AND skill_id = par_SkillId AND  updated_on::date = CURRENT_DATE;
    ELSE
        /* Else if no User_Skill_Scoring_History record exists */
        /* INSERT INTO User_Skill_Scoring_History */
        INSERT INTO public.user_skill_scoring_history (user_id, skill_id, skill_score, deg_360_assessments_score, learning_discipline_score, learning_curiosity_score, learning_effectiveness_score, learning_agility_score, updated_on)
        VALUES (par_UserId, par_SkillId, var_ArchivedSkillScore, var_New360AssessmentsScore, var_NewLearningDisciplineScore, var_NewLearningCuriosityScore, var_NewLearningEffectivenessScore, var_NewLearningAgilityScore, CURRENT_TIMESTAMP);
    END IF;
    /* Execute stored procedure to recompute the skillScore */
    CALL public.skillscoring_check_and_update_skill_score_for_user(par_UserId := par_UserId, par_SkillId := par_SkillId, par_DEG_360_Score := var_DEG_360_Score);
    return query
    SELECT
        var_ArchivedSkillScore AS archivedskillscore, var_NewSkillScore AS newskillscore;
END;
$function$
;