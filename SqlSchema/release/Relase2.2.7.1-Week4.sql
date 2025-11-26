IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 57)
	BEGIN
		INSERT INTO Constants_Email_Types (Email_Type_Id, Email_Type_Description, Template_File_Path, Email_Placeholders, Email_Subject, Email_Header_Text,Email_Footer_Text, Email_Footer_Image, Configuration_MetaData) VALUES (57,'A personalised recommendation email consisting of {term_module_n} based on {term_learner_1} history.','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/LearnerRecommendationEmail.html','learnerFirstName,learnerLastName','Your personalised learning recommendations','<table><tbody><tr><td style="font-weight:bold;padding-bottom:20px;font-size:16px;">Hi {{learnerFirstName}} {{learnerLastName}}! Did you know?</td></tr><tr><td>We constantly take note of your interests and after careful thought, present to you our recommendations.</td></tr></tbody></table>','Happy learning and collaboration with Learntron!<br /><br />The Learntron Team','https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png','{"timerConfig":"* * * * 1","toIncludeMandatoryModules":false,"moduleTypes":[1],"enrollmentTypes":[],"managerTypesToCc":[],"toIncludeModuleTypes":false,"toIncludeEnrollmentTypes":false}');
	END
ELSE
	BEGIN
		UPDATE Constants_Email_Types SET Email_Type_Description = 'A personalised recommendation email consisting of {term_module_n} based on {term_learner_1} history.' WHERE Email_Type_Id = 57;
	END


-- New App Setting for Live Module Certificate Configuration under System Settings JSON - Setting 38
-- By Vignesh


declare @json NVARCHAR(MAX)

set @json = (select setting_value from application_settings where setting_id = 38)

IF (select JSON_VALUE(sv.value, '$.moduleType') AS moduleType from OPENJSON(@json, '$') as sv  where JSON_VALUE(sv.value, '$.moduleType') = 2) IS NULL
BEGIN
	PRINT 'Adding new live module certificate type  under Setting_Id = 38';
	 update application_settings set setting_value =JSON_MODIFY(setting_value, 'append $', JSON_QUERY(N'{"moduleType":2,"preferredCertificateDesignIds":[]}')) where setting_id = 38
	 END
ELSE 
	PRINT 'Live module certificate setting already present under Setting_Id = 38';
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
    CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 1 AND   
    (   
     (CAST(JSON_VALUE(m.Module_Metadata,'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE())  
      OR   
      m.Module_Due_Date >= GETUTCDATE()  
    )  
     
  )  
  OR  
    (
		JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') IS NULL 
		OR
		CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 0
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



