Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.selfRechargeAllowed',CAST(0 AS BIT)) where Setting_Id = 46
GO


IF NOT EXISTS (SELECT name FROM sysindexes WHERE name = 'NclIndx_Leaderboard_Is_Opted_Out_User_Id')
BEGIN
	CREATE NONCLUSTERED INDEX [NclIndx_Leaderboard_Is_Opted_Out_User_Id] ON [dbo].[Leaderboard]
	(
		[Is_Opted_Out] ASC,
		[User_Id] ASC
	)
END

IF NOT EXISTS (SELECT name FROM sysindexes WHERE name = 'NonCl_Index_Leaderboard_Monthly_Summary_User_Id_Year_Month')
BEGIN
	CREATE NONCLUSTERED INDEX [NonCl_Index_Leaderboard_Monthly_Summary_User_Id_Year_Month] ON [dbo].[Leaderboard_Monthly_Summary]
	(
		[User_Id] ASC,
		[Year] ASC,
		[Month] ASC
	)
	INCLUDE ([Points_Earned])
END

IF NOT EXISTS (SELECT name FROM sysindexes WHERE name = 'NclIndx_Users_User_Status_User_Id')
BEGIN
	CREATE NONCLUSTERED INDEX [NclIndx_Users_User_Status_User_Id] ON [dbo].[Users]
	(
		[User_Status] ASC,
		[User_Id] ASC
	)
END

GO


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules  
--DROP TABLE IF EXISTS #tblLiveModules  
--DROP TABLE IF EXISTS #tblILTModules  
--DROP TABLE IF EXISTS #tblMoocModules  
--DROP TABLE IF EXISTS #tblAccessibleModules  
--DROP TABLE IF EXISTS #tblDefaultSorted  
--DROP TABLE IF EXISTS #tblFinalResult 
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds
  
  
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
 
CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.
insert into #FilteredSkillIds
select Skill_Id from Skills 
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)


  
Insert Into #tblSPModules  
  
