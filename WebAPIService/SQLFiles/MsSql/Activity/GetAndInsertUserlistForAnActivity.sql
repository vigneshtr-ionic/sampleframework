CREATE TABLE #tmpUserIds  
(userId INT)

DECLARE @AccessedOn DATETIME;
DECLARE @StartTime DATETIME;
DECLARE @estimatedDuration INT;
DECLARE @metaData NVARCHAR(max) = '';
DECLARE @activityType INT;
DECLARE @isScorm BIT = 0;

    
SELECT @estimatedDuration = Estimated_Duration, @activityType = Activity_Type_ID from Activities where Activity_ID = @ActivityId;

IF @activityType = 9
BEGIN
    SET @isScorm = (select count(1) from Document_Activity_Pages where activity_Id = @activityID AND Page_Url like '%imsmanifest.xml')
    IF @isScorm = 1
        BEGIN
        SET @metaData = @scormMetaData
        END
END

SET @AccessedOn = GETUTCDATE();
SET @StartTime = DATEADD(SECOND, -@estimatedDuration, @AccessedOn)

INSERT INTO #tmpUserIds  
SELECT CAST(VALUE AS INT) FROM OPENJSON(@userIds)

select '['+ STRING_AGG(ma.user_Id, ',') +']' as userIdsList, 
m.module_Id as moduleId, m.skill_ID as skillId
from #tmpUserIds t 
join module_Audiences ma 
on t.userId = ma.User_Id
join  Modules m 
ON m.module_Id = ma.module_ID
join Module_Activities_Mapping maa
on maa.Module_Id = ma.module_ID
left join Learner_Activity_Completion lac 
on lac.activity_Id = @activityId AND lac.User_Id = ma.user_Id
where maa.Activity_Id = @activityId and lac.User_Id IS NULL
group by m.module_Id, m.skill_ID

INSERT INTO Learner_Activity_Analytics
(User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Updated_On, Is_Accessed_Online)
SELECT 
    userId, @activityId, @StartTime, @AccessedOn,
    CASE 
        when @activityType = 9 and @isScorm = 1
        then JSON_Modify(JSON_Modify(@metaData, '$.cmi.learner_id', u.User_Id), '$.cmi.learner_name',u.user_name)
        when @activityType = 9
        then '{"cmi": {"completion_status": "completed"}}'
        ELSE ''
    END, 
    @AccessedOn, 1
    FROM #tmpUserIds t 
    JOIN Users u
    ON t.userId = u.User_Id
    LEFT JOIN Learner_Activity_Completion lac 
    ON activity_Id = @activityId AND lac.User_Id = u.user_Id
    WHERE lac.User_Id IS NULL