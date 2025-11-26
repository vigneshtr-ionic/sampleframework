  
ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT  
  
AS  
  
BEGIN  
  
--DECLARE @userId INT = 17;  
--DECLARE  @sortColumn INT = 0  
--DECLARE @sortType BIT = 0  
--DECLARE @rowCount INT = 20  
--DECLARE @offSet INT = 0  
--DECLARE @totalModuleCount INT  = 0  
  
--IF OBJECT_ID('tempdb..#tblSPModules') IS NOT NULL  
--    DROP TABLE #tblSPModules  
--IF OBJECT_ID('tempdb..#tblLiveModules') IS NOT NULL  
--    DROP TABLE #tblLiveModules  
--IF OBJECT_ID('tempdb..#tblILTModules') IS NOT NULL  
--    DROP TABLE #tblILTModules  
--IF OBJECT_ID('tempdb..#tblMoocModules') IS NOT NULL  
--    DROP TABLE #tblMoocModules  
--IF OBJECT_ID('tempdb..#tblAccessibleModules') IS NOT NULL  
--DROP TABLE #tblAccessibleModules  
--IF OBJECT_ID('tempdb..#tblDefaultSorted') IS NOT NULL  
--DROP TABLE #tblDefaultSorted  
--IF OBJECT_ID('tempdb..#tblFinalResult') IS NOT NULL  
--DROP TABLE #tblFinalResult  
  
  
CREATE TABLE #tblAccessibleModules  
(  
 moduleId INT,  
 moduleType INT,  
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC  
 dueDate DATETIME,  
 lastAccessedOn DATETIME,  
 enrolledOn DATETIME  
);  
  
  
  
  
CREATE TABLE #tblSPModules  
(  
 moduleId INT,  
 moduleType INT,  
 modulePriority INT,  
 dueDate DATETIME,  
 lastAccessedOn DATETIME,  
 enrolledOn DATETIME  
);  
  
CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,  
 modulePriority INT,  
 dueDate DATETIME,  
 lastAccessedOn DATETIME,  
 enrolledOn DATETIME  
);  
  
CREATE TABLE #tblILTModules  
(  
 moduleId INT,  
 moduleType INT,  
 modulePriority INT,  
 dueDate DATETIME,  
 lastAccessedOn DATETIME,  
 enrolledOn DATETIME  
);  
  
CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT,  
 modulePriority INT,  
 dueDate DATETIME,  
 lastAccessedOn DATETIME,  
 enrolledOn DATETIME  
);  
  
  
  
Insert Into #tblSPModules  
  
