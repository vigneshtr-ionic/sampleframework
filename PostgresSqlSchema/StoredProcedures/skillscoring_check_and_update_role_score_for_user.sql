CREATE OR REPLACE PROCEDURE public.skillscoring_check_and_update_role_score_for_user(IN par_userid integer, IN par_debug integer DEFAULT 0)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    var_NewRoleScore NUMERIC(18, 2);
    var_json TEXT DEFAULT (SELECT
        setting_value
        FROM public.application_settings
        WHERE setting_id = 47
        LIMIT 1);
    var_leadershipRoleUDFId INTEGER DEFAULT (   
   select var_json->>'leadershipRoleUDFId'::int );
   
    var_leadershipRoleListItemId INTEGER DEFAULT (SELECT
        CAST (field_value AS INTEGER)
        FROM public.user_meta_data
        WHERE field_id = var_leadershipRoleUDFId AND user_id = par_userId);
    var_functionalCategoryWeight NUMERIC(18, 2) DEFAULT 0;
    var_leadershipCategoryWeight NUMERIC(18, 2) DEFAULT 0;
    var_mindsetCategoryWeight NUMERIC(18, 2) DEFAULT 0;
    var_digitalCategoryWeight NUMERIC(18, 2) DEFAULT 0;
    var_functionalCategoryScore NUMERIC(18, 2) ;
	var_leadershipCategoryScore NUMERIC(18, 2);
	 var_mindsetCategoryScore NUMERIC(18, 2);
	  var_digitalCategoryScore NUMERIC(18, 2);
	  
BEGIN

 SELECT
        role_functional_weightage, role_leadership_weightage, role_mindset_weightage, role_digital_weightage
        INTO var_functionalCategoryWeight, var_leadershipCategoryWeight, var_mindsetCategoryWeight, var_digitalCategoryWeight
        FROM public.leadership_role_weightages
        WHERE list_item_id = var_leadershipRoleListItemId;
		  DROP TABLE IF EXISTS t$skillcategoryscoreaverages; 
CREATE TEMPORARY TABLE t$skillcategoryscoreaverages
    (category_id INTEGER,
        avg_skill_score NUMERIC(18, 2));
    INSERT INTO t$skillcategoryscoreaverages
    SELECT
        cat.category_id, AVG(sku.current_skill_score)
        FROM public.program_categories AS cat
        LEFT OUTER JOIN public.programs AS p
            ON p.program_category_id = cat.category_id
        LEFT OUTER JOIN public.skills AS s
            ON s.program_id = p.program_id
        LEFT OUTER JOIN public.skill_users_mapping AS sku
            ON sku.skill_id = s.skill_id AND sku.user_id = par_userId AND sku.user_context_id = 2 AND sku.is_user_self_enrolled = 0
        GROUP BY cat.category_id;
    
    	SELECT COALESCE(Avg_Skill_Score, 0) into var_functionalCategoryScore FROM t$skillcategoryscoreaverages
    		WHERE Category_Id = var_json->>'$skillCategoryIds.functional'::int;
   
    	SELECT COALESCE(Avg_Skill_Score, 0) into var_leadershipCategoryScore FROM t$skillcategoryscoreaverages
    		WHERE Category_Id =  var_json->'skillCategoryIds'->>'leadership'::int; 
  
   
    		SELECT COALESCE(Avg_Skill_Score, 0)  into var_mindsetCategoryScore FROM t$skillcategoryscoreaverages
    		WHERE Category_Id = var_json->'skillCategoryIds'->>'mindset'::int; 
    
    	SELECT COALESCE(Avg_Skill_Score, 0) into var_digitalCategoryScore FROM t$skillcategoryscoreaverages
    		WHERE Category_Id = var_json->'skillCategoryIds'->>'digital'::int; 
			
    
   
	 
    var_NewRoleScore := ((var_functionalCategoryWeight * var_functionalCategoryScore) + (var_leadershipCategoryWeight * var_leadershipCategoryScore) + (var_mindsetCategoryWeight * var_mindsetCategoryScore) + (var_digitalCategoryWeight * var_digitalCategoryScore));

    IF par_DEBUG = 1 THEN
        RAISE NOTICE '%', CONCAT('@functionalCategoryScore = ', var_functionalCategoryScore);
        RAISE NOTICE '%', CONCAT('@leadershipCategoryScore = ', var_leadershipCategoryScore);
        RAISE NOTICE '%', CONCAT('@mindsetCategoryScore = ', var_mindsetCategoryScore);
        RAISE NOTICE '%', CONCAT('@digitalCategoryScore = ', var_digitalCategoryScore);
        RAISE NOTICE '%', CONCAT('@NewRoleScore = ', var_NewRoleScore);
    END IF;
    /* Check if record exists in User_Role_Scores */

    IF EXISTS (SELECT
        1
        FROM public.user_role_scores
        WHERE user_id = par_userId) THEN
        /* Update User_Role_Scores with new values */
        UPDATE public.user_role_scores
        SET role_fitment_score = var_NewRoleScore, updated_on =  CURRENT_TIMESTAMP    WHERE user_id = par_userId;
    ELSE
        /* Else if User_Role_Scores record does not exist */
        /* INSERT INTO User_Role_Scores */
        INSERT INTO public.user_role_scores (user_id, role_fitment_score, updated_on)
        VALUES (par_userId, var_NewRoleScore,CURRENT_TIMESTAMP);
    END IF;   
    
    DROP TABLE IF EXISTS t$skillcategoryscoreaverages;
    
END;
$procedure$
;