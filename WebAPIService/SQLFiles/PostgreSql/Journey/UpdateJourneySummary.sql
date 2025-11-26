CREATE TEMP TABLE tblParams AS 
SELECT 
    @journeyId AS journeyId, 
    @canMarkComplete AS canMarkComplete;

DO $$
DECLARE
    userIds TEXT;
    journeyId INT;
    canMarkComplete BOOLEAN;
BEGIN
    SELECT journeyId, canMarkComplete 
    INTO journeyId, canMarkComplete
    FROM tblParams;
    
    SELECT STRING_AGG(DISTINCT user_id::TEXT, ', ')
    INTO userIds
    FROM Journey_User_Summary
    WHERE Journey_Id = journeyId;
    
    CALL update_journey_summary_for_user(userIds, journeyId, canMarkComplete);
END $$;