Select ma.Module_Id,  
    m.Module_Type as moduleType,  
 3 as modulePriority,  
 ma.Completion_Due_Date AS dueDate,  
 CASE WHEN   
 EXISTS  
 (Select top 1 la.Start_Time from Learner_Activity_Analytics la  
 join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID  
 where mam.module_id = ma.Module_id AND la.User_Id = ma.User_Id)  
 THEN  
 (Select top 1 la.Start_Time from Learner_Activity_Analytics la  
 join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID  
 where mam.module_id = ma.Module_id  AND la.User_Id = ma.User_Id order by la.Start_Time DESC)  
 ELSE  
 ma.Updated_On  
 END   
 AS lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from Module_Audiences AS ma  
 join Modules AS m on ma.Module_Id = m.Module_Id  
 join #FilteredSkillIds on m.Skill_Id = #FilteredSkillIds.Skill_Id
 where m.Module_State IN (2,4) AND   
 ma.Is_Complete = 0 AND  
 m.Module_Type = 1 AND ma.User_Id = @userId AND    
 (  
 m.Module_Metadata IS NULL OR m.Module_Metadata = '' OR  
 ISJSON(m.Module_Metadata) = 0   
 OR   
      
    (  
    (m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> '' AND LEN(m.Module_Metadata) > 0)   
    AND   
    (  
    (  
    CAST(JSON_VALUE(ISNULL(NULLIF(m.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND   
    (   
     (CAST(JSON_VALUE(ISNULL(NULLIF(m.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE())  
      OR   
      m.Module_Due_Date >= GETUTCDATE()  
    )  
     
  )  
  OR  
    (
		JSON_VALUE(ISNULL(NULLIF(m.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
		OR
		CAST(JSON_VALUE(ISNULL(NULLIF(m.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
	)  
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
 join #FilteredSkillIds on m.Skill_Id = #FilteredSkillIds.Skill_Id
 where m.Module_Type = 2 AND ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 m.Module_Metadata IS NULL OR m.Module_Metadata = '' OR  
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
 join #FilteredSkillIds on m.Skill_Id = #FilteredSkillIds.Skill_Id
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
  join #FilteredSkillIds on m.Skill_Id = #FilteredSkillIds.Skill_Id
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id  
  where m.Module_State IN (2,4,3) AND  
  ma.Is_Complete = 0 AND  
     ma.User_Id = @userId AND  
     (  
	 -- Draft and Completed
    (cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR  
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

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,  
 modulePriority INT,  
 dueDate DATETIME,  
 lastAccessedOn DATETIME,  
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);  

DECLARE @currentDateTime DATETIME;

SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());

PRINT @currentDateTime	
--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection varchar(1000),
FilterName varchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN

--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection

--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;

--Module Providers for selfpaced modules

SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;
	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;

--Due Date Section

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END


--Enrolled Section

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END


SET @tmpCount=0;
--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module types
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from #allModulesToFilter as m inner join Modules as mod on mod.Module_ID=m.moduleId 
														inner join Skills as s on mod.Skill_ID=s.Skill_ID
														AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	

IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END
IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
	
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter); 
--
  
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By dueDate,modulePriority ASC   

INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn ASC ;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
END  

ELSE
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

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	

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
 Allow_Self_Enrollment as allowSelfEnrollment,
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

SELECT * FROM #applicableFilters;

END    
  
GO



CREATE OR ALTER   PROCEDURE [dbo].[GetApplicableFiltersForBuzz]
	@userId INT,
	@programId INT,
	@buzzPostType INT,
	@contextIds NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1


AS
BEGIN


declare @inludeAllShareTypes BIT = 0;

IF(@shareType IS NULL)
 SET @inludeAllShareTypes = 1;

DECLARE @tblContextIdsCount INT = 0;
DECLARE @tblContextIds table(Context_Id int);
if (@contextIds IS NOT NULL and LEN(@contextIds) > 0)
BEGIN
	insert into @tblContextIds SELECT Item FROM UTIL_SplitString(@contextIds,',');
	select @tblContextIdsCount = COUNT(*) FROM @tblContextIds;
END

	
CREATE TABLE #tblProgramIds
(
Program_Id INT
)


CREATE TABLE #tblBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblSkillBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblDirectProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblTeamBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblOpenBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDirectBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDraftPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblFilterSkills
(
skillId int,
skillName NVARCHAR(500),
buzzCount int
)

CREATE TABLE #tblFilterTeams
(
teamId int,
teamName NVARCHAR(500),
buzzCount int
)

CREATE TABLE #tbldateFilters
(
	FilterSection int,
	FilterValueId  int,
	FilterCount int
)

CREATE TABLE #tblrelevanceFilters
(
	FilterSection int,
	FilterValueId  int,
	FilterCount int
)


IF @programId IS NOT NULL
	insert into #tblProgramIds
	select @programId as Program_Id;
ELSE
	insert into #tblProgramIds
	select  DISTINCT Program_Id from Skill_Users_Mapping
	inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
	where User_Id = @userId;


IF @inludeAllShareTypes = 1 OR @shareType = 1
BEGIN
Insert into #tblProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
(
	select top 1 Program_Name from Programs where Program_Id = BuzzPosts.Buzz_Context_Id
)  as contextName
from BuzzPosts
where BuzzPost_Share_Type = 1 and 
(
	(@tblContextIdsCount = 0 AND Buzz_Context_Id in (select Program_Id from #tblProgramIds)) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType
END

/* Skill Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 3
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Skill_Name as contextName
from BuzzPosts
inner join Skill_Users_Mapping on BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID and BuzzPost_Share_Type = 3
inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
where BuzzPost_Share_Type = 3 and Skill_Users_Mapping.User_Id = @userId and  
(
	(@tblContextIdsCount = 0) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType
END

/* Direct Posts to specific Users inside a program */
IF @inludeAllShareTypes = 1 OR @shareType = 2 OR @shareType = 1 /* Checking shareType 1 here inorder to list buzz under the program*/
BEGIN
Insert into #tblDirectProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 2 and (BuzzPost_Audience.User_Id = @userId or
BuzzPosts.Created_By = @userId)
and (BuzzPost_Type != 1 or Buzz_Context_Id in (select Program_Id from #tblProgramIds))
and Status = 2 and BuzzPost_Type = @buzzPostType
END


/* Team Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 4
BEGIN
Insert into #tblTeamBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Team_Name as contextName
from BuzzPosts
inner join Team_Members on BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id and BuzzPost_Share_Type = 4
inner join Teams on Team_Members.Team_Id = Teams.Team_Id
where BuzzPost_Share_Type =  4 and 
(
	@tblContextIdsCount = 0
	OR 
	Teams.Team_Id IN (SELECT Context_Id from @tblContextIds)
)
and Member_Id = @userId and Member_Status = 2 
and Status = 2 and BuzzPost_Type = @buzzPostType
END
/* Open to all system users - Type BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 5
BEGIN
Insert into #tblOpenBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where BuzzPost_Share_Type = 5 
and Status = 2 and BuzzPost_Type = @buzzPostType
END
/* Specific system Users - BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 6
BEGIN
Insert into #tblOpenBuzzPosts 

select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 6 and (BuzzPost_Audience.User_Id = @userId or
(BuzzPosts.Created_By = @userId and BuzzPost_MetaData not like '%journey%'))
and Status = 2 and BuzzPost_Type = @buzzPostType
END

/* Draft Buzz created by the current user */
IF @isDraftIncluded = 1
BEGIN
Insert into #tblDraftPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where (@inludeAllShareTypes = 1 OR BuzzPosts.BuzzPost_Share_Type = @shareType)  AND
(
	@tblContextIdsCount = 0 
	OR 
	(BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds))
)
AND BuzzPosts.Created_By = @userId and Status = 1
END
/* Results Table */
BEGIN
INSERT INTO #tblBuzzPosts
  Select * from #tblProgramBuzzPosts
union
  Select * from #tblSkillBuzzPosts
union
  Select * from #tblDirectBuzzPosts
union 
  Select * from #tblDirectProgramBuzzPosts
union
  Select * from #tblTeamBuzzPosts
union 
  Select * from #tblOpenBuzzPosts
union
  Select * from #tblDraftPosts
END



INSERT INTO #tblFilterSkills
SELECT DISTINCT skillId,skillName, count(1) as buzzCount from
(
SELECT
contextId as skillId,contextName as skillName  from #tblSkillBuzzPosts 
)as tfs where tfs.skillId ! = 0 GROUP BY tfs.skillId,tfs.skillName;

INSERT INTO #tblFilterTeams
SELECT DISTINCT teamId,teamName, count(1) as buzzCount from
(
SELECT
contextId as teamId,contextName as teamName  from #tblTeamBuzzPosts 
)as tfs where tfs.teamId ! = 0 GROUP BY tfs.teamId,tfs.teamName;

INSERT INTO #tbldateFilters
SELECT DISTINCT FilterSection,FilterValueId,COUNT(buzzId) as FilterCount FROM 
	(
	SELECT 
	100 as FilterSection,
	(
		CASE
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)= 0	 THEN 2		 -- Today
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)=1	 THEN 1		-- Yesterday
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=7	 THEN 4		-- Last 7 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=30  THEN 5		-- Last 30 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=90  THEN 6		-- Last 90 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=180 THEN 7		-- Last 180 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=365 THEN 8 	-- Last 365 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)>365	 THEN 9 ELSE 0 -- Before 365 days
		END
		
	) AS FilterValueId,
	BuzzPost_Id as buzzId
	FROM #tblBuzzPosts)AS A WHERE FilterValueId!=0  GROUP BY A.FilterSection,A.FilterValueId;

	INSERT INTO #tblrelevanceFilters
SELECT DISTINCT FilterSection,FilterValueId,COUNT(buzzId) as FilterCount FROM 
	(
	SELECT 
	101 as FilterSection,
	(
		CASE
			WHEN Created_By = @userId AND Status = 2 THEN 1		 -- My posts (not drafts)
			WHEN Created_By != @userId	 THEN 2		-- Other's posts
		END
		
	) AS FilterValueId,
	BuzzPost_Id as buzzId
	FROM #tblBuzzPosts)AS A WHERE FilterValueId!=0  GROUP BY A.FilterSection,A.FilterValueId
  UNION 
  SELECT DISTINCT FilterSection,FilterValueId,COUNT(buzzId) as FilterCount FROM 
	(
	SELECT 
	DISTINCT bv.BuzzPost_Id as buzzId,
	101 as FilterSection,
	3 AS FilterValueId
	FROM #tblBuzzPosts
	JOIN BuzzPost_Comments bc on #tblBuzzPosts.BuzzPost_Id = bc.BuzzPost_Id
	JOIN BuzzPost_Views bv on bc.View_Id = bv.View_Id
	WHERE bv.User_Id = @userId)AS A WHERE FilterValueId!=0  GROUP BY A.FilterSection,A.FilterValueId;

select(
	select 
	*
	from #tblFilterSkills
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as SkillsJson,
(
	select
	*
	from #tblFilterTeams 
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as TeamsJson,
(
	select *
	from #tbldateFilters
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as DateFiltersJson,
(
	select * from #tblrelevanceFilters
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as RelevanceFiltersJson

END 
GO


CREATE OR ALTER PROCEDURE [dbo].[GetBuzzPostsForCorp]
	@userId INT,
	@programId INT,
	@latestBuzzId INT,
	@buzzPostType INT,
	@offset INT,
	@rowCount INT,
	@totalBuzzCount INT = 0 OUTPUT,
	@returnData BIT = 1,
	@contextIds NVARCHAR(MAX),
	@relevanceFilters NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1,
	@sortType INT = 0,
	@dateFilterType INT = 0,
	@searchText NVARCHAR(MAX)

AS
BEGIN

--IF((@contextIds IS NOT NULL AND @contextIds != '') AND (ISNULL(@shareType,0) = 0))
 --THROW 50001,'Share type cannot be 0, when context IDs are passed',1

declare @inludeAllShareTypes BIT = 0;
DECLARE @Query AS NVARCHAR(MAX);
DECLARE @OrderByQuery AS NVARCHAR(MAX);
DECLARE @OrdeByType AS NVARCHAR(100);
DECLARE @DateFilterQuery AS NVARCHAR(MAX);
DECLARE @RelevanceQuery AS NVARCHAR(MAX);
DECLARE @CommentedQuery AS NVARCHAR(MAX) = '';
DECLARE @searchQuery AS NVARCHAR(MAX);
DECLARE @getAllPosts BIT = 0;

IF(@shareType IS NULL)
 SET @inludeAllShareTypes = 1;

IF(@relevanceFilters IS NULL OR LEN(@relevanceFilters) = 0)
 SET @getAllPosts = 1;

DECLARE @tblContextIdsCount INT = 0;
DECLARE @tblContextIds table(Context_Id int);
DECLARE @tblRelevanceIds table(Relevance_Id int);
if (@contextIds IS NOT NULL and LEN(@contextIds) > 0)
BEGIN
	insert into @tblContextIds SELECT Item FROM UTIL_SplitString(@contextIds,',');
	select @tblContextIdsCount = COUNT(*) FROM @tblContextIds;
END

if (@relevanceFilters IS NOT NULL and LEN(@relevanceFilters) > 0)
BEGIN
	insert into @tblRelevanceIds SELECT Item FROM UTIL_SplitString(@relevanceFilters,',');
END

DECLARE @canIncludeMyPosts BIT = 0;
DECLARE @canIncludeOtherPosts BIT = 0;
DECLARE @canIncludeCommentedPosts BIT = 0;

IF EXISTS(Select top 1 * from @tblRelevanceIds where Relevance_Id = 1)
BEGIN
SET @canIncludeMyPosts = 1;
End

IF EXISTS(Select top 1 * from @tblRelevanceIds where Relevance_Id = 2)
 BEGIN
SET @canIncludeOtherPosts = 1;
END

IF EXISTS(Select top 1 * from @tblRelevanceIds where Relevance_Id = 3)
BEGIN 
SET @canIncludeCommentedPosts = 1;
END


IF(@canIncludeMyPosts = 1 AND @canIncludeOtherPosts = 1)
BEGIN
SET @getAllPosts = 1;
END

IF OBJECT_ID('tempdb..#tblProgramIds') IS NOT NULL
    DROP TABLE #tblProgramIds

IF OBJECT_ID('tempdb..#tblBuzzPosts') IS NOT NULL
    DROP TABLE #tblBuzzPosts

	
CREATE TABLE #tblProgramIds
(
Program_Id INT
)

CREATE TABLE #tblBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblSkillBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblDirectProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblTeamBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblOpenBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDirectBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDraftPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblRelevancePosts
(
 BuzzPost_Id INT
)

CREATE TABLE #tmpBuzzPostss
(
uniqueId int IDENTITY(1,1) PRIMARY KEY ,
buzzPostId int not null,
buzzPostContent nvarchar(max) not null,
buzzPostContextId int not null,
buzzPostShareType int not null,
buzzPostContextType int not null,
buzzPostType int not null,
buzzPostMetaData nvarchar(max) not null,
createdOn datetime not null,
updatedOn datetime not null,
createdBy int not null,
status int not null,
viewCount int not null,
audioReplyCount int not null,
videoReplyCount int not null,
textReplyCount int not null,
attachmentsJson nvarchar(max),
isUnRead BIT not null,
authorName nvarchar(200),
authorProfileImage nvarchar(500),
commentedText nvarchar(max),
contextName nvarchar(200),
businessRoleName nvarchar(200)	
);

CREATE TABLE #tmpUniqueBuzzPostIds
(
	buzzPostId int not null,
)


IF @programId IS NOT NULL
	insert into #tblProgramIds
	select @programId as Program_Id;
ELSE
	insert into #tblProgramIds
	select  DISTINCT Program_Id from Skill_Users_Mapping
	inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
	where User_Id = @userId;


--insert into #tblBuzzPosts

/* Program Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 1
BEGIN
Insert into #tblProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
(
	select top 1 Program_Name from Programs where Program_Id = BuzzPosts.Buzz_Context_Id
)  as contextName
from BuzzPosts
where BuzzPost_Share_Type = 1 and 
(
	(@tblContextIdsCount = 0 AND Buzz_Context_Id in (select Program_Id from #tblProgramIds)) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Skill Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 3
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Skill_Name as contextName
from BuzzPosts
inner join Skill_Users_Mapping on BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID and BuzzPost_Share_Type = 3
inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
where BuzzPost_Share_Type = 3 and Skill_Users_Mapping.User_Id = @userId and  
(
	(@tblContextIdsCount = 0) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Direct Posts to specific Users inside a program */
IF @inludeAllShareTypes = 1 OR @shareType = 2 OR @shareType = 1 /* Checking shareType 1 here inorder to list buzz under the program*/
BEGIN
Insert into #tblDirectProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,	
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 2 and (BuzzPost_Audience.User_Id = @userId or
BuzzPosts.Created_By = @userId)
and (BuzzPost_Type != 1 or Buzz_Context_Id in (select Program_Id from #tblProgramIds))
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Team Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 4
BEGIN
Insert into #tblTeamBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Team_Name as contextName
from BuzzPosts
inner join Team_Members on BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id and BuzzPost_Share_Type = 4
inner join Teams on Team_Members.Team_Id = Teams.Team_Id
where BuzzPost_Share_Type =  4 and 
(
	@tblContextIdsCount = 0
	OR 
	Teams.Team_Id IN (SELECT Context_Id from @tblContextIds)
)
and Member_Id = @userId and Member_Status = 2 
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Open to all system users - Type BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 5
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where BuzzPost_Share_Type = 5 
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Specific system Users - BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 6
BEGIN
Insert into #tblSkillBuzzPosts 

select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 6 and (BuzzPost_Audience.User_Id = @userId or
(BuzzPosts.Created_By = @userId and BuzzPost_MetaData not like '%journey%'))
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END

/* Draft Buzz created by the current user */
IF @isDraftIncluded = 1
BEGIN
Insert into #tblDraftPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where (@inludeAllShareTypes = 1 OR BuzzPosts.BuzzPost_Share_Type = @shareType)  AND
(
	@tblContextIdsCount = 0 
	OR 
	(BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds))
)
AND BuzzPosts.Created_By = @userId and Status = 1 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Results Table */
BEGIN
INSERT INTO #tblBuzzPosts
  Select * from #tblProgramBuzzPosts
union
  Select * from #tblSkillBuzzPosts
union
  Select * from #tblDirectBuzzPosts
union 
  Select * from #tblDirectProgramBuzzPosts
union
  Select * from #tblTeamBuzzPosts
union 
  Select * from #tblOpenBuzzPosts
union
  Select * from #tblDraftPosts
END


SET @totalBuzzCount = (select COUNT(1) from #tblBuzzPosts)
SET @OrdeByType = case when @sortType%2 = 0 then 'asc' else 'desc' end;

SET @OrderByQuery = 
					(Case 
						when @sortType < 2 then 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc'
						when @sortType < 4 then 'order by BuzzPosts.Updated_On '+@OrdeByType
						when @sortType < 6 then 'order by BuzzPosts.Created_On '+@OrdeByType
						when @sortType < 8 then 'order by BuzzPosts.View_Count '+@OrdeByType
						when @sortType < 10 then 'order by BuzzPosts.Text_Reply_Count '+@OrdeByType
					else '' end);
SET @DateFilterQuery = 
						(case 
						when @dateFilterType = 2 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0'  -- Today
						when @dateFilterType = 1 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' -- Yesterday
						when @dateFilterType = 4 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' -- Last 7 days
						when @dateFilterType = 5 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' -- Last 30 days
						when @dateFilterType = 6 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' -- Last 90 days
						when @dateFilterType = 7 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' -- Last 180 days
						when @dateFilterType = 8 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' -- Last 365 days
						when @dateFilterType = 9 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' -- Before 365 days
						else '' end);

IF(@canIncludeCommentedPosts = 1 AND @getAllPosts != 1)
BEGIN
  INSERT INTO #tblRelevancePosts 
  Select DISTINCT BuzzPost_Comments.BuzzPost_Id from BuzzPost_Comments
	join BuzzPost_Views on BuzzPost_Comments.View_Id = BuzzPost_Views.View_Id
	where BuzzPost_Views.User_Id = @userId
END

IF(@canIncludeMyPosts = 1 AND @getAllPosts != 1)
BEGIN
INSERT INTO  #tblRelevancePosts 
Select BuzzPost_Id from #tblBuzzPosts where Created_By = @userId AND Status = 2 -- Shoud not include Drafts
END

IF(@canIncludeOtherPosts = 1 AND @getAllPosts != 1)
BEGIN
INSERT INTO #tblRelevancePosts 
Select BuzzPost_Id from #tblBuzzPosts where Created_By != @userId
END

IF((@searchText IS NULL OR @searchText = ''))
SET @searchQuery = '';
ELSE IF((@DateFilterQuery IS NOT NULL AND @DateFilterQuery != ''))
SET @searchQuery = ' and BuzzPosts.BuzzPost_Content LIKE ''%'+@searchText+'%'' '
ELSE 
SET @searchQuery = ' where BuzzPosts.BuzzPost_Content LIKE ''%'+@searchText+'%'' '

IF(@getAllPosts != 1)
BEGIN
 SET @CommentedQuery = ' INNER JOIN #tblRelevancePosts ON BuzzPosts.BuzzPost_Id = #tblRelevancePosts.BuzzPost_Id '
END

SET @Query = 
'
INSERT INTO #tmpBuzzPostss
select 
BuzzPosts.BuzzPost_Id as buzzPostId,
BuzzPost_Content as buzzPostContent,
Buzz_Context_Id as buzzPostContextId,
BuzzPost_Share_Type as buzzPostShareType,
Buzz_Context_Type as buzzPostContextType,
BuzzPost_Type as buzzPostType,
BuzzPost_MetaData as buzzPostMetaData,
BuzzPosts.Created_On createdOn,
BuzzPosts.Updated_On as updatedOn,
BuzzPosts.Created_By as createdBy,
BuzzPosts.Status as status,
View_Count as viewCount,
Audio_Reply_Count as audioReplyCount,
Video_Reply_Count as videoReplyCount,
Text_Reply_Count as textReplyCount,
( 
	select 
	BuzzPost_Id as buzzPostId,
	Attachment_Id as attachmentId,
	Attachment_MetaData as attachmentMetaData,
	File_Extn as fileExtension,
	Orginal_File_Url as fileUrl,
	Is_Downloadable as isDownloadable
	from BuzzPost_Attachments
	where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	FOR JSON PATH
) as attachmentsJson,
cast((

	 case when BuzzPosts.Created_By = '+cast(@userId as varchar(20))+' 
	 AND 
	(
		(
			not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = '+cast(@userId as varchar(20))+' 
			) 
			and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
		) 
		OR 
		(
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = '+cast(@userId as varchar(20))+'  order by Viewed_On desc)
			<
			-- Latest comment posted by other users
			(select top 1 buzzcomment.Commented_On from BuzzPost_Comments buzzcomment JOIN BuzzPost_Views buzzView on 
			buzzcomment.View_Id = buzzView.View_Id  where buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id AND
			buzzView.User_Id != '+cast(@userId as varchar(20))+'  order by buzzcomment.Commented_On desc)
		)
	)
	then 1
	
	
	when Buzzposts.Created_By != '+cast(@userId as varchar(20))+' 
	AND 

	not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = '+cast(@userId as varchar(20))+' 
	)	
	then 1

	else 0

	end
) as bit) as isUnRead,
(First_Name + '+' '+' + Last_Name) as authorName,
Profile_Pic as authorProfileImage,
null as commentedText,
contextName,
(
	select Role_Name from Business_Roles
	where Role_Id in
	(
		select Role_Id from User_Business_Role_Mapping where User_Id = Users.User_Id
	)
) as businessRoleName
from #tblBuzzPosts
inner join BuzzPosts  on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
inner join Users on BuzzPosts.Created_By = Users.User_Id
'+@CommentedQuery+' '+@DateFilterQuery+@searchQuery+ ' '+@OrderByQuery+' OFFSET '+cast(@offset as varchar(20))+
' ROWS FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY'

IF ( @returnData = 1)
BEGIN
EXEC (@Query);
END

INSERT INTO #tmpUniqueBuzzPostIds
Select DISTINCT buzzPostId from #tmpBuzzPostss

Select
#tmpBuzzPostss.buzzPostId,
buzzPostContent,
buzzPostContextId,
buzzPostShareType,
buzzPostContextType,
buzzPostType,
buzzPostMetaData,
createdOn,
updatedOn,
createdBy,
status,
viewCount,
audioReplyCount,
videoReplyCount,
textReplyCount,
attachmentsJson,
isUnRead,
authorName,
authorProfileImage,
(case when isUnRead = 1
then 
(select top(1)  us.First_Name + ' ' + us.Last_Name as fullName,

			(	
				case when bc.Reply_To_Comment_Id != 0

				then 0 

				else 1 

				end

			) as commentType, --0 For Replied and 1 for Commented

			bc.Commented_On as commentedOn

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
	FOR JSON PATH )
else null end ) as commentedText,
contextName,
businessRoleName	
from #tmpBuzzPostss
INNER JOIN #tmpUniqueBuzzPostIds on #tmpBuzzPostss.buzzPostId = #tmpUniqueBuzzPostIds.buzzPostId
order by uniqueId


END
GO



CREATE OR ALTER PROCEDURE [dbo].[GetCompletionRatioByModuleTypes]

@adminUserId INT,
@udfFilterJson NVARCHAR(MAX) = null,
@managerId INT = null,
@managerTypeId INT = null,
@fetchNestedReportees BIT = null,
@userId INT = null, 
@programId INT = null,
@skillId INT = null,
@moduleId INT = null,
@moduleIds VARCHAR(MAX) = null,
@moduleType INT = null,
@partnerId INT = null,
@firstName NVARCHAR(100) = null, 
@lastName NVARCHAR(100) = null,
@userName NVARCHAR(150) = null,
@email NVARCHAR(150) = null,
@userContexts NVARCHAR(50) = null,
@userStatus INT = null,
@isComplete INT = null,
@inProgress INT = null,
@notStarted INT = null,
@moduleFromDate DATETIME = null,
@moduleToDate DATETIME = null,
@fromTimePeriod DATETIME = null,
@toTimePeriod DATETIME = null

AS

BEGIN

--DROP TABLE IF EXISTS #tblModuleTypes
--DROP TABLE IF EXISTS #tblModuleCounts
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds

DECLARE @Query NVARCHAR(MAX)

CREATE TABLE #tblModuleTypes
(
Module_Id INT,
Module_Type_Name NVARCHAR(300),
Module_Type INT,
Partner_Id INT
)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblModuleCounts
(
Module_Id INT,
NotStartedCount INT,
InProgressCount INT,
CompletedCount INT,
InProgressWeightedAverage DECIMAL(38,17),
CompletedWeightedAverage DECIMAL(38,17)
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds

insert into #tblModuleTypes
select 
Module_Id,
(
	case when Partner_Name is not null then Partner_Name	 
	when Module_Type != 3 then Type_Name 
	else 
	(
		SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
		(
			SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
		)
	)
	end
)
as Module_Type_Name,
Module_Type,
(
	case when Partner_Id is not null then Partner_Id
	when Module_Type != 3 then null 
	else
	(
		SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
		(
			SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
		)
	)
	end
)
as [Partner_Id]
from Modules
inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
where
(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))

SET @Query = N'
insert into #tblModuleCounts
select
Module_Audiences.Module_Id,
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage <= 0) then 1 else 0 end
) as NotStarted,
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then 1 else 0 end
) as InProgress,
SUM
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then 1 else 0 end
) as Completed,
AVG
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then Completion_Percentage else null end
) 
*
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then 1 else 0 end
)
as InProgressWeightedAverage,
AVG
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then Completion_Percentage else null end
) 
*
SUM
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then 1 else 0 end
)
as CompletedWeightedAverage
from
Module_Audiences 
inner join #tblFilteredUserIds on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
inner join #tblFilteredModuleIds on Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
'
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end
+
	case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
	TRIM
	('and ' FROM
		' where '
		+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
		+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
		+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
		+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
		+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
		+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
		(
			(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
			or 
			(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
			or 
			(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		) 
		and ','')
		+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
		(
			Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			or 
			Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
			or 
			Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		) 
		and ','')
		+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
		(
			Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			or 
			Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			or 
			Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		) and ','')
	)
	else
	''
	end
+

'
group by Module_Audiences.Module_Id
'

EXEC(@Query)

select 
Module_Type as ModuleType,
Partner_Id as MoocPartnerId,
case when Partner_Id is not null then Module_Type_Name else null end as MoocCourseProviderName,
COUNT(DISTINCT #tblModuleTypes.Module_Id) as ModuleCount,
COUNT(DISTINCT #tblModuleCounts.Module_Id) as EnrolledModuleCount,
SUM
(
	NotStartedCount
) as NotStartedUserCount,
SUM
(
	InProgressCount
) as InProgressUserCount,
SUM
(
	CompletedCount
) as CompletedUserCount,
0 as NotStartedWeightedAverage,
SUM
(
InProgressWeightedAverage
)
/ISNULL(NULLIF(SUM(InProgressCount),0),1) as InProgressWeightedAverage,
SUM
(
CompletedWeightedAverage
)
/ISNULL(NULLIF(SUM(CompletedCount),0),1) as CompletedWeightedAverage
from #tblModuleTypes
left join #tblModuleCounts on #tblModuleTypes.Module_Id = #tblModuleCounts.Module_Id
group by Module_Type,Module_Type_Name,Partner_Id
order by Module_Type,Partner_Id

END

GO



CREATE OR ALTER PROCEDURE [dbo].[GetCompletionRatioByPrograms]
	@adminUserId INT = null,
	@udfFilterJson NVARCHAR(MAX) = null,
	@managerId INT = null,
	@managerTypeId INT = null,
	@fetchNestedReportees BIT = null,
	@userId INT = null,
	@moduleFromDate DATETIME = null,
	@moduleToDate DATETIME = null,
	@programId INT = null,
	@skillId INT = null,
	@moduleType INT = null,
	@partnerId INT = null,
	@isComplete INT = null,
	@inProgress INT = null,
	@notStarted INT = null,
	@moduleId INT = null,
	@moduleIds VARCHAR(MAX) = null,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@userContexts NVARCHAR(50) = null,
	@userStatus INT  = null,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null
AS
BEGIN
	
	
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds


DECLARE @Query AS NVARCHAR(MAX)

DECLARE @fieldType NVARCHAR(100)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,null,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds

SET @Query = N'
select
COUNT(Module_Audiences.User_Id) as moduleAudiencesCount,
SUM(case when Is_Complete = 1 then 1 else 0 end) * AVG(case when Is_Complete = 1 then Completion_Percentage else null end) as completionRatio,
SUM(case when Is_Complete = 1 then 1 else 0 end) as completedAudiencesCount,
COUNT(DISTINCT Module_Audiences.User_Id) as learnersCount,
AVG(Completion_Percentage) as averageCompletionPercentage,
COUNT(DISTINCT Modules.Module_Id) as modulesCount,
Skills.Skill_Id as skillId,
Skill_Name as skillName,
MAX(Programs.Program_Id) as programId,
MAX(Program_Name) as programName
from
Module_Audiences
inner join Users on Module_Audiences.User_Id = Users.User_Id
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
inner join #tblFilteredUserIds on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
inner join #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID
inner join Skills on Modules.Skill_Id = Skills.Skill_Id
inner join Programs on Skills.Program_Id = Programs.Program_Id 
'
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end
+
'group by Skills.Skill_Id,Skill_Name
order by Skill_Name
'

EXEC(@Query)


END

GO



CREATE OR ALTER PROCEDURE [dbo].[GetCompletionRatioForUserDefinedField]
	@fieldId INT,
	@adminUserId INT = null,
	@udfFilterJson NVARCHAR(MAX) = null,
	@managerId INT = null,
	@managerTypeId INT = null,
	@fetchNestedReportees BIT = null,
	@userId INT = null,
	@moduleFromDate DATETIME = null,
	@moduleToDate DATETIME = null,
	@programId INT = null,
	@skillId INT = null,
	@moduleType INT = null,
	@partnerId INT = null,
	@isComplete INT = null,
	@inProgress INT = null,
	@notStarted INT = null,
	@moduleId INT = null,
	@moduleIds VARCHAR(MAX) = null,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@userContexts NVARCHAR(50) = null,
	@userStatus INT  = null,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds

DECLARE @Query AS NVARCHAR(MAX)

DECLARE @fieldType NVARCHAR(100)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,null,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds


SET @fieldType = (select Field_Type from Organisation_Meta_Data_Definitions where Field_Id = @fieldId);

SET @Query = N'select 
ISNULL(' + case when @fieldType = 'String' then 'Field_Value_' + cast(@fieldId as varchar(10)) else 'List_Item_Value_' + cast(@fieldId as varchar(10)) end + ','''') as UDFName,
ISNULL(Field_Value_' + cast(@fieldId as varchar(10)) + ','''') as UDFId,
COUNT(Distinct Module_Audiences.User_Id) as LearnersCount,
COUNT(Distinct Module_Audiences.Module_ID) as CoursesCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as completionRatio
from Module_Audiences
inner join Modules on Module_Audiences.Module_ID = Modules.Module_ID
inner join #tblFilteredUserIds on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
inner join #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID
inner join UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id 
'
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end
+
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end
+
' group by Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'List' then ',List_Item_Value_' + cast(@fieldId as varchar(10)) else '' end + '
order by Field_Value_' + cast(@fieldId as varchar(10))


EXEC(@Query)

END


GO



CREATE OR ALTER PROCEDURE [dbo].[GetDefaultSkillMappingDetails]
	@skillId INT = null
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblMappingIds') IS NOT NULL
--    DROP TABLE #tblMappingIds

--IF OBJECT_ID('tempdb..#tblFieldIds') IS NOT NULL
--    DROP TABLE #tblFieldIds

--IF OBJECT_ID('tempdb..#tblEligibleUserIdsForMappingIds') IS NOT NULL
--    DROP TABLE #tblEligibleUserIdsForMappingIds


CREATE TABLE #tblMappingIds (Id INT identity(1,1),Mapping_Id INT NOT NULL)  
CREATE TABLE #tblFieldIds (Id INT identity(1,1),Field_Id INT NOT NULL)  
CREATE TABLE #tblEligibleUserIdsForMappingIds (Mapping_Id INT,User_Id INT)  
DECLARE @query NVARCHAR(MAX) = ''  
DECLARE @fieldIdCount INT  
DECLARE @mappingIdCount INT  
DECLARE @fieldLoopCounter INT = 1  
DECLARE @mappingLoopCounter INT = 1  
DECLARE @fieldId INT  
DECLARE @userCount INT  
DECLARE @mappingId INT  
  
INSERT INTO #tblMappingIds select Mapping_Id from User_Defined_Fields_Skills_Mapping   
SET @mappingIdCount = (SELECT COUNT(Id) from #tblMappingIds)  
  
WHILE(@mappingLoopCounter <= @mappingIdCount)  
BEGIN   
  SET @mappingId = (SELECT Mapping_Id from #tblMappingIds WHERE Id = @mappingLoopCounter)  
  INSERT INTO #tblFieldIds select distinct Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id=@mappingId  
  SET @fieldIdCount = (SELECT COUNT(Id) from #tblFieldIds)  
  SET @query = ''  
  WHILE(@fieldLoopCounter <= @fieldIdCount)  
  BEGIN  
   SET @fieldId = (SELECT Field_Id from #tblFieldIds WHERE Id = @fieldLoopCounter)  
   IF @query != ''  
   BEGIN  
    SET @query = @query + ' INTERSECT '  
   END  
   SET @query = @query + 'select distinct User_Meta_Data.User_Id from User_Meta_Data 
   inner join Users on User_Meta_Data.User_Id = Users.User_Id 
   where Users.User_Status <> 2 and Field_Id = ' + cast(@fieldId as varchar(20)) + ' and Field_Value in (' +   
    STUFF((SELECT ',''' + cast(List_Item_Id as varchar(20)) + ''''  
     FROM UDFS_Mapping_Field_Value_Associations  
     WHERE Field_Id = @fieldId and Mapping_Id = @mappingId  
     FOR XML PATH('')  
     ), 1, 1, '')  
     + ') AND User_Contexts LIKE ''%2%''' -- Include only users with LEARNER context
   SET @fieldLoopCounter = @fieldLoopCounter + 1        
  END  
  
  IF @query != ''  
  BEGIN  
   SET @query = '
       INSERT INTO #tblEligibleUserIdsForMappingIds select @mappingId,User_Id from  
      (' + @query  
      + ')a   
      '  
  END  
  --INSERT INTO #tblEligibleUserIdsForMappingIds EXEC sp_executesql @query, N'@mappingId INT',@mappingId = @mappingId  
   EXEC sp_executesql @query, N'@mappingId INT',@mappingId = @mappingId  
  
SET @mappingLoopCounter = @mappingLoopCounter + 1  
END  


  
select   
Mapping_Id as mappingId,  
(  
  select count(distinct User_Id)  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id = udfSkillsMapping.Mapping_Id  
) as userCount,  
(  
  select   
  Target_Competency_Level as competencyLevel,  
  Is_Mandatory as isMandatory,  
  Skills.Skill_Id as skillId,  
  skill_Name as name,  
  skill_Description as description,  
  Skill_Image_Url as imageUrl,  
  Programs.Program_Id as programId,  
  Program_Name as programName,  
  Program_Description as programDescription,  
  (  
  select count(distinct User_Id) from Skill_Users_Mapping where Skill_Id = Skills.Skill_Id and User_Context_Id  = 2  
  and User_Id in   
  (  
  select User_Id  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id   
  )  
  ) as userCount  
  from UDFS_Mapping_Skill_Associations  
  inner join Skills on UDFS_Mapping_Skill_Associations.Skill_Id = Skills.Skill_Id  
  inner join Programs on Skills.Program_Id = Programs.Program_Id  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id 
  FOR JSON PATH   
) as defaultSkillsJson,  
(  
  select   
  Field_Id as fieldId,  
  Field_Name as fieldName,  
  Field_Type as fieldType,  
  null as fieldValue,  
  null as fieldCondition,  
  Is_Mandatory as isMandatory,  
  JSON_QUERY('[' +    
   STUFF((SELECT ',' + cast(List_Item_Id as varchar(20))  
   FROM UDFS_Mapping_Field_Value_Associations  
   WHERE Mapping_Id = udfSkillsMapping.Mapping_Id   
   FOR XML PATH('')  
   ), 1, 1, '')  
  + ']') as [values],  
  (  
  select   
  List_Item_Id as listItemId,  
  List_Item_Value as listItemValue,  
  List_Item_Condition as listItemCondition,  
  cast(0 as bit) as isAssignedToUsers  
  from User_Defined_Fields_List_Master where Field_Id = orgMetaDataDefinitions.Field_Id  
  FOR JSON PATH   
  ) as allowedValues  
  from Organisation_Meta_Data_Definitions orgMetaDataDefinitions  
  where Field_Id in (select Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id = udfSkillsMapping.Mapping_Id )  
  ORDER BY Field_Name  
  FOR JSON PATH ,INCLUDE_NULL_VALUES      
) as qualifyingFieldsJson  
from User_Defined_Fields_Skills_Mapping udfSkillsMapping  
where 
(
	(
		@skillId is null 
		or  
		Mapping_Id in
		(
			select Mapping_Id from UDFS_Mapping_Skill_Associations where Skill_Id = @skillId
		)
	)
)

END

GO



/****** Object:  StoredProcedure [dbo].[GetDetailsOnWhatsNewForLearner]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetDetailsOnWhatsNewForLearner]
GO
/****** Object:  StoredProcedure [dbo].[GetDetailsOnWhatsNewForLearner]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
----

CREATE       PROCEDURE [dbo].[GetDetailsOnWhatsNewForLearner]      
 @userID INT
AS      
BEGIN    
 /* total skills and my skills count */    
 SELECT COUNT(DISTINCT Skills.Skill_ID) As Total_Skills,  
     COALESCE(SUM(CASE WHEN (sku.User_Id = @userID AND sku.User_Context_Id = 2) THEN 1 ELSE 0 END),0) AS My_Skills_Count   
 FROM Skills    
 INNER JOIN Skill_Users_Mapping AS sku    
 ON Skills.Skill_ID=sku.Skill_ID;    
     
 --count of recommended modules   
 DECLARE @ModuleIDs NVARCHAR(MAX) = (  
  SELECT STRING_AGG(CAST(Module_Id AS VARCHAR(MAX)), ',')   
  FROM   Modules MODULE  
  WHERE  Skill_ID IN   
   (SELECT Skill_ID FROM Skill_Users_Mapping WHERE Skill_Id = MODULE.Skill_ID   
   AND User_Id = @userID AND User_Context_Id = 2) -- Skills where @userID is a learner  
  AND    Module_Id NOT IN (SELECT Module_Id FROM Module_Audiences WHERE User_Id = @userID)  
  AND    Allow_Self_Enrollment = 1  
  AND    Module_Author != @userID  
  AND    (Module_Type = 2 -- LIVE  
    OR   
    (Module_Type = 4 /* all ILT batches are past dated*/) -- ILT  
    OR  
    Module_State IN (2,4)  
   )  
 );  
 CREATE TABLE #AllowedModuleIDs ( Module_Id INT );
 IF @ModuleIDs IS NOT NULL
 BEGIN
	 INSERT INTO #AllowedModuleIDs  
	 EXEC AssessModuleAccessibilityForLearners @ModuleIDs, @userID;  
 END
 SELECT COUNT(*) AS Recommended_Modules FROM #AllowedModuleIDs;  
  
 --journey details    
 SELECT DATA.Journey_Id,   
       COUNT(DATA.Module_ID) AS Module_Count,   
    COALESCE(SUM(CASE WHEN DATA.Is_Complete = 1 THEN 1 ELSE 0 END),0) as Completed_Modules_Count  
 FROM (  
  SELECT ju.Journey_Id as Journey_Id,    
   ma.Module_ID,  
   ma.Is_Complete   
  FROM Journey_Users AS ju    
  INNER JOIN Journey_Modules AS jm ON ju.Journey_Id = jm.Journey_Id    
  LEFT OUTER JOIN Module_Audiences as ma ON ma.Module_ID = jm.Module_Id and ma.User_Id = ju.User_Id  
  WHERE ju.User_Id = @userID   
 ) DATA  
 GROUP BY DATA.Journey_Id  
     
     
 --Teams details    
 CREATE TABLE #MyTeamIds ( Team_Id INT );  
 INSERT INTO #MyTeamIds  
 SELECT DISTINCT Team_Id   
 FROM   Teams   
 WHERE  (Created_By = @userID OR   
        Team_Id IN (SELECT Team_Id FROM Team_Members where Member_Id = @userID and Member_Status=2))
		AND Is_Disabled!=1;  
  
 SELECT COUNT(DISTINCT Teams.Team_ID) AS count,
Member_Status as memberStatus
FROM Teams 
INNER JOIN Team_Members as tm on tm.Team_Id=Teams.Team_Id
WHERE Is_Disabled!=1 AND tm.Member_Id=@userID
GROUP BY Member_Status;
	
 SELECT COUNT(*) AS Team_Members_Enrollment_Count  
 FROM   Module_Audiences   
 WHERE  User_Id IN   
        (SELECT DISTINCT Member_Id FROM Team_Members   
  WHERE Team_Id IN (SELECT Team_Id FROM #MyTeamIds) AND Member_Id != @userID AND Member_Status=2)   
 AND  ((DATEDIFF(day, Published_On, GETUTCDATE()) <= 7) OR (DATEDIFF(day, Completed_On, GETUTCDATE()) <= 7))
   
 --Leaderboard points earned since last login    
 DECLARE @lastDate DATETIME;
 DECLARE @prevDate DATETIME;

  SELECT TOP 1 @lastDate=Event_Date FROM Leaderboard_Log   
  WHERE User_Id = @userID AND Event_Identifier = 'onUserLogin'   
  ORDER BY Event_Date DESC;

  SELECT @prevDate=Event_Date
  FROM Leaderboard_Log   
  WHERE User_Id = @userID AND Event_Identifier = 'onUserLogin'   
  ORDER BY Event_Date DESC   
  OFFSET 1 ROW FETCH NEXT 1 ROW ONLY

 IF @prevDate IS NOT NULL
	
	SELECT COALESCE(SUM(Points_Earned),0) AS Leaderboard_Points_Earned   
	FROM   Leaderboard_Log   
	WHERE  User_Id = @userID   
	AND    Event_Date >  @prevDate AND Event_Date <= @lastDate;
	  -- Current Login date  
ELSE
	SELECT Score AS Leaderboard_Points_Earned
	FROM Leaderboard
	WHERE User_Id= @userID;

----

  --Buzz Posts
  --Buzz Posts Temp table
  CREATE TABLE #tmpBuzzPosts
  (
	buzzPostId int not null,
	buzzPostContent nvarchar(max) not null,
	buzzPostContextId int not null,
	buzzPostShareType int not null,
	buzzPostContextType int not null,
	buzzPostType int not null,
	buzzPostMetaData nvarchar(max) not null,
	createdOn datetime not null,
	updatedOn datetime not null,
	createdBy int not null,
	status int not null,
	viewCount int not null,
	audioReplyCount int not null,
	videoReplyCount int not null,
	textReplyCount int not null,
	attachmentsJson nvarchar(max),
	isUnRead BIT not null,
	authorName nvarchar(200),
	authorProfileImage nvarchar(500),
	commentedText nvarchar(max),
	contextName nvarchar(200),
	businessRoleName nvarchar(200)	
  );
  --Get All Buzz Posts with Count

  INSERT INTO #tmpBuzzPosts
  EXEC GetBuzzPostsForCorp @userId,null,null,1,0,100,0,1,null,null,null,0,0,0,null;

  --Get Buzz Post Counts Based On Share Type
  SELECT 
  buzzPostShareType AS buzzPostShareType,
  Count(*) AS count
  FROM #tmpBuzzPosts WHERE DATEDIFF(day,updatedOn,GETUTCDATE()) <= 7 AND isUnRead=1
  AND (createdBy != @userID OR (textReplyCount>0 OR audioReplyCount>0 OR videoReplyCount>0)) GROUP BY buzzPostShareType;

  --Other Team Counts
  SELECT COUNT(Team_Id) FROM Teams
	WHERE Team_Id NOT IN (SELECT Team_Id FROM #MyTeamIds);
	
END  
GO



CREATE OR ALTER PROCEDURE [dbo].[GetHomePageAnalyticsSummaryForLearner]
	@userId INT,
	@enrolledModulesCount INT OUTPUT,
	@completedModulesCount INT OUTPUT,
	@missedModulesCount INT OUTPUT,
	@timeSpentMinutes INT OUTPUT,
	@enrolledSkillCount INT OUTPUT,
	@pushedSkillCount INT OUTPUT,
	@pulledSkillCount INT OUTPUT,
	@confirmedTeamsCount INT OUTPUT,
	@buzzPostsPosted INT OUTPUT,
	@certificatesEarnedCount INT OUTPUT
AS
BEGIN



DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)

DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

-- Module Related Analytics
select 
@enrolledModulesCount = COUNT(Module_Audiences.Module_Id),
@completedModulesCount = COUNT(case when Is_Complete = 1 then 1 else null end),
@missedModulesCount = COUNT
(
	case when Is_Complete <> 1 
	then
		case when Module_Type = 1
		then
			case when --SP Modules locked after due date, and due date is before current time, is considered Missed
				Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and cast(JSON_VALUE(Module_Metadata,'$.isDueLockNeeded') as bit) = 1
				and Module_Due_Date is not null and DATEDIFF(day,Module_Due_Date,GETUTCDATE()) > 0
			then 
				1
			else
				null
			end
		when Module_Type = 2
		then
			 case when
				Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and
				(
					(Module_State = 2 and cast(JSON_VALUE(Module_Metadata,'$.recordSession') as bit) = 0 and Completion_Percentage < 80) -- Completed Live Modules locked where learner has attended less than 80% and recording is not available
					or
					(Module_State = 1 and DATEDIFF(minute,GETUTCDATE(),cast(JSON_VALUE(Module_Metadata,'$.scheduledDate') as datetime)) < 60) -- when a trainer has forgot to start the session with-in an hour from scheduled time it should get rescheduled. From learner pperspective this will be a missed module
				)
				then
					1
				else
					null
				end
		when Module_Type = 4
		then
			case when Batch_Status = 3 and (attendance is null or attendance = 1) then 1 else null end -- Completed ILT Modules where the user's batch attendance is not marked or where he is. marked as absent.
		else
			null
		end
	else
	null
	end
),
@timeSpentMinutes = 
(
	ISNULL
	(
		SUM
		(
			case 
				when Modules.Module_Type = 1 then NULLIF(Estimated_Duration,0)
				when Modules.Module_Type = 2 and Is_Complete = 1 and Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'),JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0)
				when Modules.Module_Type = 4 and Is_Complete = 1 and Audience_Metadata is not null and Audience_Metadata <> '' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int),@timeZone,@fullDayHours),0)
				when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
				when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Completion_Percentage/Module_Est_Time) * 100 as int)
			else 
				null 
			end
		)
	,0)
	+
	ISNULL
	(
		(
			select TOP 1 cast(JSON_VALUE(ISNULL(NULLIF(User_Preference,''),'{}'),'$.unEnrolledModulesCumulativeTimeSpent') as int) from User_Preference where User_Id = @userId
		)
	,0)
)
from Module_Audiences
inner join Modules on Modules.Module_Id = Module_Audiences.Module_Id
OUTER APPLY
(
	select
	SUM(Estimated_Duration/60) as Estimated_Duration
	from
	Module_Activities_Mapping 
	inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
	inner join Activities on Learner_Activity_Completion.Activity_Id = Activities.Activity_Id
	where 
	Module_Activities_Mapping.Module_Id = Module_Audiences.Module_Id 
	and Learner_Activity_Completion.User_Id = Module_Audiences.User_Id
	and Modules.Module_Type = 1
)selfPaceCompletedEstimatedDuration
OUTER APPLY
(
	select TOP 1 Batch_Status from Module_Batches where  Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) 
)batchStatus
OUTER APPLY
(
	select TOP 1 1 as attendance from Classroom_Module_Session_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) and Attendance_Status = 1
)moduleSessionAttendance
where User_Id = @userId
and 
(
	Module_State = 2 or Module_State = 4
	or 
	(
		(Module_State = 3 or Module_State = 2) 
		and Module_Type = 4
	)
	or 
	(
		(Module_State = 1 or Module_State =  2)
		and
		Module_Type = 2
	)
)

-- Skill Related Analytics
select 
@enrolledSkillCount = COUNT(Skill_ID),
@pulledSkillCount = COUNT(case when Is_User_Self_Enrolled = 1 then 1 else null end),
@pushedSkillCount = COUNT(case when ISNULL(Is_User_Self_Enrolled,0) = 0 then 1 else null end)
from
Skill_Users_Mapping
where User_Id = @userId and User_Context_Id = 2


-- Team Count
select
@confirmedTeamsCount = COUNT(Teams.Team_Id)
from
Teams inner join Team_Members on Teams.Team_Id = Team_Members.Team_Id
where Member_Id = @userId and Is_Disabled <> 1 and Member_Status = 2

-- BuzzPosts posted count
select
@buzzPostsPosted = COUNT(BuzzPost_Id) from BuzzPosts
where Created_By = @userId and Status <> 1

-- Certificates earned
select
@certificatesEarnedCount = COUNT(User_Certificate_Id)
from
User_Certificates
where User_Id = @userId

END

GO




CREATE OR ALTER PROCEDURE [dbo].[GetLeaderBoardDetails]
	@filterDataCriteria NVARCHAR(MAX) ,
	@offset INT,
	@recordCount INT,
	@searchText NVARCHAR(100),
	@currentUserId INT,
	@totalUsersCount INT OUTPUT,
	@fromYear INT = null,
	@fromMonth INT = null,
	@toYear INT = null,
	@toMonth INT = null,
	@minYear INT =null OUTPUT,
	@minMonth INT= null OUTPUT
AS

BEGIN

DECLARE @Query AS NVARCHAR(MAX)

DROP TABLE IF EXISTS #tblFilterUserIds
DROP TABLE IF EXISTS #tblSearchUserIds
DROP TABLE IF EXISTS #tblLeaderboardDetails
DROP TABLE IF EXISTS #tblLeaderboardDetailsFiltered


CREATE TABLE #tblFilterUserIds
(
User_Id INT
)

CREATE TABLE #tblSearchUserIds
(
User_Id INT
)


CREATE TABLE #tblLeaderboardDetails
(
userRank INT,
userId INT,
userScore DECIMAL(18,2)

)

CREATE TABLE #tblLeaderboardDetailsFiltered
(
userRank INT,
userId INT,
userScore DECIMAL(18,2)

)


IF @filterDataCriteria is not null
BEGIN
		SELECT @Query= ISNULL(@Query + ' INTERSECT ','') 
			+ filterQuery
		FROM (
			select 
			'select 
			distinct User_Id 
			from UDF_Summary 
			where '
			+
			'Field_Value_' + cast(fieldId as varchar(10)) + case when fieldValue <> '' then ' = ' + cast(fieldValue as varchar(20)) else ' is null ' end
			as filterQuery from OPENJSON(@filterDataCriteria)
			WITH 
			(   
				fieldId   NVARCHAR(20)   '$.fieldId',  
				fieldValue  NVARCHAR(300)  '$.fieldValue'
			)
		) AS filters

		SET @Query =
		N'insert into #tblFilterUserIds ' + @Query


		EXEC(@Query)


END

IF @searchText is not null
BEGIN

		insert into #tblSearchUserIds
		select User_Id from Users where 
		First_Name like '%' + @searchText + '%' or
		Last_Name like '%' + @searchText + '%' or
		Email like '%' + @searchText + '%' or
		User_Name like '%' + @searchText + '%'


END

insert into #tblLeaderboardDetails
select 
DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
Leaderboard_Monthly_Summary.User_Id as userId,
SUM(Points_Earned) as userScore
from Leaderboard_Monthly_Summary 
inner join Leaderboard on Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
inner join Users on Leaderboard_Monthly_Summary.User_Id = Users.User_Id
where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
and
(
	@filterDataCriteria is null 
	or
	Leaderboard_Monthly_Summary.User_Id  in
	(
		select User_Id from #tblFilterUserIds
	)
)
and
(
	@fromYear is null
	or
	(
		cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END >= cast(@fromYear as VARCHAR(5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + cast(@fromMonth as varchar(5))  ELSE cast(@fromMonth as varchar(5)) END
		and cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END <= cast(@toYear as VARCHAR(5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + cast(@toMonth as varchar(5))  ELSE cast(@toMonth as varchar(5)) END
	)
)
group by Leaderboard_Monthly_Summary.User_Id
having SUM(Points_Earned) > 0

SET @totalUsersCount = (select COUNT(1) from #tblLeaderboardDetails)

SELECT top 1 @minYear=Year,@minMonth=Month  from Leaderboard_Monthly_Summary order by Year,Month asc;

insert into #tblLeaderboardDetailsFiltered
select * from
(
	select * from #tblLeaderboardDetails 
	where 
	(
		@searchText is null
		or
		userId in
		(
			select User_Id from #tblSearchUserIds
		)
	)
	order by userRank
	OFFSET @offset ROWS 
	FETCH NEXT @recordCount ROWS ONLY
) a
UNION
select 
userRank,
User_Id as userId,
ISNULL
(
userScore,
(
	select Score from Leaderboard where User_Id = Users.User_Id
)
) as userScore
from Users  
left join #tblLeaderboardDetails on Users.User_Id = #tblLeaderboardDetails.userId
where Users.User_Id = @currentUserId

select 
userRank,
userId,
userScore,
First_Name + ' ' + Last_Name as userFullName,
Profile_Pic as userImage
from
#tblLeaderboardDetailsFiltered
inner join Users on #tblLeaderboardDetailsFiltered.userId = Users.User_Id

END

GO



CREATE OR ALTER PROCEDURE [dbo].[GetLearnerAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@adminUserId INT,
	@fetchTotalUserCount BIT,
	@moduleType INT,
	@partnerId INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@fetchCompletionDetails BIT,
	@fetchSkillCount BIT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fetchAssesmentResult BIT,
	@fetchParticipationDetails BIT,
	@isReport BIT,
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserSkillDetails
--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblEligibleUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleAudienceDetailsByUserId
--DROP TABLE IF EXISTS #tblModuleParticipationCount
--DROP TABLE IF EXISTS #tblModuleAssesmentCount
--DROP TABLE IF EXISTS #tblModuleAssesmentDetail
--DROP TABLE IF EXISTS #tblModuleAssesmentResult
--DROP TABLE IF EXISTS #tblUserAssesmentCount
--DROP TABLE IF EXISTS #tblPaginatedUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @ModuleAudienceDetailsByUserIdQuery NVARCHAR(MAX)
DECLARE @UserSkillDetailsQuery NVARCHAR(MAX)
DECLARE @ModuleParticipationCountQuery NVARCHAR(MAX)
DECLARE @ModuleUserAssesmentCountQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentDetailQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentResultQuery NVARCHAR(MAX)
DECLARE @offSetQuery NVARCHAR(MAX)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

declare @moduleAudienceFilter NVARCHAR(MAX)


IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

CREATE TABLE #tblUserSkillDetails
(
User_Id INT,
TotalCount INT,
SkillCount INT
)


CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)

CREATE TABLE #tblEligibleUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblEligibleUserIds ON #tblEligibleUserIds (User_Id);

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId)

CREATE TABLE #tblModuleAudienceDetailsByUserId
(
User_Id INT,
TotalCount INT,
ModuleCount INT,
CompletionCount INT,
AvgCompletionPercentage DECIMAL(18,2),
CompletionRatio  DECIMAL(18,2),
)

CREATE TABLE #tblModuleAssesmentCount
(
Module_Id INT,
AssesmentCount INT
)

CREATE TABLE #tblUserAssesmentCount
(
User_Id INT,
TotalCount INT,
AssesmentCount INT
)

CREATE TABLE #tblModuleParticipationCount
(
User_Id INT,
TotalCount INT,
ParticipationCount INT
)

CREATE TABLE #tblModuleAssesmentDetail
(
User_Id INT,
TotalCount INT,
PassCount INT,
AverageScore DECIMAL(18,2)
)

CREATE TABLE #tblModuleAssesmentResult
(
User_Id INT,
TotalCount INT,
AssesmentResult NVARCHAR(MAX)
)

CREATE TABLE #tblPaginatedUserIds
(
	User_Id INT,
	TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus


insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			REPLACE(Manager_Type_Name,'' '',''_'') as Manager_Type_Name,
		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable

	'
	EXEC(@Query)
END

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

SET @ModuleAudienceDetailsByUserIdQuery = N'
select
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Module_Audiences.Module_Id) as ModuleCount'
+
case when @fetchCompletionDetails = 1 then
',
COUNT
(
	DISTINCT
	(
		case when Is_Complete = 1 then Module_Audiences.Module_Id else null end
	)
) as CompletionCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as CompletionRatio
'
else
',null,null,null'
end
+
' from
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ ' 
group by Module_Audiences.User_Id
'

SET @UserSkillDetailsQuery = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Skill_Users_Mapping.Skill_Id) as SkillCount 
from 
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
left join Skill_Users_Mapping  on Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Module_Audiences.User_Id = Skill_Users_Mapping .User_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleParticipationCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case 
			when Module_Type = 1 and isParticipated = 1 then Module_Audiences.Module_Id
			when  Modules.Module_Type IN (2,3) and Module_Audiences.Completion_Percentage > 0 then Module_Audiences.Module_Id
			when Modules.Module_Type = 4 and Module_Audiences.Is_Complete = 1 then Module_Audiences.Module_Id
			else null
		end
	)
) as ParticipationCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
OUTER APPLY ( select TOP 1 cast(1 as bit) as isParticipated from Learner_Activity_Analytics where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = Module_Audiences.User_ID) la 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleUserAssesmentCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
SUM(AssesmentCount) as AssesmentCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN #tblModuleAssesmentCount on  Module_Audiences.Module_Id = #tblModuleAssesmentCount.Module_Id
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'


SET @ModuleAssesmentDetailQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
	)
) as PassCount,
AVG(UserScorePercentage) as AverageScore
from  Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleAssesmentResultQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
case when COUNT(case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
	MAX(Result)
else
	cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
end as AssesmentResult
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

IF @fetchAssesmentDetail = 1 
BEGIN
	insert into #tblModuleAssesmentCount
	select 
	Modules.Module_Id,
	COUNT
	(
		DISTINCT
		(
			case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount
	FROM Modules 
	INNER JOIN Module_Activities_Mapping ON Modules.Module_ID = Module_Activities_Mapping.Module_ID 
	INNER JOIN #tblFilteredModuleIds on  Modules.Module_Id = #tblFilteredModuleIds.Module_Id
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	group by Modules.Module_Id
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END



SET  @orderBy = ISNULL(@orderBy,'UserName') 

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%'
BEGIN

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = '(First_Name + '' '' + Last_Name)'
		END
		ELSE IF @orderBy = 'UserId'
		BEGIN
			SET @orderBy = 'User_Name'
		END
		ELSE IF @UdfSummaryColumnName like '%' + @orderBy + '%'
		BEGIN
			SET @orderBy = 
			(
				SELECT case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end FROM Organisation_Meta_Data_Definitions
				where  REPLACE(Field_Name,' ','_') = @orderBy
			)
		END


		SET @Query = N'
			INSERT INTO #tblPaginatedUserIds
			select 
			Users.User_Id '
			+ IIF(@fetchTotalUserCount = 1 , ',COUNT(1) OVER() as TotalCount',',null') + '
			from
			Users 
			' + IIF(@UdfSummaryColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
			' + IIF(@ManagerColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
			where Users.User_Id in
			(
				select
				Module_Audiences.User_Id
				from Module_Audiences
				inner join #tblFilteredUserIds on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
				inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
				'
				+ 
				case when @fromTimePeriod is not null or @toTimePeriod is not null then
				'OUTER APPLY
				(
					select
					MAX(Start_Time) as Latest_Activity_On
					from Module_Activities_Mapping
					INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
					where Module_Id = Module_Audiences.Module_Id
				) learnerActivityAnalytics 
				'
				else
				''
				end

				+ @moduleAudienceFilter 
				+ '
			)
			order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
			'

			EXEC(@Query)
END

SET @offSetQuery = N'
order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
'

IF 'ModuleCount,CompletionCount,AvgCompletionPercentage,CompletionRatio,SkillCount,ParticipationCount,AssesmentCount,PassCount,AverageScore,AssesmentResult' like '%' + @orderBy + '%'
BEGIN
	DECLARE @offsetFilterQuery NVARCHAR(MAX)
	IF @orderBy = 'ModuleCount' or @orderBy = 'CompletionCount' or @orderBy = 'AvgCompletionPercentage' or @orderBy = 'CompletionRatio'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAudienceDetailsByUserIdQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'SkillCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@UserSkillDetailsQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'ParticipationCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleParticipationCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleUserAssesmentCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'PassCount' or @orderBy = 'AverageScore'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentDetailQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentResult'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentResultQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END


	SET @Query = N'
	INSERT INTO #tblPaginatedUserIds 
	select User_Id,
	TotalCount
	from 
	(
		' + @offsetFilterQuery + @offSetQuery
	+')a'

	EXEC(@Query)
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblPaginatedUserIds  on ActivityScores_View.UserId = #tblPaginatedUserIds.User_Id
END	


SET @Query = N'
insert into #tblModuleAudienceDetailsByUserId'
+ @ModuleAudienceDetailsByUserIdQuery
EXEC(@Query)

IF @fetchSkillCount = 1
BEGIN
	SET @Query = N'
	insert into #tblUserSkillDetails'
	+ @UserSkillDetailsQuery
	EXEC(@Query)
END

IF @fetchParticipationDetails = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleParticipationCount'
	+ @ModuleParticipationCountQuery
	EXEC(@Query)
END



IF @fetchAssesmentDetail = 1 
BEGIN

	SET @Query = N'
	insert into #tblUserAssesmentCount'
	+ @ModuleUserAssesmentCountQuery

	EXEC(@Query)

	SET @Query = N'
	insert into #tblModuleAssesmentDetail'
	+ @ModuleAssesmentDetailQuery

	EXEC(@Query)

END

IF @fetchAssesmentResult = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleAssesmentResult'
	+ @ModuleAssesmentResultQuery

	EXEC(@Query)

END

DECLARE @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]')
DECLARE @aliasUserId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserId','[User Id]')
DECLARE @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Name]')
DECLARE @aliasModuleCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleCount','[Module Count]')
DECLARE @aliasSkillCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillCount','[Skill Count]')
DECLARE @aliasParticipationCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationCount','[Participation Count]')
DECLARE @aliasCompletionCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionCount','[Completion Count]')
DECLARE @aliasAvgCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AvgCompletionPercentage','[Avg Completion Percentage]')
DECLARE @aliasCompletionRatio varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionRatio','[Completion Ratio]')
DECLARE @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assesment Count]')
DECLARE @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
DECLARE @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
DECLARE @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')

SET @Query = N'
SELECT  
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as DbId,','') + '
User_Name as ' + @aliasUserId + ',(First_Name + '' '' + Last_Name) as ' + @aliasUserName + ',Email,ModuleCount as ' + @aliasModuleCount 
+ IIF(@fetchTotalUserCount = 1 , ',#tblPaginatedUserIds.TotalCount as ' + @aliasTotalCount ,'') 
+ IIF(@fetchSkillCount = 1, ',SkillCount as ' + @aliasSkillCount,'') 
+ IIF(@fetchParticipationDetails = 1 , ',ParticipationCount as ' + @aliasParticipationCount,'') 
+
case when @fetchCompletionDetails = 1 then
',' +
'
CompletionCount as ' + @aliasCompletionCount + ',
AvgCompletionPercentage as ' + @aliasAvgCompletionPercentage + ',
CompletionRatio as ' + @aliasCompletionRatio
else
''
end
+
case when @fetchAssesmentDetail = 1 then
',' +
'AssesmentCount as ' + @aliasAssesmentCount + ',
PassCount as ' + @aliasPassCount + ',
AverageScore as ' + @aliasAverageScore
+ IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,'')
else
''
end
+ IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') 
+ IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') 
+ ' FROM  #tblPaginatedUserIds
inner join Users on  #tblPaginatedUserIds.User_Id = Users.User_Id
inner join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id
' + IIF(@fetchSkillCount = 1, 'LEFT JOIN #tblUserSkillDetails on Users.User_Id = #tblUserSkillDetails.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
' + IIF(@fetchUdfDetails = 1 , 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblUserAssesmentCount ON Users.User_Id = #tblUserAssesmentCount.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblModuleAssesmentDetail ON Users.User_Id = #tblModuleAssesmentDetail.User_Id','') + '
' + IIF(@fetchAssesmentResult = 1 , 'LEFT JOIN #tblModuleAssesmentResult ON Users.User_Id = #tblModuleAssesmentResult.User_Id','') + '
' + IIF(@fetchParticipationDetails = 1 , 'LEFT JOIN #tblModuleParticipationCount ON Users.User_Id = #tblModuleParticipationCount.User_Id','') + '
'
+
'
order by ' + ISNULL(@orderBy,'UserName') + ' '  + ISNULL(@orderByType,'asc ') + '

'


EXEC(@Query)




END


GO



CREATE OR ALTER PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds




IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable

	'

	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Module_Id,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ',
' + IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','')  + 'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',','') + '
' + IIF(@fetchModuleSpecificDetails = 1, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1, 
 'case when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Completion_Percentage/Module_Est_Time) * 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','') + '
(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',
(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',
' + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'Started_On as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1, 'Latest_Activity_On as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
Program_Name as ' + @aliasProgramName + ',
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
			)
		) as AssesmentCount,
		COUNT
		(
			DISTINCT
			(
				case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
			)
		) as PassCount,
		AVG(UserScorePercentage) as AverageScore
		' 
		+
			case when @fetchAssesmentResult = 1 then
			',case when COUNT(case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
				MAX(Result)
			else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			end'
			else
			',null'
			end
		 + ' as AssesmentResult
		from
		Module_Activities_Mapping 
		INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	+ 
	'OUTER APPLY
	(
		select
		MIN(Start_Time) as Started_On,
		MAX(Start_Time) as Latest_Activity_On
		from Module_Activities_Mapping
		INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
		where Module_Id = Modules.Module_Id
	) learnerActivityAnalytics 
	'
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)

insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')

SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
' + case when @fetchAssesmentDetail = 1 then
'OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end
+ 
'OUTER APPLY
(
	select
	MIN(Start_Time) as Started_On,
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Modules.Module_Id
) learnerActivityAnalytics 
'





set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)


END

GO



CREATE OR ALTER  PROCEDURE [dbo].[TriggerSkillMappingForUsers]    
 @mappingID INT    
AS    
    
BEGIN    
    
--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL    
--    DROP TABLE #tblUserIds    
    
--IF OBJECT_ID('tempdb..#tblSkillIds') IS NOT NULL    
--    DROP TABLE #tblSkillIds    
    
--IF OBJECT_ID('tempdb..#tblUserIdsNotInSkillMapping') IS NOT NULL    
--    DROP TABLE #tblUserIdsNotInSkillMapping    
    
CREATE TABLE #tblUserIds    
(    
 Id INT IDENTITY(1,1),    
 User_Id INT NOT NULL    
)    
    
CREATE TABLE #tblSkillIds    
(    
 Id INT IDENTITY(1,1),    
 Skill_Id INT NOT NULL    
)    
    
CREATE TABLE #tblUserIdsNotInSkillMapping    
(    
 User_Id INT NOT NULL    
)    
  
CREATE TABLE #tblSkillUsersNewlyMapped    
(    
 Skill_Id INT NOT NULL,  
 User_Id INT NOT NULL  
)    
    
DECLARE @SkillAssignmentCount INT = 0     
DECLARE @assignCompulsoryModule BIT    
    
BEGIN TRY    
 BEGIN TRANSACTION    
    
  DECLARE @fieldIdCount INT    
  DECLARE @userIdCount INT    
  DECLARE @skillIdCount INT    
  DECLARE @userLoopCounter INT = 1    
  DECLARE @skillLoopCounter INT = 1    
  DECLARE @userId INT    
  DECLARE @skillId INT    
    
    
  DECLARE @userContext INT    
  DECLARE @userRoleName NVARCHAR(20)    
  SET @userContext = 2    
  SET @userRoleName = (SELECT DISTINCT TOP 1 User_Role_Name FROM User_Roles WHERE User_Role_Context_Id = 2)    
    
    
  SET @fieldIdCount = (SELECT count(DISTINCT Field_Id) from UDFS_Mapping_Field_Value_Associations where Mapping_Id=@mappingID)    
    
  INSERT INTO #tblUserIds     
  SELECT User_Meta_Data.User_Id from User_Meta_Data INNER JOIN UDFS_Mapping_Field_Value_Associations    
  ON User_Meta_Data.Field_Id = UDFS_Mapping_Field_Value_Associations.Field_Id AND User_Meta_Data.Field_Value = CAST (UDFS_Mapping_Field_Value_Associations.List_Item_Id AS NVARCHAR(20))  
  INNER JOIN Users on User_Meta_Data.User_Id = Users.User_Id
   WHERE Mapping_Id=@mappingID AND ISNUMERIC(TRY_PARSE(Field_Value AS INT)) = 1 AND User_Status <> 2  
   AND User_Contexts LIKE '%2%' -- Include only users with LEARNER context for this operation
   GROUP BY User_Meta_Data.User_Id HAVING count(DISTINCT UDFS_Mapping_Field_Value_Associations.field_Id) = @fieldIdCount    
    
  INSERT INTO #tblSkillIds select DISTINCT Skill_Id from UDFS_Mapping_Skill_Associations where Mapping_Id = @mappingID     
    
  SET @userIdCount = (select count(User_Id) from #tblUserIds)    
  SET @skillIdCount = (select count(Skill_Id) from #tblSkillIds)    
    
  IF @userIdCount > 0 AND @skillIdCount > 0 AND ISNULL(@userRoleName,'') != ''    
  BEGIN    
   WHILE(@skillLoopCounter <= @skillIdCount)      
   BEGIN      
    SET @skillId =  (SELECT Skill_Id FROM #tblSkillIds WHERE ID = @skillLoopCounter)     
    INSERT INTO #tblUserIdsNotInSkillMapping SELECT User_Id FROM #tblUserIds WHERE User_Id NOT IN     
    (    
     SELECT User_Id FROM Skill_Users_Mapping WHERE Skill_ID = @skillId and Skill_User_Role_Name = @userRoleName   
    )    
    
    INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level)       
    SELECT @skillId,User_Id,@userContext,0,GETUTCDATE(),@userRoleName,0 FROM #tblUserIdsNotInSkillMapping    
    
    SET @SkillAssignmentCount = @SkillAssignmentCount + (SELECT COUNT(1) FROM #tblUserIdsNotInSkillMapping)    
  
 -- Keep adding the newly mapped users into each skill into #tblSkillUsersNewlyMapped  
 INSERT INTO #tblSkillUsersNewlyMapped (Skill_ID,User_Id)   
    SELECT @skillId,User_Id FROM #tblUserIdsNotInSkillMapping    
    
    truncate table #tblUserIdsNotInSkillMapping    
    SET @skillLoopCounter = @skillLoopCounter + 1            
   END      
    
    SET @assignCompulsoryModule = 1    
  END     
 COMMIT TRANSACTION    
END TRY    
BEGIN CATCH    
 IF(@@TRANCOUNT > 0)    
  ROLLBACK TRANSACTION;    
 THROW    
END CATCH    
    
    
SELECT @SkillAssignmentCount    
SELECT @assignCompulsoryModule    
SELECT Skill_Id FROM #tblSkillIds    
SELECT User_Id FROM #tblUserIds    
SELECT Skill_Id, User_Id FROM #tblSkillUsersNewlyMapped  
    
    
END    
  
GO



