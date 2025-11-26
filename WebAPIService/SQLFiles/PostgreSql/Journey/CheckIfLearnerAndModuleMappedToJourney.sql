-- Check if mapped in standard journey
SELECT CASE 
    WHEN EXISTS (
        SELECT 1
        FROM Learner_Journeys lj
        JOIN Journey_Mandatory_Learning jml ON lj.journey_id = jml.journey_id
        JOIN Journey_Users ju ON ju.journey_id = lj.journey_id AND ju.user_id = @userId
        WHERE learning_item_id = @moduleId AND jml.learning_item_type = @moduleItemType
    ) THEN TRUE
    -- Check if mapped in personalized journey
    WHEN EXISTS (
        SELECT 1
        FROM Journey_Skills_Plan jsp
        JOIN Modules m ON m.module_id = @moduleId AND jsp.skill_id = m.skill_id
        JOIN Journey_Users ju ON ju.user_id = @userId AND ju.journey_id = jsp.journey_id
    ) THEN TRUE
    -- If neither condition is met, return FALSE
    ELSE FALSE
END AS isMappedToJourney;