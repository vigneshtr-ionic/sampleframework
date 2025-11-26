SELECT     
    CASE 
        -- Check if mapped in standard journey
        WHEN EXISTS (
            SELECT 1
            FROM Learner_Journeys lj
            JOIN Journey_Mandatory_Learning jml ON lj.journey_Id = jml.journey_Id
            JOIN Journey_Users ju ON ju.Journey_Id = lj.journey_Id AND ju.User_Id = @userId
            WHERE Learning_Item_Id = @moduleId AND jml.Learning_Item_Type = @moduleItemType
        ) THEN CAST(1 AS BIT) -- Return 1 if condition is met
        -- Check if mapped in personalized journey
        WHEN EXISTS (
            SELECT 1
            FROM Journey_Skills_Plan jsp
            JOIN Modules m ON m.Module_ID = @moduleId AND jsp.Skill_Id = m.Skill_ID
            JOIN Journey_Users ju ON ju.User_Id = @userId AND ju.Journey_Id = jsp.Journey_Id
        ) THEN CAST(1 AS BIT) -- Return 1 if condition is met
        ELSE CAST(0 AS BIT) -- Return 0 if neither condition is met
    END AS isMappedToJourney; -- Alias the result column as isMappedToJourney
