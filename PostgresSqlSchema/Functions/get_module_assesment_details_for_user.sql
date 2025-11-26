CREATE OR REPLACE FUNCTION public.get_module_assesment_details_for_user(learner_id integer)
 RETURNS TABLE(moduleid integer, assesmentdetailsjson jsonb)
 LANGUAGE plpgsql
AS $function$
BEGIN
	RETURN QUERY
    WITH assessment_details AS (
    SELECT
        Module_Audiences.Module_Id,
        jsonb_agg(jsonb_build_object(
            'ActivityId', Activities.Activity_Id,
            'groupId', (Module_Activities_Mapping.Mapping_Meta_Data ->> 'groupId')::TEXT,
            'ActivityName', Activities.Activity_Name,
            'UserScorePercentage', CASE
                WHEN Activities.Activity_Type_Id = 3 AND jsonb_typeof(coalesce(Activities.Activity_Meta_Information, '{}')) = 'object'
                    AND (Activities.Activity_Meta_Information ->> 'canHideResults')::BOOLEAN
                THEN -1
                ELSE coalesce(ActivityScores_View.UserScorePercentage, 0)
            END,
            'Result', CASE
                WHEN Activities.Activity_Type_Id = 3 AND jsonb_typeof(coalesce(Activities.Activity_Meta_Information, '{}')) = 'object'
                    AND (Activities.Activity_Meta_Information ->> 'canHideResults')::BOOLEAN
                THEN 'N/A'
                WHEN Activities.Activity_Type_Id = 3 
                    AND (SELECT Participant_Status FROM Quiz_Participants WHERE Quiz_Id = Activities.Activity_Id AND Participant_User_Id = 1 LIMIT 1) = 2
                THEN coalesce(ActivityScores_View.Result, '')
                WHEN Activities.Activity_Type_Id = 2 
                    AND (SELECT Participant_Status FROM Assignment_Participants WHERE Assignment_Id = Activities.Activity_Id AND Participant_User_Id = 1 LIMIT 1) IN (4, 7)
                THEN coalesce(ActivityScores_View.Result, '')
                WHEN Activities.Activity_Type_Id = 2 
                    AND (SELECT Participant_Status FROM Assignment_Participants WHERE Assignment_Id = Activities.Activity_Id AND Participant_User_Id = 1 LIMIT 1) IN (2, 3)
                THEN 'Pending evaluation'
                ELSE coalesce(ActivityScores_View.Result, '')
            END
        )) as assesmentDetailsJson
		FROM Module_Activities_Mapping
		INNER JOIN Activities ON Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
		INNER JOIN Module_Audiences ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		LEFT JOIN ActivityScores_View ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
		WHERE Module_Audiences.User_Id = learner_Id
		  AND Activities.Activity_Meta_Information IS NOT NULL
		  AND (
			  (Activities.Activity_Type_Id = 2 AND is_grading_allowed_on_assignment_activity(Module_Activities_Mapping.Activity_Id))
			  OR Activities.Activity_Type_Id IN (3)
			  OR (Activities.Activity_Type_Id = 6 AND Activities.Activity_Meta_Information::text LIKE '%thetrainingarcade.com%')
		  )
		GROUP BY Module_Audiences.Module_Id
	)
	SELECT
		Modules.Module_Id as moduleId,
		COALESCE(assessment_details.assesmentDetailsJson, '[]'::jsonb) AS assesmentDetailsJson
	FROM Modules
	INNER JOIN assessment_details ON Modules.Module_Id = assessment_details.Module_Id;
END; $function$
;