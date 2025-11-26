CREATE TABLE #tempItemTbl(participationLog nvarchar(max), userId int, moduleId int)
INSERT INTO
    #tempItemTbl(participationLog, userId, moduleId)                            
SELECT
    participationLog,
    userId,
    moduleId
FROM
    openjson(@updatejson) WITH (
        participationLog nvarchar(max) '$.participationLog',
        userId int '$.userId',
        moduleId int '$.moduleId'
    )
UPDATE
    ModuleAudiences
SET
    ModuleAudiences.Participation_Log = temp.participationLog,
    ModuleAudiences.Updated_On = GETUTCDATE()
FROM
    Module_Audiences ModuleAudiences
    INNER JOIN #tempItemTbl temp
    ON ModuleAudiences.User_Id = temp.userId
    AND ModuleAudiences.Module_ID = temp.moduleId