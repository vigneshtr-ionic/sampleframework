
--To do: Change the logic to depend only on Module_Session_Participation_Log once the table migration completely done
--DECLARE @sessionId INT= 24746,
--@batchId INT = 24169, 
--@moduleId INT = 39455;
DECLARE @UNMARKED_STATUS INT = 2,
@Confirmed INT =1;      
SELECT 
  CASE 
    WHEN 
      EXISTS (
        SELECT 1 
        FROM Module_Session_Participation_Log 
        WHERE Module_Id = @moduleId and session_id = @sessionId 
          AND batch_id = @batchId 
          AND attendance = @UNMARKED_STATUS
      )
      OR
      EXISTS (
        SELECT 1
        FROM Module_Participation_Log mpl
		  INNER JOIN Module_Audience_Metadata ma
            ON ma.user_id = mpl.user_id
            AND ma.module_id = mpl.module_id
            AND ma.batch_id = mpl.batch_id
        WHERE mpl.Module_Id = @moduleId 
          AND mpl.batch_id = @batchId
          AND ma.Participant_Mode = @Confirmed
        AND NOT EXISTS (
          SELECT 1
          FROM Module_Session_Participation_Log mspl
          WHERE Module_Id = @moduleId and mspl.batch_id = mpl.batch_id
            AND mspl.session_id = @sessionId
            AND mspl.user_id = mpl.user_id
        )
      )
    THEN 1 
    ELSE 0  
  END AS unMarkedUserPresent;
