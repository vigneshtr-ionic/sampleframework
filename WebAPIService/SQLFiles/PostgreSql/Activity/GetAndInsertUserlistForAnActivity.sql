DROP TABLE IF EXISTS tmpUserIds;
DROP TABLE IF EXISTS tmpResult;

CREATE TEMP TABLE tmpResult
(
	userList TEXT,
	moduleId INT,
	skillId INT
);

DO $$
DECLARE
    AccessedOn TIMESTAMP := CURRENT_TIMESTAMP AT TIME ZONE 'UTC';
    StartTime TIMESTAMP;
    EstimatedDuration INT;
    MetaData JSONB := '{}'::JSONB; -- Initialize with default empty JSON
    ActivityType INT;
    IsScorm BOOLEAN := FALSE;
    ActivityId INT := :ActivityId; -- Set your ActivityId here
    UserIds JSONB := :UserIds; -- Example UserIds
	ScormMetaData JSONB := '{"cmi":{"_version":"1.0","comments_from_learner":{"_children":"comment,location,timestamp","_count":"0"},"comments_from_lms":{"_children":"comment,location,timestamp","_count":"0"},"completion_status":"completed","completion_threshold":"0","credit":"credit","entry":"ab-initio","exit":"","interactions":{"_children":"id,type,objectives,timestamp,correct_responses,weighting,learner_response,result,latency,description","_count":"0"},"launch_data":"","learner_id":"","learner_name":"","learner_preference":{"_children":"audio_level,language,delivery_speed,audio_captioning","audio_level":"","language":"","delivery_speed":"","audio_captioning":""},"location":"","max_time_allowed":"","mode":"normal","objectives":{"_children":"id,score,success_status,completion_status,description","_count":"0"},"progress_measure":"0","scaled_passing_score":"0","score":{"_children":"scaled,raw,min,max","scaled":"0","raw":"0","min":"0","max":"0"},"session_time":"PT0H0M0S","success_status":"unknown","suspend_data":"","time_limit_action":"","total_time":"PT0H0M0S"},"adl":{"nav":{"request":"_none_","request_valid":{"continue":"false","previous":"false","choice":{}}}},"ssp":{"allocate":"","_count":"0"}}'::JSONB;
BEGIN
    SELECT Estimated_Duration, Activity_Type_ID INTO EstimatedDuration, ActivityType
    FROM Activities WHERE Activity_ID = ActivityId;
    
    SELECT COUNT(*) > 0
	INTO IsScorm
	FROM Document_Activity_Pages
	WHERE Activity_Id = ActivityId AND Page_Url COLLATE "en_US.utf8" LIKE '%imsmanifest.xml';

    -- Adjust MetaData based on conditions
    IF ActivityType = 9 AND IsScorm THEN
        MetaData := ScormMetaData;
    END IF;
    
    StartTime := AccessedOn - (EstimatedDuration * interval '1 second');

    CREATE TEMP TABLE tmpUserIds(userId INT);
    INSERT INTO tmpUserIds(userId)
    SELECT jsonb_array_elements_text(UserIds)::INT;
	
	INSERT INTO tmpResult
	SELECT 
    '[' || STRING_AGG(ma.user_Id::TEXT, ',') || ']' as userIdsList, 
    m.module_Id as moduleId, 
    m.skill_ID as skillId
	FROM tmpUserIds t 
	JOIN module_Audiences ma ON t.userId = ma.User_Id
	JOIN Modules m ON m.module_Id = ma.module_ID
	JOIN Module_Activities_Mapping maa ON maa.Module_Id = ma.module_ID
	LEFT JOIN Learner_Activity_Completion lac ON lac.activity_Id = ActivityId AND lac.User_Id = ma.user_Id
	WHERE maa.Activity_Id = ActivityId AND lac.User_Id IS NULL
	GROUP BY m.module_Id, m.skill_ID;

    INSERT INTO Learner_Activity_Analytics (User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Updated_On, Is_Accessed_Online)
    SELECT 
        t.userId, ActivityId, StartTime, AccessedOn,
        CASE 
            WHEN ActivityType = 9 AND IsScorm THEN 
                jsonb_set(jsonb_set(MetaData, '{cmi,learner_id}', to_jsonb(u.User_Id::text)), '{cmi,learner_name}', to_jsonb(u.user_name::text))
            WHEN ActivityType = 9 THEN 
                '{"cmi": {"completion_status": "completed"}}'::JSONB
            ELSE 
                '{}'::JSONB
        END,
        AccessedOn, TRUE
    FROM tmpUserIds t
    JOIN Users u ON t.userId = u.User_Id
    LEFT JOIN Learner_Activity_Completion lac ON lac.activity_Id = ActivityId AND lac.User_Id = u.User_Id
    WHERE lac.User_Id IS NULL;
	
END $$;

SELECT * FROM tmpResult;