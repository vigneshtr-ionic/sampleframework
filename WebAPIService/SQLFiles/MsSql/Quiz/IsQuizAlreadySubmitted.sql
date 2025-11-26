DECLARE @groupId Nvarchar(max);
DECLARE @moduleId int;

SELECT TOP 1 @moduleId = Module_Id 
FROM Module_Activities_Mapping
WHERE Activity_Id = @activityId;

SELECT @groupId = JSON_VALUE(Mapping_Meta_Data, '$.groupId')
FROM Module_Activities_Mapping
WHERE module_Id = @moduleId AND Activity_ID = @activityId;

DROP TABLE IF EXISTS #TempActivityIDs
CREATE TABLE #TempActivityIDs
(
    Activity_ID INT
);

INSERT INTO #TempActivityIDs (Activity_ID)
SELECT Activity_ID 
FROM Module_Activities_Mapping 
WHERE module_Id = @moduleId AND JSON_VALUE(Mapping_Meta_Data, '$.groupId') = @groupId
AND Activity_ID != @activityId;


select top 1 quiz_id from Quiz_Participants qp join #TempActivityIDs ta 
   on qp.Quiz_ID = ta.Activity_ID where Participant_User_Id = @userId
     and Participant_Status IN ( SELECT value FROM string_split(@participantStatus, ',') )