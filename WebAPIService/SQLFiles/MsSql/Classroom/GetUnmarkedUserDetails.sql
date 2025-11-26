--DECLARE @sessionId INT = 24641,
--@batchId INT = 24072,
--@moduleId INT = 39348;
DECLARE @UNMARKED_STATUS INT = 2;

SELECT DISTINCT user_id
INTO #UnmarkedUsers
FROM (
    -- Users with unmarked attendance
    SELECT user_id
    FROM Module_Session_Participation_Log
    WHERE Module_Id = @moduleId 
	  AND session_id = @sessionId 
      AND batch_id = @batchId 
      AND attendance = @UNMARKED_STATUS

    UNION

    -- Users missing from the session log
    SELECT mpl.user_id
    FROM Module_Participation_Log mpl
    WHERE Module_Id = @moduleId AND mpl.batch_id = @batchId
      AND NOT EXISTS (
          SELECT 1
          FROM Module_Session_Participation_Log mspl
          WHERE mspl.batch_id = mpl.batch_id
            AND mspl.session_id = @sessionId
            AND mspl.user_id = mpl.user_id
      )
) AS combinedUsers;


select 
    ma.Module_ID AS moduleId,
    ma.User_Id AS userId,
    ma.Participation_Log AS participationLog
from Module_Audiences ma 
join #UnmarkedUsers umu on  ma.User_Id = umu.User_Id and ma.module_Id=@moduleId

DROP TABLE IF EXISTS #UnmarkedUsers;