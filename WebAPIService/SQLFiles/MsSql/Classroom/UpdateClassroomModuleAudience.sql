CREATE TABLE #tempItemTbl(isCompleted bit, completionPercentage float, audienceMeta nvarchar(max), participationLog nvarchar(max),completedOn datetime,startedOn datetime,userId int, moduleId int)
INSERT INTO
    #tempItemTbl(isCompleted, completionPercentage, audienceMeta, participationLog, completedOn, startedOn, userId, moduleId)                            
SELECT
    CAST(isCompleted AS BIT),
    completionPercentage,
    audienceMeta,
    participationLog,
    CAST(completedOn AS datetime),
    CAST(startedOn AS datetime),
    userId,
    moduleId
FROM
    openjson(@updatejson) WITH (
        isCompleted bit '$.isCompleted',
        completionPercentage float '$.completionPercentage',
        audienceMeta nvarchar(max) '$.audienceMeta',
        participationLog nvarchar(max) '$.participationLog',
        completedOn datetime2 '$.completedOn',
        startedOn datetime2 '$.startedOn',
        userId int '$.userId',
        moduleId int '$.moduleId'
    )
UPDATE
    ModuleAudiences
SET
    ModuleAudiences.Is_Complete = temp.isCompleted,
    ModuleAudiences.Completion_Percentage = temp.completionPercentage,
    ModuleAudiences.Audience_Metadata = temp.audienceMeta,
    ModuleAudiences.Participation_Log = temp.participationLog,
    ModuleAudiences.Completed_On = temp.completedOn,
    ModuleAudiences.Started_on = temp.startedOn,
    ModuleAudiences.Updated_On = GETUTCDATE()
FROM
    Module_Audiences ModuleAudiences
    INNER JOIN #tempItemTbl temp
    ON ModuleAudiences.User_Id = temp.userId
    AND ModuleAudiences.Module_ID = temp.moduleId