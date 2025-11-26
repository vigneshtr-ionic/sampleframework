CREATE OR REPLACE FUNCTION public.get_target_proficiency_of_skills_for_user(par_userid integer, par_skillids_json text DEFAULT '[]'::text, par_include_only_default_skill_mapping bool DEFAULT FALSE)
RETURNS TABLE(skill_id integer, mapping_idr integer, target_proficiency_level integer)
LANGUAGE plpgsql
AS $function$

DECLARE
	var_apply_skill_filter BOOLEAN;
	var_query TEXT;
	const_user_context__learner INT := 2;
	
BEGIN
		
	DROP TABLE IF EXISTS temp_mapping_ids;

	CREATE TEMP TABLE temp_mapping_ids AS
	SELECT 
		mapping_id
	FROM udfs_mapping_field_value_associations AS umfva
	INNER JOIN user_meta_data AS umd 
		ON umd.field_id = umfva.field_id
		AND umd.Field_Value COLLATE "C" ~ '^[0-9]+$' 
		AND (umd.field_value::INT) IS NOT NULL 
		AND umd.field_value::INT = umfva.list_item_id 
		AND umd.user_id = par_userid
	GROUP BY mapping_id
	HAVING COUNT(DISTINCT umfva.field_id) = 
		   (SELECT COUNT(DISTINCT umfva1.field_id) 
			FROM udfs_mapping_field_value_associations AS umfva1 
			WHERE umfva1.mapping_id = umfva.mapping_id)
	AND STRING_AGG(umfva.field_id::TEXT || ':' || umfva.list_item_id::TEXT, '#') 
		= STRING_AGG(umd.field_id::TEXT || ':' || umd.field_value::TEXT, '#');

	var_apply_skill_filter := (
		CASE 
			WHEN EXISTS (SELECT 1 FROM jsonb_array_elements_text(par_skillids_json::jsonb)) THEN TRUE
			ELSE FALSE
		END
	);

	var_query := '
		SELECT 
			Result.Skill_Id,
			Result.Mapping_Id,
			Result.Target_Competency_Level AS target_proficiency_level
		FROM (
			SELECT 
				Skill_Id,
				Mapping_Id,
				Target_Competency_Level,
				Is_Default_Skill_Mapping,
				ROW_NUMBER() OVER (PARTITION BY Skill_ID ORDER BY Is_Default_Skill_Mapping DESC, Updated_On DESC) AS rankMo
			FROM (
				SELECT
					UMSA.Skill_Id,
					UMSA.Mapping_Id,
					CASE WHEN SUM.IS_User_Self_Enrolled = FALSE THEN Target_Competency_Level ELSE NULL END AS Target_Competency_Level,
					UMSA.Updated_On,
					1 AS Is_Default_Skill_Mapping
				FROM UDFS_Mapping_Skill_Associations UMSA
				INNER JOIN temp_mapping_ids M 
					ON M.Mapping_ID = UMSA.Mapping_Id
				INNER JOIN Skill_Users_Mapping SUM 
					ON SUM.Skill_Id = UMSA.Skill_Id AND 
						SUM.User_Id = ' || par_userid || ' AND 
						SUM.User_Context_Id = ' || const_user_context__learner || 
				CASE WHEN var_apply_skill_filter THEN ' 
					INNER JOIN jsonb_array_elements_text(''' || par_skillids_json || '''::jsonb) AS SI(Skill_Id) 
						ON SI.Skill_Id::int = UMSA.Skill_Id' 
					ELSE '' END || 
				
				CASE WHEN NOT par_include_only_default_skill_mapping THEN ' 

					WHERE SUM.IS_User_Self_Enrolled = FALSE
				
					UNION ALL 

					SELECT 
							SUMM.Skill_Id,
							NULL AS Mapping_Id,
							Target_Proficiency_Level,
							CURRENT_TIMESTAMP AS Updated_On,
							0 AS Is_Default_Skill_Mapping
						FROM Skill_Users_Mapping SUMM' || 
						CASE WHEN var_apply_skill_filter THEN ' 
							INNER JOIN jsonb_array_elements_text(''' || par_skillids_json || '''::jsonb) AS SI(Skill_Id) 
							ON SI.Skill_Id::int = SUMM.Skill_Id' 
						ELSE '' END || '
						WHERE 
							SUMM.User_Id = ' || par_userid || ' AND 
							SUMM.User_Context_Id = ' || const_user_context__learner || ' AND 
							COALESCE(SUMM.Target_Proficiency_Level, 0) > 0' 
				ELSE '' END || '
			) AS Result
		) AS Result
		WHERE Result.rankMo = 1
	';

	RETURN QUERY EXECUTE var_query;

	DROP TABLE IF EXISTS temp_mapping_ids;
   
END $function$;