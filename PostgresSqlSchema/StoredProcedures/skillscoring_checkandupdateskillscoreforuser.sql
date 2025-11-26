CREATE OR REPLACE PROCEDURE public.skillscoring_checkandupdateskillscoreforuser(IN par_userid integer, IN par_skillid integer, IN par_debug integer DEFAULT 0, IN par_deg_360_score numeric DEFAULT NULL::numeric)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    var_CountOfModulesEnrolledUnderSkill INTEGER DEFAULT (SELECT
        COUNT(ma.module_id)
        FROM public.module_audiences AS ma
        INNER JOIN public.modules AS m
            ON m.module_id = ma.module_id
        WHERE ma.user_id = par_UserId AND m.skill_id = par_SkillId);
    var_New360AssessmentsScore NUMERIC(18, 2) DEFAULT COALESCE(par_DEG_360_Score,(select * from  public.skillscoring_get360_assessments_score_for_user_skill(par_UserId := par_UserId, par_SkillId := par_SkillId)));
    var_NewLearningDisciplineScore NUMERIC(18, 2) DEFAULT 0;
    var_NewLearningCuriosityScore NUMERIC(18, 2) DEFAULT (select * from public.skillscoring_get_learning_curiosity_score_for_user_skill(par_UserId, par_SkillId));
    var_NewLearningEffectivenessScore NUMERIC(18, 2) DEFAULT (SELECT
        COALESCE(CAST (AVG(v.userscorepercentage) AS NUMERIC(18, 2)), 0)
        FROM public.activityscores_view AS v
        INNER JOIN public.module_activities_mapping AS mam
            ON mam.activity_id = v.activityid
        INNER JOIN public.modules AS m
            ON m.module_id = mam.module_id
        WHERE v.userid = par_UserId AND m.skill_id = par_SkillId);
		
    var_json VARCHAR(4000) DEFAULT (SELECT
        setting_value
        FROM public.application_settings
        WHERE setting_id = 47
        LIMIT 1);
		var_LearningDisciplineWeights NUMERIC(5, 2)  DEFAULT (   
   select var_json->'weightsForLearningAgilityScore'->>'learningDiscipline' ::NUMERIC );
   
		 var_LearningCuriosityWeights NUMERIC(5, 2) DEFAULT
		  (   
   select var_json->'weightsForLearningAgilityScore'->>'learningCuriosity' ::NUMERIC );
		     var_learningEffectivenessWeights NUMERIC(5, 2) DEFAULT (   
   select var_json->'weightsForLearningAgilityScore'->>'learningEffectiveness' ::NUMERIC );

   
    var_NewLearningAgilityScore NUMERIC(18, 2) DEFAULT ((var_NewLearningDisciplineScore * var_LearningDisciplineWeights) + (var_NewLearningCuriosityScore * var_LearningCuriosityWeights) + (var_NewLearningEffectivenessScore * var_learningEffectivenessWeights));
    var_assessmentCount INTEGER DEFAULT (SELECT
        COUNT(v.userscorepercentage)
        FROM public.activityscores_view AS v
        INNER JOIN public.module_activities_mapping AS mam
            ON mam.activity_id = v.activityid
        INNER JOIN public.modules AS m
            ON m.module_id = mam.module_id
        WHERE v.userid = par_UserId AND m.skill_id = par_SkillId);
    var_NewSkillScore NUMERIC(18, 2) DEFAULT(
	var_NewLearningAgilityScore * var_json->'weightsForSkillScore'->>'learningAgility'::NUMERIC  +
	var_New360AssessmentsScore * var_json->'weightsForSkillScore'->>'feedback360Degree'::NUMERIC 
	);
	