Select ma.Module_Id,  
    m.Module_Type as moduleType,  
 3 as modulePriority,  
 ma.Completion_Due_Date AS dueDate,  
 CASE WHEN   
 EXISTS  
 (Select top 1 la.Start_Time from Learner_Activity_Analytics la  
 join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID  
 where mam.module_id = ma.Module_id order by la.Start_Time DESC)  
 THEN  
 (Select top 1 la.Start_Time from Learner_Activity_Analytics la  
 join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID  
 where mam.module_id = ma.Module_id order by la.Start_Time DESC)  
 ELSE  
 ma.Updated_On  
 END   
 AS lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 where m.Module_State IN (2,4) AND   
 ma.Is_Complete = 0 AND  
 m.Module_Type = 1 AND ma.User_Id = @userId AND    
 (  
 m.Module_Metadata IS NOT NULL OR m.Module_Metadata <> '' OR  
 ISJSON(m.Module_Metadata) = 0   
 OR   
      
    (  
    (m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> '' AND LEN(m.Module_Metadata) > 0)   
    AND   
    (  
    (  
    CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 1 AND   
    (   
     (CAST(JSON_VALUE(m.Module_Metadata,'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE())  
      OR   
      m.Module_Due_Date >= GETUTCDATE()  
    )  
     
  )  
  OR  
    (CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 0)  
  )  
  )  
 )  
  
Insert Into #tblLiveModules  
  
Select ma.Module_Id,  
 m.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (m.Module_Metadata IS NOT NULL AND LEN(m.Module_Metadata) > 0) AND  
  ISJSON(m.Module_Metadata) > 0 AND   
  (JSON_VALUE(m.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(m.Module_Metadata,'$.scheduledDate') IS NOT NULL)  
 )  
 THEN  
 TRY_PARSE(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 where m.Module_Type = 2 AND ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 m.Module_Metadata IS NOT NULL OR m.Module_Metadata <> '' OR  
 ISJSON(m.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(m.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(m.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1)  
  OR  
    (  
    ((m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> ''  
    AND LEN(m.Module_Metadata) > 0)   
    AND ISJSON(m.Module_Metadata) > 0)  
    AND TRY_PARSE(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND m.Module_State = 1  
    )  
   ))  
  
  
Insert Into #tblMoocModules  
  
Select ma.Module_Id,  
    m.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate,  
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 where m.Module_Type = 3 AND   
 ma.Is_Complete = 0 AND ma.User_Id = @userId  
  
  
Insert Into #tblILTModules  
  
 Select cmu.Module_Id,  
     m.Module_Type as moduleType,  
     1 as modulePriority,  
        mb.Batch_Start_Date as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from Classroom_Module_Users AS cmu  
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id  
  join Modules AS m on ma.Module_Id = m.Module_Id  
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id  
  where m.Module_State IN (2,4,3) AND  
  ma.Is_Complete = 0 AND  
     ma.User_Id = @userId AND  
     (  
    cmu.batchStatus != 3 OR  
      (  
       cmu.isSurveyAvailable = 1 AND   
       cmu.isSurveyAttended = 0 AND  
       cmu.Attendance_status = 'present'  
      )  
     )  
  
 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on  
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),  
 moduleId INT,  
 moduleType INT,  
 modulePriority INT,  
 dueDate DATETIME,  
 lastAccessedOn DATETIME,  
 enrolledOn DATETIME  
);  
  
  
  
IF @sortColumn = 0  
BEGIN  
CREATE TABLE #tblDefaultSorted  
(  
 moduleId INT,  
 moduleType INT,  
 modulePriority INT,  
 dueDate DATETIME,  
 lastAccessedOn DATETIME,  
 enrolledOn DATETIME  
);  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules  
  union  
  Select * from #tblLiveModules  
  union  
  Select * from #tblILTModules  
    
INSERT INTO #tblDefaultSorted  
 select * from #tblAccessibleModules Order By dueDate,modulePriority ASC    
INSERT INTO #tblDefaultSorted  
 Select * from #tblMoocModules Order by lastAccessedOn ASC  
  
SET @totalModuleCount = (Select Count(moduleId) from #tblDefaultSorted);  
IF @rowCount > 0  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblDefaultSorted order by (SELECT NULL)  ASC   
 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblDefaultSorted order by (SELECT NULL)  ASC   
END  
  
-- Sort by Due Date  
ELSE IF @sortColumn = 1  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules  
  union  
  Select * from #tblLiveModules  
  union  
  Select * from #tblILTModules  
  union  
  Select * from #tblMoocModules  
  
SET @totalModuleCount = (Select Count(moduleId) from #tblAccessibleModules);  
IF @rowCount > 0  
IF @sortType = 0  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
ELSE  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
Else  
IF @sortType = 0  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
ELSE  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
END  
  
-- Sort by Enrollment Date  
ELSE IF @sortColumn = 2  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules  
  union  
  Select * from #tblLiveModules  
  union  
  Select * from #tblILTModules  
  union  
  Select * from #tblMoocModules  
  
SET @totalModuleCount = (Select Count(moduleId) from #tblAccessibleModules);  
  
IF @rowCount > 0  
IF @sortType = 0  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
ELSE  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
else  
IF @sortType = 0  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
ELSE  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
END  
  
-- Sort by Last accessed on  
ELSE IF @sortColumn = 3  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules  
  union  
  Select * from #tblLiveModules  
  union  
  Select * from #tblILTModules  
  union  
  Select * from #tblMoocModules  
IF @rowCount > 0  
IF @sortType = 0  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
ELSE  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
Else  
IF @sortType = 0  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
ELSE  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
END  
  
select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,  
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 Prerequesite_Module_Id as PrerequesiteModuleId,  
 Module_Id as ModuleId  
 from Module_Prerequisites where Module_Id = moduleId   
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult ORDER BY Id  
  
END  
  
GO