BEGIN
    /* Compute each individual Score - Deg_360_Assessments_Score, */
    /* Learning_Discipline_Score, Learning_Curiosity_Score, Learning_Effectiveness_Score */
    IF var_CountOfModulesEnrolledUnderSkill > 0 THEN
        /* @NewLearningDisciplineScore = coursescompleted / @CountOfModulesEnrolledUnderSkill */
        SELECT
            CAST (COUNT(ma.module_id) AS NUMERIC(18, 2)) * 100 / var_CountOfModulesEnrolledUnderSkill
            INTO var_NewLearningDisciplineScore
            FROM public.module_audiences AS ma
            INNER JOIN public.modules AS m
                ON m.module_id = ma.module_id
            WHERE ma.user_id = par_UserId AND m.skill_id = par_SkillId AND ma.is_complete = 1;
    END IF;

    IF par_DEBUG = 1 THEN
        RAISE NOTICE '%', CONCAT('@New360AssessmentsScore = ', var_New360AssessmentsScore);
        RAISE NOTICE '%', CONCAT('@NewLearningDisciplineScore = ', var_NewLearningDisciplineScore);
        RAISE NOTICE '%', CONCAT('@NewLearningCuriosityScore = ', var_NewLearningCuriosityScore);
        RAISE NOTICE '%', CONCAT('@NewLearningEffectivenessScore = ', var_NewLearningEffectivenessScore);
    END IF;
    /* Compute @NewLearningAgilityScore */

    IF var_assessmentCount = 0 THEN
        var_NewLearningAgilityScore := (((var_NewLearningDisciplineScore * var_LearningDisciplineWeights) + (var_NewLearningCuriosityScore * var_LearningCuriosityWeights)) / (var_LearningDisciplineWeights + var_LearningCuriosityWeights));
    END IF;
    /* Compute @NewSkillScore */

    IF par_DEBUG = 1 THEN
        RAISE NOTICE '%', CONCAT('@NewLearningAgilityScore = ', var_NewLearningAgilityScore);
        RAISE NOTICE '%', CONCAT('@NewSkillScore = ', var_NewSkillScore);
    END IF;
    /* Check if record exists in User_Skill_Scoring_Components */

    IF EXISTS (SELECT
        1
        FROM public.user_skill_scoring_components
        WHERE user_id = par_UserId AND skill_id = par_SkillId) THEN
        /* check if the new computed scores are different and if so update */
        IF NOT EXISTS (SELECT
            1
            FROM public.user_skill_scoring_components
            WHERE user_id = par_UserId AND skill_id = par_SkillId AND deg_360_assessments_score = var_New360AssessmentsScore AND learning_discipline_score = var_NewLearningDisciplineScore AND learning_curiosity_score = var_NewLearningCuriosityScore AND learning_effectiveness_score = var_NewLearningEffectivenessScore AND learning_agility_score = var_NewLearningAgilityScore) THEN
            /* Update User_Skill_Scoring_Components with new values */
            UPDATE public.user_skill_scoring_components
            SET deg_360_assessments_score = var_New360AssessmentsScore, learning_discipline_score = var_NewLearningDisciplineScore, learning_curiosity_score = var_NewLearningCuriosityScore, learning_effectiveness_score = var_NewLearningEffectivenessScore, learning_agility_score = var_NewLearningAgilityScore, updated_on = CURRENT_TIMESTAMP
                WHERE user_id = par_UserId AND skill_id = par_SkillId;
            /* update Skill_Users_Mapping with new Skill Score */
            UPDATE public.skill_users_mapping
            SET current_skill_score = var_NewSkillScore, previous_skill_score = current_skill_score, skill_score_updated_on = CURRENT_TIMESTAMP 
                WHERE skill_id = par_SkillId AND user_id = par_UserId AND user_context_id = 2
            /* LEARNER Context record; */
            ;
        END IF;
    ELSE
        /* Else if no User_Skill_Scoring_Components record exists */
        /* INSERT INTO User_Skill_Scoring_Components */
        INSERT INTO public.user_skill_scoring_components (user_id, skill_id, deg_360_assessments_score, learning_discipline_score, learning_curiosity_score, learning_effectiveness_score, learning_agility_score, updated_on)
        VALUES (par_UserId, par_SkillId, var_New360AssessmentsScore, var_NewLearningDisciplineScore, var_NewLearningCuriosityScore, var_NewLearningEffectivenessScore, var_NewLearningAgilityScore,CURRENT_TIMESTAMP);
        /* update Skill_Users_Mapping with new Skill Score */
        UPDATE public.skill_users_mapping
        SET current_skill_score = var_NewSkillScore, skill_score_updated_on = CURRENT_TIMESTAMP
            WHERE skill_id = par_SkillId AND user_id = par_UserId AND user_context_id = 2
        /* LEARNER Context record; */
        ;
    END IF;
END;
$procedure$
;