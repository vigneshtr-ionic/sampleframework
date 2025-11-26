


GO

IF COL_LENGTH('BuzzPosts','Reply_Count') IS NULL
BEGIN
  ALTER TABLE BuzzPosts ADD Reply_Count INT NOT NULL DEFAULT 0;
END

GO
---- End of Script 0

GO
IF COL_LENGTH('Modules','Parent_Module_Id') is null
BEGIN
  ALTER TABLE Modules 
  ADD 
  Parent_Module_Id INT,
  FOREIGN KEY ([Parent_Module_Id])
                REFERENCES [dbo].[Modules] ([Module_Id])
END

IF COL_LENGTH('Modules','Version_Number') is null
BEGIN
  ALTER TABLE Modules ADD Version_Number INT 
END

IF COL_LENGTH('Modules','Version_Name') is null
BEGIN
  ALTER TABLE Modules ADD Version_Name NVARCHAR(200)
END
GO

GO
IF COL_LENGTH('Modules_DELETED','Parent_Module_Id') is null
BEGIN
  ALTER TABLE Modules_DELETED ADD Parent_Module_Id INT
END

IF COL_LENGTH('Modules_DELETED','Version_Number') is null
BEGIN
  ALTER TABLE Modules_DELETED ADD Version_Number INT 
END

IF COL_LENGTH('Modules_DELETED','Version_Name') is null
BEGIN
  ALTER TABLE Modules_DELETED ADD Version_Name NVARCHAR(200)
END
GO

GO
IF COL_LENGTH('Modules_Archive','Parent_Id') is null
BEGIN
  ALTER TABLE Modules_Archive ADD Parent_Id INT
END

IF COL_LENGTH('Modules_Archive','Version_Number') is null
BEGIN
  ALTER TABLE Modules_Archive ADD Version_Number INT 
END

IF COL_LENGTH('Modules_Archive','Version_Name') is null
BEGIN
  ALTER TABLE Modules_Archive ADD Version_Name NVARCHAR(200)
END
GO
---- End of Script 1

--Default allowedVersionCount will be 2.
--This will be changed based on client product (LmsLite-2, Other products - 5)
DECLARE @versionConfig NVARCHAR(max) = N'{"allowedVersionCount":2,"isVersionEnabled":false,"isBeta":true}'

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.selfpacedModuleConfig') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 44) IS NOT NULL
   BEGIN
       Update Application_Settings
       SET Setting_Value = JSON_MODIFY(Setting_Value,'$.selfpacedModuleConfig.versionConfig',JSON_QUERY(@versionConfig))
       WHERE Setting_Id = 44
   END
GO

---- End of Script 2

--For All non-versioned modules parent module id is same as moduleId
WITH ModulesToUpdate as(
   SELECT Module_ID
   FROM Modules
   WHERE
       Parent_Module_Id IS NULL
)
Update m
SET
   Parent_Module_Id = mtu.Module_ID,
   Version_Name = '1.0',
   Version_Number = 1
FROM Modules m
JOIN ModulesToUpdate mtu
ON m.Module_ID = mtu.Module_ID

GO

---- End of Script 3

CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@selfPacedModuleCount INT OUTPUT,
@liveModuleCount INT OUTPUT,
@iltModuleCount INT OUTPUT,
@moocModuleCount INT OUTPUT,
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@programs NVARCHAR(MAX) = null,
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0,
@searchText NVARCHAR(MAX) = null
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
--DROP TABLE IF EXISTS #tblIncompleteModuleIds
--DROP TABLE IF EXISTS #tblIncompleteSPModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteLiveModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteMoocModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteILTModuleDetails


 DECLARE @isContentRetirementEnabled BIT = ISNULL((
    SELECT 
        1 
    FROM Application_Settings
    Where setting_id = 33 AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0)

create table #tblIncompleteModuleIds
(
	Module_Id int
)

create table #tblIncompleteSPModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_Metadata nvarchar(max),
	Module_Due_Date datetime
)

create table #tblIncompleteLiveModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_State int,
	Module_Metadata nvarchar(max)
)

create table #tblIncompleteMoocModuleDetails
(
	Module_Id int,
	Module_Type int
)

create table #tblIncompleteILTModuleDetails
(
	Module_Id int,
	Module_Type int
)

CREATE TABLE #tblAccessibleModules  
(  
 moduleId INT,
 moduleType INT,
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC  
 dueDate DATETIME,
 lastAccessedOn DATETIME, 
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT
);  

CREATE TABLE #tblSPModules 
(  
 moduleId INT,
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT
); 

CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME, 
 lastAccessedOn DATETIME,
 enrolledOn DATETIME ,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT
);  

CREATE TABLE #tblILTModules  
( 
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT
);

CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME ,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT
); 

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

insert into #tblIncompleteModuleIds
select Module_Id from Module_Audiences where User_Id = @userId and Is_Complete = 0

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

insert into #tblIncompleteSPModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_Metadata,Module_Due_Date from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 1 and Module_State IN (2,4)

insert into #tblIncompleteLiveModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_State,Module_Metadata from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 2

insert into #tblIncompleteMoocModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 3

insert into #tblIncompleteILTModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 4 and Module_State IN (2,4,3)

Insert Into #tblSPModules
 Select ma.Module_Id, 
 Incomp.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on AS lastAccessedOn,
 ma.Published_On as enrolledOn,
 m.Is_Retired as isRetired,
 m.Removed_On as removedOn,
 m.Version_Number as versionNumber
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 join Modules m on m.Module_ID = ma.Module_ID
 where 
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
		 ISJSON(Incomp.Module_Metadata) = 0   
		 OR 
			(
			(Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' AND LEN(Incomp.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  Incomp.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)
AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END

Insert Into #tblLiveModules  
Select ma.Module_Id,  
 Incomp.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (Incomp.Module_Metadata IS NOT NULL AND LEN(Incomp.Module_Metadata) > 0) AND  
  ISJSON(Incomp.Module_Metadata) > 0 AND   
  (JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn ,
 CAST(0 AS BIT) as isRetired,
 null AS removedOn,
  m.Version_Number as versionNumber
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
 join Modules m on m.Module_ID = ma.Module_ID
 where 
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
 ISJSON(Incomp.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(Incomp.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(Incomp.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' 
    AND LEN(Incomp.Module_Metadata) > 0)   
    AND ISJSON(Incomp.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND Incomp.Module_State = 1 
    )  
   ))
   AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn,
	m.Is_Retired as isRetired,
	m.Removed_On as removedOn,
	m.Version_Number as versionNumber
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 join Modules m on m.Module_ID = ma.Module_ID
 where  ma.User_Id = @userId
 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
  
Insert Into #tblILTModules 
select Module_Id,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber from
(
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     CASE 
		WHEN(ma.Last_Accessed_On IS NOT NULL AND ma.Last_Accessed_On > ma.Updated_On) 
			THEN ma.Last_Accessed_On
		ELSE 
			ma.Updated_On
	 END as lastAccessedOn,
     ma.Published_On as enrolledOn,
	  CAST(0 AS BIT) as isRetired,
	  null as removedOn,
	  m.Version_Number as versionNumber,
	  ROW_NUMBER() OVER (Partition by Incomp.Module_Id order by Incomp.Module_Id)rn
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  join Modules m on m.Module_ID = Incomp.Module_ID
  where 
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
		  (  
		   cmu.isSurveyAvailable = 1 AND 
		   cmu.isSurveyAttended = 0 AND  
		   cmu.Attendance_status = 'present'
		  ) 
		 ))
	 )
	 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
	)a where rn = 1

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT
);  

INSERT INTO #allModulesToFilter
SELECT *
FROM (
	select * from #tblSPModules
	union
	select * from #tblLiveModules
	union
	select * from #tblILTModules
	union
	select * from #tblMoocModules
) AS allModules
WHERE (
    @isContentRetirementEnabled <> 1 OR
    ISNULL(isRetired, 0) <> 1 OR
    DATEDIFF(SECOND, GETUTCDATE(), removedOn) > 0
);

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


--Programs FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT p.Program_Name,p.Program_Id,'programs',Count(Module_ID) 
FROM Skills as s
JOIN Programs p on s.Program_Id = p.Program_Id
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY p.Program_Name,p.Program_Id;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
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
IF(@excludePastDueModules = 0 AND @tmpCount>0)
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
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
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

--Program Ids
DECLARE @tblFilterProgramIds table(Program_Id int);
IF (@programs IS NOT NULL and LEN(@programs) > 0)
BEGIN
	insert into @tblFilterProgramIds SELECT Item FROM UTIL_SplitString(@programs,',');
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
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	

IF(@programs IS NOT NULL and LEN(@programs) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Program_Id IN (Select Program_Id from @tblFilterProgramIds));	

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
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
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

SET @selfPacedModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 1);
SET @liveModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 2);
SET @moocModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 3);
SET @iltModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 4);

--Filtering Module types after fetching module types count
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

SET @selfPacedModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 1);
SET @liveModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 2);
SET @moocModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 3);
SET @iltModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 4);

--Filtering Module types after fetching module types count
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Deleting Filtered values from #@tblFilterModuleTypes
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);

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
  Select * from #tblILTModules  Order By lastAccessedOn DESC, enrolledOn DESC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn DESC, enrolledOn DESC;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules order by lastAccessedOn DESC, enrolledOn DESC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
 Select * from #tblAccessibleModules order by lastAccessedOn DESC, enrolledOn DESC   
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
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber)  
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
 Started_on as startedOn,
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
 Module_Image_URL as imageUrl, 
 Module_Cost AS moduleCost,
 CASE 
      WHEN Is_Retired = 1 AND DATEDIFF(DAY,GETUTCDATE(), Removed_On) >= 0 THEN 1 
      ELSE 0 
 END AS isRetired,
 Removed_On AS removedOn,
 Version_Number AS versionNumber
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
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
from #tblFinalResult 
ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 4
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
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0,
	@fetchCountByStatus BIT = 0,
	@primaryTags NVARCHAR(MAX) = null,
	@secondaryTags NVARCHAR(MAX) = null,
	@userIds NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null,
	@isMyPeopleReport BIT = 0,
	@fetchDistinctBatchUsersCount BIT = 0,
	@teamFilterIds nvarchar(MAX)= null,
	@isLearnerLevelReport BIT = 0,
	@skillIds NVARCHAR(MAX) = null,
	@isExternalApi bit = 0,
	@versionFilterNumbers NVARCHAR(MAX) = null,
	@fetchLatestVersions bit = 0

AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblUserBatches
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts
--DROP TABLE IF EXISTS #tblModuleJourneyNames
--DROP TABLE IF EXISTS #tblModuleAssesmentCount
--DROP TABLE IF EXISTS #tblModuleAudienceBatchMeta
-- DROP TABLE IF EXISTS #tblMaxModuleVersionIds
-- DROP TABLE IF EXISTS #tblModuleVersions

DECLARE @Query AS NVARCHAR(MAX) = null
DECLARE @iltDetailsQuery NVARCHAR(MAX) = null 
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = null 
DECLARE @batchDetailsQuery NVARCHAR(MAX)  = null
DECLARE @OrderByQuery AS NVARCHAR(MAX)  = null
DECLARE @moduleAudienceFilter NVARCHAR(MAX)  = null
DECLARE @timeZone VARCHAR(50)  = null
DECLARE @fullDayHours DECIMAL = null
DECLARE @dateType NVARCHAR(30) = null
DECLARE @moduleDetails NVARCHAR(MAX)  = null
DECLARE @timeSpentDetails NVARCHAR(MAX) = null

DECLARE @ColumnEncrytpionEnabled BIT = null
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @isContentRetirementEnabled BIT = ISNULL((
	SELECT 
		1 
	FROM Application_Settings
	Where setting_id = 33 AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0)


DECLARE @isJourneyFlow BIT = 0
IF @journeyId is not null
BEGIN
	SET @isJourneyFlow = 1
END

SET @iltDetailsQuery  = ''
SET @iltActivityDetailsQuery  = ''
SET @batchDetailsQuery  = ''
SET @OrderByQuery   = ''
SET @moduleAudienceFilter  = ''
SET @timeZone  = (select Setting_Value from Application_Settings where Setting_Id = 13)
SET @fullDayHours  = 8;
SET @moduleDetails  = ''


SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)
DECLARE @displayTime BIT  = null
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX) = null
DECLARE @ModuleAttributes AS NVARCHAR(MAX) = null
DECLARE @applyDateFilterOn NVARCHAR(MAX)  = null
SET @applyDateFilterOn  = ''

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX) = null
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX) = null
DECLARE @ManagerColumnName AS NVARCHAR(MAX) = null
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX) = null
DECLARE @ManagerTableColumns AS NVARCHAR(MAX) = null
DECLARE @SelectColumns NVARCHAR(MAX)  = null

DECLARE @enableSessionsForBatches BIT = null
DECLARE @externalTrainingEnabled BIT = null
DECLARE @displayProgramCategory BIT  = null
DECLARE @isClassroomModulesExists BIT = null;
DECLARE @isVersionEnabled BIT = null;
SET @displayProgramCategory = 0
SET @isClassroomModulesExists = 0;
SET @isVersionEnabled = 0;

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasModuleAuthorId varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorId','[' + @moduleTerminology + ' Author Id]') 
declare @aliasModuleAuthorName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorName','[' + @moduleTerminology + ' Author Name]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration (mins)]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (mins)]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score Percentage]')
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
declare @aliasModuleDueDate varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleDueDate','[Due Date]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
declare @aliasVenuedetails varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'Venue','[Venue]')
declare @aliasModuleCost varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleCost','[Module Cost]')
declare @aliasIsRetired varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsRetired','[Retirement Status]')
declare @aliasVersionNumber varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'VersionNumber','[Version Number]')

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
SET @applyDateFilterOn = ''
IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) = null
SET @ModuleAudiencesTable =  'Module_Audiences'

IF(@moduleId is null and @moduleIds is null) AND ISNULL(@isReport, 0) = 0
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

CREATE TABLE #tblStatusCounts
(
	moduleId INT,
	totalUserCount INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX) = null
IF @isLearnerLevelReport = 0
BEGIN
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B
END

DECLARE @TableColumns NVARCHAR(MAX) = null
SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> '' AND @isLearnerLevelReport = 0
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
END

IF @fetchManagerDetails = 1 AND @isLearnerLevelReport = 0
BEGIN
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;

    SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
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
Result NVARCHAR(20)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000),
IsRetired bit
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
Batch_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
Batch_Id INT,
TotalCount INT
)

CREATE TABLE #tblMaxModuleVersionIds
(
	moduleId INT
)

CREATE TABLE #tblModuleVersions
(
	versionNumber INT
)

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.selfpacedModuleConfig.versionConfig') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 44) IS NOT NULL
BEGIN
	SELECT 
		@isVersionEnabled = ISNULL(JSON_VALUE(Setting_Value,'$.selfpacedModuleConfig.versionConfig.isVersionEnabled'),CAST(0 AS BIT))
	FROM Application_Settings 
	WHERE Setting_Id = 44
END


IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END


if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags,@skillIds

IF(@fetchLatestVersions = 1)
BEGIN
	INSERT INTO #tblMaxModuleVersionIds
	SELECT
		M.Module_Id AS moduleId
	FROM #tblFilteredModuleIds fmi
	INNER JOIN Modules M ON fmi.Module_Id = M.Module_ID
	INNER JOIN (
		SELECT
			MAX(Md.Version_Number) AS versionNumber,
			ISNULL(Md.Parent_Module_Id, Md.Module_Id) AS moduleId
		FROM Modules Md
		WHERE Md.Module_State IN (2, 4)
		GROUP BY ISNULL(Md.Parent_Module_Id, Md.Module_Id)
	) maxVersion ON (ISNULL(M.Parent_Module_Id, M.Module_Id) = maxVersion.moduleId) AND (maxVersion.versionNumber IS NULL OR M.Version_Number = maxVersion.versionNumber)
END

IF(@versionFilterNumbers IS NOT NULL)
BEGIN
	INSERT INTO #tblModuleVersions
	SELECT VALUE FROM STRING_SPLIT(@versionFilterNumbers,',')
END



CREATE TABLE #tblModuleAssesmentCount
(
	Module_Id INT,
	Assesment_Count INT
)

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4) AND (ISNULL(@fetchIltDetails, 0) = 0 OR ISNULL(@isExternalApi, 0 ) = 1)
BEGIN
	SET @isClassroomModulesExists = 1;
END
	
CREATE TABLE #tblUserBatches
(
	User_Id INT,
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT
)

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

SET @moduleAudienceFilter =
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
        ' where '
        + IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','')
        + IIF(@inProgress is not null, '(Is_Complete = 0 and ((Completion_Percentage > 0 and  Completion_Percentage < 100) or started_on is not null)) and','')
        + IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0 and started_on is null) and','')
        + IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
        + IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
        + IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
        (
                (Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
                or
                (Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
                or
                (Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
        )
        and ','')
        + IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
        (
                Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                or
                Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                or
                Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        )
        and ','')
        + IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
        (
                Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                or
                Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                or
                Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        ) and ','')
        + IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
        (
                ( ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
        )
        and ','')
        + IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
        (
                ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        )
        and ','')
        + IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
        (
                ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        ) and ','')
)
else
''
end

IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 1)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	' + @moduleAudienceFilter + ' and mb.Batch_Status <> 1
	'
	EXEC(@Query)
END


IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 0)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	' + @moduleAudienceFilter + ' and mb.Batch_Status <> 1
	'
	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT
		#tblUserBatches.User_Id,
		#tblUserBatches.Module_Id,
		batchId,
		Batch_Status
	FROM #tblUserBatches
	JOIN  ' + @ModuleAudiencesTable + ' ON  ' + @ModuleAudiencesTable + '.Module_ID = #tblUserBatches.Module_Id AND  ' + @ModuleAudiencesTable + '.User_Id = #tblUserBatches.User_Id
	CROSS APPLY 
	OPENJSON(Audience_Metadata,''$.additionalBatches'')
	WITH (
		batchId int ''$.batchId''
	)
	'
	EXEC(@Query)
END

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Mandatory_Learning.Learning_Item_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Journey_Mandatory_Learning.Learning_Item_Type = 1
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Mandatory_Learning.Learning_Item_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId and Journey_Mandatory_Learning.Learning_Item_Type = 1
END

IF @fetchAssesmentDetail = 1 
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
	inner join #tblFilteredUserIds on  ActivityScores_View.UserId = #tblFilteredUserIds.User_Id

	Insert Into #tblModuleAssesmentCount
	Select distinct
			tblIds.Module_Id,Count(1) over(Partition by tblIds.Module_Id)
			From #tblFilteredModuleIds tblIds
			Join Module_Activities_Mapping mam on mam.Module_ID = tblIds.Module_Id
			Join Activities a on a.Activity_ID = mam.Activity_ID 
			Where
			(a.Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(mam.Activity_Id) = 1
			or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
			group by JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId'),tblIds.Module_Id
			order by tblIds.Module_Id

END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Modules.Module_ID,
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
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Primary_Tag],
	(
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Secondary_Tag],
    CASE 
            WHEN Modules.Is_Retired = 1 AND (DATEDIFF(SECOND,GETUTCDATE(), Modules.Removed_On) ) < 0 THEN 1 
            ELSE 0 
    END AS [IsRetired]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @moduleDetails = N''+ IIF(@fetchIltDetails = 1, ' CASE WHEN Modules.Module_Type = 4 THEN Batch_Start_Date ELSE Completion_Due_Date end as ', '
Completion_Due_Date as ')+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)') +
'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',
'

SET @timeSpentDetails = N' case
							when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
							'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
								'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)')+
							'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
							else null end as ' + @aliasEstimatedDuration + ',
						   case
							when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time))
							when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
							when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
							'+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4 AND iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND (iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'') then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,1,1),0))',
							    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
							'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent)
							when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
							else null end as ' + @aliasTimeSpent + ','

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 1 OR @isLearnerLevelReport = 1 ,'', ' Users.User_Id as UserId, ') + '
' + IIF(@isLearnerLevelReport = 0 , ' User_Name as ' + @aliasUserName + ', ','') + '
' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
' + IIF(@isLearnerLevelReport = 0 ,' Display_Name as ' + @aliasUserDisplayName + ',  Email, ','') + '
' + IIF(@isLearnerLevelReport = 0 , 'case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', ','')
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' '
+IIF(ISNULL(@isReport,0) = 0, ' #tblFilteredModuleAndUserIds.Batch_Id as Batch_Id, ','') + ' '
+ IIF(@isClassroomModulesExists = 1 AND ISNULL(@fetchIltDetails, 0) = 0, 'Module_Name + CASE WHEN (Batch_Name is not null) then ''-'' + Batch_Name else '''' end', 'Module_Name') + ' as ' + @aliasModuleName + ', ' 
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', '
+IIF(ISNULL(@isReport,0) = 0,'Modules.Module_Cost as '+ @aliasModuleCost + ', ' , '') +
+IIF( @isVersionEnabled = 1,'Modules.Version_Number as '+ @aliasVersionNumber + ', ' , ' ' ) +
+ IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  
+ IIF(@journeyId IS NULL AND @isLearnerLevelReport = 0,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_Start_Date
			ELSE NULL
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ISNULL(Started_On,Published_On)
			when (Is_Complete = 0 and Completion_Percentage = 0)
			then NULL
			else
			Started_On
		END
	end
) 
as '+ @aliasStartedOn + ',', IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) else Started_On end as ' + @aliasStartedOn + ',', '')) + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 
' ' + @moduleDetails + '','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time)) 
 when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
 '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4 AND iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND ( iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'') then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,1,1),0))',
	'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
 'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent) 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
 else null end as ' + @aliasTimeSpent + ', ','')
 +IIF(ISNULL(@fetchModuleSpecificDetails,0) = 0 AND ISNULL(@fetchActivityAnalytics,0) = 0  AND @isMyPeopleReport = 1,''+@timeSpentDetails +'','')
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ', ','')
+ IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, ' case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Last_Accessed_On,Completed_On) else Last_Accessed_On end as ' + @aliasLatestActivityOn + ', ','')
+IIF(@journeyId IS NULL,IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN ''Completed''
			ELSE ''Not Started''
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ', ','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE CAST(Completion_Percentage as decimal(5,2)) END) as ','CAST(Completion_Percentage as decimal(5,2)) as ')  + @aliasCompletionPercentage + ', ','') + '
	' + IIF(@isContentRetirementEnabled = 1 AND @fetchModuleSpecificDetails = 1 , IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.IsRetired as ', '(CASE WHEN #tblModuleDetails.IsRetired = 1 THEN ''Retired'' ELSE ''Active'' END) as ') + @aliasIsRetired + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' Batch_Start_Date ','
Published_On ') + ' ELSE Published_On END as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchCompletionDetails = 1, 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_End_Date
			ELSE NULL END',' Completed_On') + ' ELSE Completed_On END as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, 

			IIF(ISNULL(@isReport,0) = 0,
							'Is_Complete as ',
								IIF(@fetchIltDetails = 1,
								'(
										CASE WHEN Modules.Module_Type = 4
											THEN
												CASE WHEN 
													iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND (iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'')
												THEN ''Yes''
												ELSE ''No''
											END
										ELSE
											case when Is_Complete = 1 then ''Yes'' else ''No'' end 
											end
									) AS ',
								'case when Is_Complete = 1 then ''Yes'' else ''No'' end AS ' )) + @aliasIsComplete + ', ','') +' 
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',ISNULL(#tblModuleAssesmentCount.Assesment_Count,0) as ' + @aliasAssesmentCount + ''+IIF(@isLearnerLevelReport = 0,', ISNULL(PassCount,0) as ' + @aliasPassCount + '',' ')+', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial + 
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner 
+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',', Instructors, InstructorIds as '+@aliasInstructorUserIds)
,'') + '
' + IIF(@fetchIltDetails = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
+ ', SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ', ' + @UdfSummaryColumnName,'') + '
' + IIF((@isReport = 1 AND @isLearnerLevelReport = 0 ) AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF (@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') + '
' + IIF (@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '')

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	batchStatus,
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
	end as ILTModuleType,
	isSurveyAttended
	from
	Classroom_Module_Users where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id ' + IIF(@isClassroomModulesExists = 1 AND ISNULL(@isReport, 0) = 0, ' and Batch_Id = #tblUserBatches.Batch_Id', '') + '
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
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 3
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
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	JSON_VALUE(Batch_MetaData,''$.venue'') as Venue '
	+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',
	'	,STRING_AGG(Display_Name,'','') as Instructors,
		STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds')
	+'
	from Module_Batches
	inner join #tblModuleAudienceBatchMeta on Module_Batches.Module_Id = #tblModuleAudienceBatchMeta.moduleId and Module_Batches.Batch_Id = #tblModuleAudienceBatchMeta.batchId and #tblModuleAudienceBatchMeta.userId =  ' + @ModuleAudiencesTable + '.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	#tblModuleAudienceBatchMeta.batchId = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Modules.Module_Id AS moduleId,
    COUNT( Users.User_Id) AS totalUserCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 1 AND  ' + @ModuleAudiencesTable + '.Completed_On IS NOT NULL THEN 1 ELSE 0 END) AS CompletedCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 0 AND ( ' + @ModuleAudiencesTable + '.Completion_Percentage > 0 OR (Modules.Module_Type = 1 AND  ' + @ModuleAudiencesTable + '.Started_On IS NOT NULL)) THEN 1 ELSE 0 END) AS InProgressCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 0 AND  ' + @ModuleAudiencesTable + '.Completion_Percentage = 0 AND (Modules.Module_Type <> 1 OR  ' + @ModuleAudiencesTable + '.Started_On IS NULL) THEN 1 ELSE 0 END) AS NotStartedCount
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join  ' + @ModuleAudiencesTable + ' on  ' + @ModuleAudiencesTable + '.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN  ' + @ModuleAudiencesTable + ' on  ' + @ModuleAudiencesTable + '.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on  ' + @ModuleAudiencesTable + '.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on  ' + @ModuleAudiencesTable + '.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	group by Modules.Module_id ';

if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@moduleDetailQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		inner join Modules ON Modules.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.Module_Id = #tblFilteredModuleIds.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id', '') + '
		' + @moduleAudienceFilter + '
		order by Module_Type, '+@ModuleAudiencesTable+'.Module_Id,'+@ModuleAudiencesTable+'.User_Id
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + 
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
		LEFT JOIN #tblModuleAssesmentCount on '+@ModuleAudiencesTable+'.Module_ID = #tblModuleAssesmentCount.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblUserBatches.Batch_Id', '') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId','SkillName'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + ' '
		end
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
		begin
			SET @Query = @Query 
			+ case when @fetchAssesmentDetail = 1 then
		' 
		OUTER APPLY
		(
			select
			COUNT
			(
				DISTINCT
				(
					case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
				)
			) as AssesmentCount,
			COUNT
			(
				DISTINCT
				(
					case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
				)
			) as PassCount,
				'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	' 	case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			 ELSE AVG(UserScorePercentage) 
		END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	',case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
		    ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
		END'
	else
	',null'
	end
	+
	' as AssesmentResult
			from
			Module_Activities_Mapping 
			INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
			LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND '+@ModuleAudiencesTable+'.User_ID = #tblActivityScoresView.UserId
			where Module_Id = Modules.Module_Id
			group by Module_Id
		) activityDetail '
		else
		' '
		end
		end

		SET @Query = @Query + ' '+
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		--+ REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') --Commenting this for because #tblModuleAudienceBatchMeta will be executed later.
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		IIF(@isClassroomModulesExists = 1, IIF(@moduleAudienceFilter <> '',' AND',' WHERE') + ' (Modules.Module_Type <> 4 OR (#tblUserBatches.User_Id IS NOT NULL)) ','') 
		+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, 
		 ' order by Users.Updated_On '  + ISNULL(@orderByType,'Asc') ,
		 ' order by '+' '
         + IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when (Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') 
		 + ISNULL(@orderByType,'Asc') + IIF(@orderBy IN ('AssesmentCount','PassCount','AverageScore','AssesmentResult'), ',Modules.Module_Id ','') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','')  )
		+ ' OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END


EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
		N'
			 insert into #tblUserManagerDetails
			Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
			(select * from
			(
				select 
				#tblFilteredModuleAndUserIds.User_Id,
				Manager_Type_Name as Manager_Type_Name,     
				User_Managers.Manager_Id as Manager_Id
				from #tblFilteredModuleAndUserIds
				left join User_Managers on #tblFilteredModuleAndUserIds.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Id) FOR Manager_Type_Name in (' + @managerColumnName + ')
			) as PivotTable) as p1
			JOIN
			(select * from
			(
				select 
				#tblFilteredModuleAndUserIds.User_Id,
				case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
				User_Managers.Manager_Id as Manager_User_Id
				from #tblFilteredModuleAndUserIds
				left join User_Managers on #tblFilteredModuleAndUserIds.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
			) as PivotTable) as p2
			ON p1.User_Id = p2.User_Id
		'
	EXEC(@Query)
END

------Changeing Classroom_Module_Users View to this for better performance------------
	
		Select M.module_Id as moduleId,MA.User_Id as userId,audMeta.batchId as batchId
		INTO #tblModuleAudienceBatchMeta
		from Module_Audiences MA
		join Modules M ON M.Module_ID = MA.Module_ID
		JOIN #tblFilteredModuleAndUserIds on MA.Module_ID = #tblFilteredModuleAndUserIds.Module_Id AND MA.User_Id = #tblFilteredModuleAndUserIds.User_Id
		cross apply 
		( 
			select 
			JSON_VALUE(Audience_Metadata,'$.batchId') as batchId			
			union  
			select  
			batchId
			from OPENJSON(Audience_Metadata,'$.additionalBatches') 
			with 
			( 
				batchId int '$.batchId'
			) 
		)as audMeta 
		WHERE M.Module_Type = 4

--------------------------------

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT User_Id from #tblFilteredModuleAndUserIdsWithDuplicates
	RETURN
END

IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
LEFT JOIN #tblModuleAssesmentCount on #tblModuleAssesmentCount.Module_Id = #tblFilteredModuleAndUserIds.Module_ID
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join  ' + @ModuleAudiencesTable + ' on #tblFilteredModuleAndUserIds.User_Id =  ' + @ModuleAudiencesTable + '.User_Id  and #tblFilteredModuleAndUserIds.Module_ID =  ' + @ModuleAudiencesTable + '.Module_Id'
ELSE 
'INNER join  ' + @ModuleAudiencesTable + ' on #tblFilteredModuleAndUserIds.User_Id =  ' + @ModuleAudiencesTable + '.User_Id  and #tblFilteredModuleAndUserIds.Module_ID =  ' + @ModuleAudiencesTable + '.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@isClassroomModulesExists = 1 AND ISNULL(@isReport, 0) = 0, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.User_Id = #tblFilteredModuleAndUserIds.User_Id AND #tblUserBatches.Module_Id = #tblFilteredModuleAndUserIds.Module_Id AND #tblUserBatches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(ISNULL(@fetchIltDetails, 0) = 0, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on  ' + @ModuleAudiencesTable + '.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	'   case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			ELSE
				AVG(UserScorePercentage) 
	  	END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	', case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
			ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
	    END'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND  ' + @ModuleAudiencesTable + '.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end

IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	set @OrderByQuery = 'order by Modules.Module_Type, #tblFilteredModuleAndUserIds.Module_Id, #tblFilteredModuleAndUserIds.User_Id ' + ISNULL(@orderByType,'Asc') 
END
ELSE
BEGIN
	IF (ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		set @OrderByQuery = 'order by Users.Updated_On ' + ISNULL(@orderByType,'Asc') 
	END
	ELSE
	BEGIN
		set @OrderByQuery = ' order by '+' '
		+ IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when(Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') + '
		'+ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ',' ')
	END
END


EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)

END


GO

---- End of Script 5

/****** Object:  StoredProcedure [dbo].[GetModulesBySearch]    Script Date: 10/01/2024 9:27:40 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetModulesBySearch]
(
	@userId INT,
    @skillId INT,
    @excludeSelfAuthoredModules BIT,
    @isTobeFiltered BIT,
    @isEmptyStringSearch BIT,
    @searchString NVARCHAR(MAX) = NULL,
    @searchStringsForKeywordComparison NVARCHAR(MAX) = NULL,
    @skillIds NVARCHAR(MAX) = NULL,
    @toExcludeEnrolledModules BIT
)
AS
BEGIN  
    DECLARE @liveModuleType INT = 2,
            @moduleStatePublished INT = 2,
            @moduleStateReopened INT = 4,
            @learnerContextType INT = 2;

    --DROP TABLE IF EXISTS #tblSkillIds, #tblSearchStrings, #tblSearchStringKeyWords;

    CREATE TABLE #tblSkillIds (
        skillId INT
    );

    CREATE TABLE #tblSearchStrings (
        searchString NVARCHAR(MAX)
    );

    CREATE TABLE #tblSearchStringKeyWords (
        searchString NVARCHAR(MAX)
    );

    INSERT INTO #tblSkillIds
    SELECT VALUE FROM OPENJSON(@skillIds) 
    WHERE ISJSON(@skillIds) = 1;

    INSERT INTO #tblSearchStrings
    SELECT LOWER(VALUE) FROM OPENJSON(@searchString)
    WHERE ISJSON(@searchString) = 1;

    INSERT INTO #tblSearchStringKeyWords
    SELECT LOWER(VALUE) FROM OPENJSON(@searchStringsForKeywordComparison) 
    WHERE ISJSON(@searchStringsForKeywordComparison) = 1;

    SELECT DISTINCT
        m.Module_Id AS moduleId,
        m.Module_State AS [state],
        m.Skill_Id AS skillId,
        s.Skill_Name AS skillName,
        m.Module_Author AS authorUserId,
        m.Module_Publish_Date AS publishDate,
        m.Module_Due_Date AS moduleDueDate,
        m.Module_Type AS moduleType,
        CAST(m.Average_Rating AS DECIMAL(18, 2)) AS rating,
        m.Module_Image_Url AS moduleImageUrl,
        m.Module_Activity_Count AS activityCount,
        m.Module_Est_Time AS estimatedTime,
        m.Module_Name AS [name],
        m.Version_Name AS versionName,
        m.Version_Number AS versionNumber,
        m.Parent_Module_Id AS parentModuleId,
        CAST((SELECT COUNT(1) FROM Module_Prerequisites WHERE Module_Id = m.Module_Id) AS INT) AS preRequisiteCount,
        CAST((SELECT COUNT(1) FROM Module_Audiences WHERE Module_Id = m.Module_Id AND Is_Complete = 1) AS INT) AS completedLearnersCount,
        CAST((SELECT COUNT(1) FROM Module_Audiences WHERE Module_Id = m.Module_Id) AS INT) AS allLearnersCount,
        CAST((SELECT count(1) FROM Skill_Users_Mapping WHERE Skill_Id = s.Skill_ID AND User_Id = @userId AND User_Context_Id = @learnerContextType) AS BIT) AS isEnrolledInSkill,
        CAST(ISNULL((SELECT Current_Competency_Level FROM Skill_Users_Mapping WHERE Skill_Id = s.Skill_ID AND User_Id = @userId AND User_Context_Id =2),0) AS INT) AS targetCompetencyLevel,
        m.Module_LessonId AS lessonId,
        m.Module_Metadata AS metaInformation,
        m.Module_Cost AS moduleCost,
        CAST(CASE WHEN m.Is_Retired = 1 THEN 1 ELSE 0 END AS BIT) AS isRetired,
        m.Removed_On AS removedOn,
        CASE WHEN ma.Module_Id IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END AS isEnrolledAlready,
        ISNULL(ma.Participation_Log, '') AS participationLog,
        ISNULL(ma.Audience_Metadata, '') AS audienceMeta,
        ma.Started_On AS startedOn,
        ISNULL(ma.Enrollment_Type, 0) AS enrollmentType,
        ma.Is_Complete AS isComplete,
        ma.Completed_On AS completedOn,
        ISNULL(ma.Completion_Percentage, 0) AS completionPercentage,
        ma.Completion_Due_Date AS completionDueDate,
        p.Program_Name AS programName,
        mdv.Discoverability_Settings AS discoverabilityData,
        ISNULL((SELECT
                    a.Activity_Name AS [name],
                    a.Activity_Type_ID AS activityType
                FROM Module_Activities_Mapping mam
                JOIN Activities a ON mam.Activity_ID = a.Activity_ID
                WHERE mam.Module_Id = m.Module_Id
                FOR JSON PATH
                ),'[]') AS activities
    FROM
        Modules m
    INNER JOIN Skills s ON s.Skill_Id = m.Skill_Id
    INNER JOIN Programs p ON p.Program_Id = s.Program_Id
    INNER JOIN Modules_Discoverability_View mdv ON mdv.Module_Id = m.Module_Id
    INNER JOIN (
        SELECT
            MAX(Md.Version_Number) as versionNumber,ISNULL(Md.Parent_Module_Id,Md.Module_Id) as moduleId
        FROM Modules Md
        GROUP By ISNULL(Md.Parent_Module_Id,Md.Module_Id)
    )maxVersion ON (ISNULL(m.Parent_Module_Id,m.Module_Id) = maxVersion.moduleId) AND (maxVersion.versionNumber IS NULL OR m.Version_Number = maxVersion.versionNumber)
    LEFT JOIN Module_Audiences ma ON ma.Module_Id = m.Module_Id AND ma.User_Id = @userId
    WHERE
        (m.Allow_Self_Enrollment = 1 OR ma.User_Id IS NOT NULL)
        AND (@excludeSelfAuthoredModules = 0 OR @isTobeFiltered = 0 OR m.Module_Author <> @userId)
        AND (
            1 = (
                CASE
                WHEN @isEmptyStringSearch = 1 THEN 1
                WHEN EXISTS (SELECT 1 FROM #tblSearchStrings WHERE m.Module_Description LIKE '%' + ISNULL(searchString, '') + '%') THEN 1
                WHEN EXISTS (SELECT 1 FROM #tblSearchStrings WHERE ISNULL(searchString, '') LIKE '%' + m.Module_Name + '%') THEN 1
                WHEN EXISTS (SELECT 1 FROM #tblSearchStringKeyWords WHERE ISNULL(m.Search_Keywords, '') LIKE '%' + searchString + '%') THEN 1
                WHEN EXISTS (SELECT 1 FROM module_tag_mapping mtm JOIN module_tags mt ON mt.Tag_Id = mtm.Module_Id
                    WHERE m.Module_ID = mtm.Module_Id AND @searchString LIKE '%' + ISNULL(mt.Tag_Name, '') + '%') THEN 1
                WHEN EXISTS (SELECT 1 FROM Activities a JOIN Module_Activities_Mapping mam ON a.Activity_ID = mam.Activity_ID
                    WHERE mam.Module_ID = m.Module_Id AND @searchString LIKE '%' + ISNULL(a.Activity_Name, '') + '%') THEN 1
                ELSE 0
                END
            )
        )
        AND (@skillId = 0 OR (@skillId = -1 AND 1 = (CASE WHEN EXISTS (SELECT 1 FROM #tblSkillIds WHERE #tblSkillIds.skillId = m.Skill_ID) THEN 1 ELSE 0 END)) OR m.Skill_ID = @skillId)
        AND (m.Module_Type = @liveModuleType OR m.Module_State = @moduleStatePublished OR m.Module_State = @moduleStateReopened)
        AND (@toExcludeEnrolledModules = 1 OR ma.Module_Id IS NULL);
END
GO

---- End of Script 6
CREATE OR ALTER  PROCEDURE [dbo].[GetModulesForTrainer]
     @skillId INT,
    @userId INT,
    @createdBy  NVARCHAR(500),
    @searchTextList  NVARCHAR(MAX),
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(50),
    @offset  INT,
    @limit INT
AS

BEGIN
	DECLARE @sqlquery NVARCHAR(MAX) 
        DECLARE @searchCount INT 
	DECLARE @totalCount INT
	DECLARE @relevantCount INT
	DECLARE @othersCount INT  
	DECLARE @onlyMeCount INT

	SET @sqlquery = ''
        SET @searchCount = 0 
	SET @totalCount = 0 
	SET @relevantCount = 0 
	SET @othersCount = 0 
	SET @onlyMeCount = 0 

	CREATE TABLE #tmpModule
	(
	     moduleId INT,
	     modulename NVARCHAR(150)
	)

	CREATE TABLE #tmpModuleIdToSearch
	(searchmoduleId INT)

	CREATE TABLE #tmpModuleIdRelevant
	(relevantmoduleId INT)

	CREATE TABLE #tmpModuleIdOthers
	(OthermoduleId INT)

	INSERT INTO #tmpModule
		SELECT module.Module_ID,module.Module_Name FROM MODULES module
		LEFT OUTER JOIN MODULES M ON M.Parent_Module_Id = module.Parent_Module_Id 
		AND module.Version_NUMBER < M.Version_Number
		WHERE module.Skill_ID = @skillId AND M.Module_Id IS NULL

    INSERT INTO #tmpModuleIdOthers
        SELECT DISTINCT module.Module_ID FROM #tmpModule tmpmodule 
        INNER JOIN Modules module
		ON module.Module_Author != @userId and module.Module_ID= tmpmodule.moduleId

	INSERT INTO #tmpModuleIdRelevant
		SELECT DISTINCT modulesaccessibility.Module_ID FROM #tmpModule 
		INNER JOIN Skill_Master_Modules_Accessibility_View modulesaccessibility 
		ON modulesaccessibility.User_Id = @userId AND modulesaccessibility.Skill_Id = @skillId
			AND #tmpModule.moduleId = modulesaccessibility.Module_ID	

	SET @totalCount = (SELECT COUNT(moduleId) FROM #tmpModule)
	SET @othersCount = (SELECT COUNT(OthermoduleId) FROM #tmpModuleIdOthers)
	SET @relevantCount = (SELECT COUNT(relevantmoduleId) FROM #tmpModuleIdRelevant)	
	SET @onlyMeCount = @totalCount-@othersCount

	IF(@createdBy = 'me')
	BEGIN
		DELETE FROM #tmpModule WHERE moduleId NOT IN
			(SELECT relevantmoduleId FROM #tmpModuleIdRelevant)
	END
	ELSE
	IF(@createdBy = 'onlyme') 
	BEGIN	                           
		DELETE FROM #tmpModule WHERE moduleId IN
			(SELECT othermoduleId FROM #tmpModuleIdOthers)
	END
	ELSE
	IF(@createdBy = 'others') 
	BEGIN	                           
		DELETE FROM #tmpModule WHERE moduleId NOT IN
			(SELECT othermoduleId FROM #tmpModuleIdOthers)
	END

	IF(0 <> LEN(@searchTextList))
	BEGIN	
		INSERT INTO #tmpModuleIdToSearch
		SELECT DISTINCT moduleId FROM 
		(
		SELECT DISTINCT Value as searchstring FROM STRING_SPLIT(@searchTextList,',') WHERE Value <> ''
		) SearchQuery
		INNER JOIN #tmpModule ON moduleName LIKE '%'+ SearchQuery.searchstring +'%' 

		SET @searchCount = (SELECT COUNT(searchmoduleId) FROM #tmpModuleIdToSearch)
		DELETE FROM #tmpModule WHERE moduleId NOT IN
			(SELECT searchmoduleId FROM #tmpModuleIdToSearch)
	END

	SELECT @totalCount as totalCount,@onlyMeCount as onlyMeCount,@relevantCount as relevantCount,@searchCount as searchCount,@othersCount as OthersCount
                          
	SET @sqlquery = '
		SELECT 
			module.Module_ID As moduleId,
			module.Module_Name As name,
			module.Updated_On As updatedOn,
			module.Module_State As state,
			module.Module_Type As moduleType,    
			module.Module_Author as author,
			module.Module_Author as authorUserId,
			CAST(module.Allow_Self_Enrollment AS BIT) as allowSelfEnrollment,
			module.Skill_ID  as skillId,
			module.Module_Due_Date as moduleDueDate,
			module.Module_Est_Time as estimatedTime,
			module.Module_LessonId as lessonId,
			module.Module_Description as description,
			module.Module_Activity_Count as activityCount,
			module.Module_Publish_Date as publishDate,
			module.Module_Image_URL as moduleImageUrl,
			module.Module_Metadata as metaInformation,
			module.Target_Competency_Level as targetCompetencyLevel,
			module.Provider_Meeting_Id as providerMeetingId,
			module.Version_Number as versionNumber,
			module.Version_Name as versionName,
			module.Parent_Module_Id as parentModuleId,
			CAST(IIF(EXISTS(Select 1 FROM #tmpModuleIdRelevant tmpRelevant WHERE tmpRelevant.relevantmoduleId = module.module_ID),1,0) AS BIT) as isAccessible,
			(Select Skill_CourseId from Skills where Skill_ID =  module.Skill_ID)  as skillCourseId,		
			(Select Display_Name  FROM Users where Users.User_Id = module.Module_Author) as authorName,
			(Select count(*) from Module_Audiences
				WHERE module_id = module.module_id) as allLearnersCount,
			(Select count(*) from Module_Audiences
				WHERE module_id = module.module_id and Is_Complete=1) as completedLearnersCount,
			(Select STRING_AGG(Modules.Module_Name,'','') from Modules INNER JOIN Module_Prerequisites modulePrerequistes ON Modules.module_id = modulePrerequistes.module_id WHERE modulePrerequistes.Prerequesite_Module_Id = module.module_ID) as prerequisiteToModulesList,
			(Select STRING_AGG(Modules.Module_Name,'','') from Modules INNER JOIN Module_Remedial_Courses moduleremedialcourses ON Modules.module_id = moduleremedialcourses.module_ID WHERE moduleremedialcourses.Remedial_Module_Id = module.module_ID ) as remedialToModulesList,	
			(Select Activities.Activity_ID as activityId, Activity_Type_ID as activityType, Activity_Meta_Information as metaInformation, Mapping_Meta_Data as mappingMetadata, Estimated_Duration as estimatedDuration, ISNULL(Activity_Volume,0) as volume FROM Module_Activities_Mapping INNER JOIN Activities ON Module_Activities_Mapping.Activity_ID = Activities.Activity_ID WHERE Module_Activities_Mapping.Module_ID = module.module_id 
				FOR JSON PATH, INCLUDE_NULL_VALUES  
			) as activitiesJson,
			(
				Select  
				Field_Id AS fieldId, 
				List_Item_Id AS listItemId
				FROM Module_User_Defined_Field_Associations WHERE
				Module_User_Defined_Field_Associations.Module_Id = module.module_id 
				FOR JSON PATH, INCLUDE_NULL_VALUES  
			) as moduleUdfMappingJson,
			(
				Select  
				Module_Tags.Tag_Id AS tagId, 
				Tag_Name AS tagName, 
				Is_Primary AS isPrimary
				FROM Module_Tag_Mapping INNER JOIN Module_Tags ON 
				Module_Tags.Tag_Id =  Module_Tag_Mapping.Tag_Id WHERE
				Module_Tag_Mapping.Module_Id = module.module_id 
				FOR JSON PATH, INCLUDE_NULL_VALUES  
			) as moduleTagMappingsJson,
			module.Module_Cost AS moduleCost
			FROM MODULES module INNER JOIN #tmpModule tmpModule ON
			module.module_ID = tmpmodule.moduleId
		'
		SET @sqlquery = @sqlquery + ' ORDER BY ' + 
							CASE WHEN @orderBy  = 'name'  THEN 'name'
							WHEN @orderBy  = 'recent'  THEN 'updatedOn'
							WHEN @orderBy  = 'modulestate'  THEN  
								-- Consider Republished(4) Module As Published(2) Module
								-- We are using the same module state 
									-- value(1) for both Scheduled (Live) and Draft (SPM)
									-- value(1) for both Scheduled (Live) and Draft (Live)
									-- value(2) for both Conculded and Published
								-- List the module in the order of "draft, scheduled, published, concluded, reopened"
								'CASE
									WHEN module.Module_State = 4 THEN 2
									WHEN
										Module.Module_Type = 2 AND 
										module.Module_State = 1 AND
										module.Module_Metadata is not null AND
										module.Module_Metadata <> ''''
									THEN 
										CASE
											WHEN JSON_VALUE(module.Module_Metadata, ''$.scheduledDate'') is null THEN 1.1		-- DRAFT
											WHEN JSON_VALUE(module.Module_Metadata, ''$.scheduledDate'') is not null THEN 1.2	-- SCHEDULED
											ELSE 1
										END
									WHEN Module.Module_Type = 2 AND module.Module_State = 2 THEN 2.1							-- CONCLUDED
									ELSE module.Module_State
								END'
							WHEN @orderBy  = 'moduletype'  THEN 'moduleType'
							ELSE 'name'
							END  + ' ' 
                    + ISNULL(@orderByType,'Asc')  
                            
        SET @sqlquery = @sqlquery + 
                            ' OFFSET ' + ISNULL(CAST(@offset as NVARCHAR(20)),'0') + ' ROWS ' +
						        IIF((ISNULL(CAST(@limit as NVARCHAR(20)),'20') != '-1'), 
                              ' FETCH NEXT ' + ISNULL(CAST(@limit as NVARCHAR(20)),'20') +' ROWS ONLY', '')
        EXEC(@sqlquery)		 

END
GO

---- End of Script 7
/****** Object:  StoredProcedure [dbo].[UpdateModuleDetails]    Script Date: 11/12/2023 07:43:51 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[UpdateModuleDetails]
(
	@moduleId INT,
	@moduleType INT,
	@moocPartnerId INT,
	@moduleIds NVARCHAR(MAX) ,
	@moduleName NVARCHAR(MAX) = NULL,
	@moduleDescription NVARCHAR(MAX) = NULL,
	@moduleMetaData NVARCHAR(MAX) = NULL,
	@moduleCost DECIMAL(18,2),
	@modulePrice DECIMAL(18,2) = NULL,
	@rewardPoint DECIMAL(18,2) = NULL,
    @leaderboardDetails NVARCHAR(MAX) = NULL,
    @discoverabilitySettings NVARCHAR(MAX) = NULL,
	@sessionIdentifier NVARCHAR(MAX) = NULL
)
AS
BEGIN  
    -- DROP TABLE IF EXISTS 
	-- #tblModuleIds,
	-- #tblPopulatedModulePrice,
	-- #tblUserPoints,
	-- #tblModuleTags,
	-- #tblModuleUdfMappings,
	-- #tblModuleAttributes

	CREATE TABLE #tblModuleIds
	(
		moduleId INT
	);

	CREATE TABLE #tblPopulatedModulePrice
	(
		modulePrice DECIMAL(18,2),
		rewardPoint DECIMAL(18,2)
	);

	CREATE TABLE #tblUserPoints
    (
		moduleId INT,
        userId INT,
        points DECIMAL(18,2)
    );

	CREATE TABLE #tblModuleTags
	(
		tagId INT
	);

	CREATE TABLE #tblModuleUdfMappings
	(
		fieldId INT,
		listItemId INT
	);

	CREATE TABLE #tblModuleAttributes
	(
		attributeId INT,
		attributeValue NVARCHAR(MAX),
	)

	DECLARE @anyUserCompletedModule BIT,
            @eventIdentifier NVARCHAR(MAX),
            @leaderboardPoints DECIMAL(18,2) = 0,
            @leaderboardEventName NVARCHAR(MAX) = NULL,
            @isSelfEnrollmentAllowed BIT = 0,
            @competencyLevel INT,
            @searchKeyWords NVARCHAR(MAX) = NULL,
            @moduleTags NVARCHAR(MAX) = NULL,
            @udfValues NVARCHAR(MAX) = NULL,
            @moduleAttributeValues NVARCHAR(MAX) = NULL,
			@existingLeaderboardPoints  DECIMAL(18,2),
			@versionSetting NVARCHAR(MAX);


    -- Extract values from JSON and update variables
    IF ISJSON(@leaderboardDetails) = 1
    BEGIN
         SET @leaderboardPoints = CAST(JSON_VALUE(@leaderboardDetails, '$.points') AS DECIMAL(18,2));
         SET @leaderboardEventName = CAST(JSON_VALUE(@leaderboardDetails, '$.eventName') AS NVARCHAR(MAX));
    END
    
    SELECT
        @isSelfEnrollmentAllowed = ds.isSelfEnrollmentAllowed,
        @competencyLevel = ds.competencyLevel,
        @searchKeyWords = ds.searchKeyWords,
        @moduleTags = ds.moduleTags,
        @udfValues = ds.udfValues,
        @moduleAttributeValues = ds.moduleAttributeValues
        FROM OPENJSON(@discoverabilitySettings)
        WITH (
            isSelfEnrollmentAllowed BIT '$.isSelfEnrollmentAllowed',
            competencyLevel INT '$.competencyLevel',
            searchKeyWords NVARCHAR(MAX) '$.searchKeyWords',
            moduleTags NVARCHAR(MAX) '$.moduleTags' AS JSON,
            udfValues NVARCHAR(MAX) '$.udfValues' AS JSON,
            moduleAttributeValues NVARCHAR(MAX) '$.moduleAttributeValues' AS JSON
        ) ds
    WHERE ISJSON(@discoverabilitySettings) = 1;

	SELECT 
		@versionSetting = mm.versionSetting
	FROM OPENJSON(@moduleMetaData)
	WITH (
		versionSetting NVARCHAR(MAX) '$.versionSetting' AS JSON
	) AS mm
	WHERE ISJSON(@moduleMetaData) = 1;

	INSERT INTO #tblModuleIds
		SELECT 
			m.Module_Id
		FROM Modules m
        CROSS APPLY OPENJSON(@moduleIds)
        WITH(
            moduleId INT '$'
        ) AS mi
        WHERE mi.moduleId = m.Module_Id

	-- get the existing leaderboard points before updation , it is used to update the neccessary Leaderboard_Logs
    SET @existingLeaderboardPoints = (
		SELECT 
			ISNULL(Points,0)
		FROM Leaderboard_Points_Overrides 
		WHERE Event_Entity_Id = @moduleId 
		AND Event_Name = @leaderboardEventName
	);
	
	-- update the basic module details for all module versions  
	UPDATE m
		SET m.Module_Name = @moduleName,
			m.Module_Description = @moduleDescription,
            m.Updated_On = GETUTCDATE(),
			m.Module_Metadata = JSON_MODIFY(m.Module_Metadata,'$.versionSetting',JSON_QUERY(@versionSetting))
	FROM Modules m
	JOIN #tblModuleIds tmd ON tmd.moduleId = m.Module_Id

	-- update specific module details for current version only
	UPDATE m 
		SET m.Module_Metadata = @moduleMetaData,
			m.Module_Cost = @moduleCost,
			m.Allow_Self_Enrollment = @isSelfEnrollmentAllowed,
			m.Target_Competency_Level = @competencyLevel,
			m.Search_Keywords = @searchKeyWords
	FROM Modules m
	WHERE m.Module_Id = @moduleId

    --Wallet budget update logic    
	IF @rewardPoint IS NOT NULL OR @modulePrice IS NOT NULL
	BEGIN
		-- Populate module pricing values
		INSERT INTO #tblPopulatedModulePrice (modulePrice, rewardPoint)
		SELECT
			COALESCE(
				(CASE WHEN Module_Id = @moduleId THEN Cost_Per_Module END),
				(CASE WHEN Provider_Type = @moocPartnerId AND Module_Type = @moduleType THEN Cost_Per_Module END),
				(CASE WHEN Module_Type = @moduleType THEN Cost_Per_Module END)
			) AS modulePrice,
			COALESCE(
				(CASE WHEN Module_Id = @moduleId THEN Completion_Reward END),
				(CASE WHEN Provider_Type = @moocPartnerId AND Module_Type = @moduleType THEN Completion_Reward END),
				(CASE WHEN Module_Type = @moduleType THEN Completion_Reward END)
			) AS rewardPoint
		FROM 
			Wallet_Budget_Breakup
		WHERE 
			Module_Id = @moduleId
			OR (Provider_Type = @moocPartnerId AND Module_Type = @moduleType)
			OR Module_Type = @moduleType 
		
		-- update or insert the wallet budget table if populated moduleprice or rewardpoint are different from the user input
		IF EXISTS (SELECT 1 FROM #tblPopulatedModulePrice WHERE @rewardPoint <> rewardPoint OR @modulePrice <> modulePrice)
		BEGIN
			IF EXISTS ( SELECT 1 FROM Wallet_Budget_Breakup WHERE Module_Id = @moduleId )
			BEGIN
				UPDATE wbb 
					SET wbb.Cost_Per_Module = @modulePrice,
					wbb.Completion_Reward = @rewardPoint,
					wbb.Updated_Session_Id = @sessionIdentifier,
					wbb.Updated_On = GETUTCDATE()
				FROM Wallet_Budget_Breakup wbb
				WHERE wbb.Module_Id = @moduleId 
			END
			ELSE
			BEGIN 
				INSERT INTO Wallet_Budget_Breakup (Cost_Per_Module, Completion_Reward, Created_On, Module_Id, Updated_Session_Id, Updated_On) 
				VALUES (@modulePrice, @rewardPoint, GETUTCDATE(), @moduleId, @sessionIdentifier, GETUTCDATE())
			END
		END
	END

	--update leaderboard points and logs
	IF @leaderboardPoints >= 0 AND @leaderboardEventName IS NOT NULL
	BEGIN
		IF EXISTS ( SELECT 1 FROM Leaderboard_Points_Overrides WHERE Event_Entity_Id = @moduleId AND Event_Name = @leaderboardEventName)
		BEGIN
			UPDATE Leaderboard_Points_Overrides
				SET Points = @leaderboardPoints, Updated_On = GETUTCDATE()
			WHERE Event_Entity_Id = @moduleId AND Event_Name = @leaderboardEventName
		END
		ELSE
		BEGIN 
			INSERT INTO Leaderboard_Points_Overrides(Event_Entity_Id, Event_Name, Points, Updated_On)
			VALUES (@moduleId, @leaderboardEventName, @leaderboardPoints, GETUTCDATE());
		END
		
		IF @existingLeaderboardPoints <> @leaderboardPoints
		BEGIN
			SET @anyUserCompletedModule = 
				CASE 
					WHEN EXISTS (
						SELECT 1
						FROM Module_Audiences ma
						WHERE ma.Module_Id = @moduleId
						AND ma.Is_Complete = 1
					)
					THEN 1
					ELSE 0
				END;
			
			SET @eventIdentifier =
				CASE WHEN @leaderboardEventName = 'selfPacedModuleCompletion' THEN 'onSelfPacedModuleCompleted'
				     WHEN @leaderboardEventName = 'classroomModuleCompletion' THEN 'onClassroomModuleCompletion'
				END;

            IF @anyUserCompletedModule = 1
            BEGIN
                UPDATE ll 
                	SET ll.Points_Earned = @leaderboardPoints 
                FROM Leaderboard_Log ll 
                WHERE ll.Event_Entity_Id = @moduleId 
				AND ll.Event_Identifier = @eventIdentifier
                
                INSERT INTO #tblUserPoints(userId,points)
                SELECT 
                    L.User_Id, SUM(Points_Earned) AS Points
                FROM Leaderboard_Log L
                JOIN Module_Audiences ma  ON ma.User_Id = L.User_Id
				WHERE ma.Module_Id = @moduleId
                GROUP BY L.User_Id

                UPDATE L 
                SET Score = tup.points,
                Available_Points = (tup.points - L.Redeemed_Points),
                Updated_On = GETUTCDATE()
                FROM Leaderboard L 
                JOIN #tblUserPoints tup ON tup.userId = L.User_Id
            END		
		END
	END

	--checkAndSaveModuleTags
    IF ISJSON(@moduleTags) = 1
    BEGIN
        INSERT INTO #tblModuleTags
		SELECT 
			mtm.tagId
		FROM OPENJSON(@moduleTags) 
		WITH( tagId INT )mtm;

        DELETE mtm
        FROM Module_Tag_Mapping mtm
		WHERE mtm.Module_Id = @moduleId;

        INSERT INTO Module_Tag_Mapping (Tag_Id, Module_Id, Updated_On)
        SELECT
            tmt.tagId AS Tag_Id,
            @moduleId AS Module_Id,
            GETUTCDATE() AS Updated_On
        FROM #tblModuleTags tmt
    END

	--saveModuleUdfMapping
    IF ISJSON(@udfValues) = 1
    BEGIN 
        INSERT INTO #tblModuleUdfMappings 
        SELECT
            mudf.fieldId, mudf.listItemId
        FROM OPENJSON(@udfValues) 
        WITH(
            fieldId INT,
            listItemId INT
        )mudf
		WHERE mudf.listItemId <> 0;

        DELETE mudf
        FROM Module_User_Defined_Field_Associations mudf
		WHERE mudf.Module_Id = @moduleId

        INSERT INTO Module_User_Defined_Field_Associations (Field_Id, Module_Id, List_Item_Id, Updated_On)
        SELECT 
            tmum.fieldId, @moduleId, tmum.listItemId, GETUTCDATE()
        FROM #tblModuleUdfMappings tmum
    END

	--save module attributes
    IF ISJSON(@moduleAttributeValues) = 1
    BEGIN 
        INSERT INTO #tblModuleAttributes (attributeId, attributeValue)
            SELECT
				mav.attributeId,
                mav.attributeValue
            FROM OPENJSON(@moduleAttributeValues) 
            WITH(
                attributeId INT,
                attributeValue NVARCHAR(MAX)
            )mav;

        DELETE mav
        FROM Module_Attribute_Values mav
        WHERE mav.Module_Id = @moduleId 

        INSERT INTO Module_Attribute_Values (Module_Id, Attribute_Id, Attribute_Value, Updated_On)
            SELECT 
                @moduleId,
                tma.attributeId,
                tma.attributeValue,
                GETUTCDATE()
            FROM #tblModuleAttributes tma
    END
END
GO

---- End of Script 8


/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[Modules_View]
GO
/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[Modules_View] AS      

SELECT 
  P.Program_Id,    
  P.Program_name,    
  M.Skill_Id,    
  S.Skill_Name,    
  M.Module_Id,    
  LOWER(M.Module_Name) AS Module_Name,    
  Module_Description,    
  LOWER(MT.Type_Name) AS Module_Type,  
  M.Search_Keywords,
  M.Search_Priority,
  M.Target_Competency_Level,
  M.Module_State,
  M.Parent_Module_Id,
  M.Version_Number,
  M.Version_Name,
  CASE
  when M.Module_Type=3  THEN     
	   (SELECT  Partner_Name FROM MOOC_PARTNERS     
	   WHERE Partner_Id in (SELECT Partner_Id from MOOC_Course_Catalog    
	   where MOOC_Course_ID = M.Module_LessonId))      
  WHEN M.Module_Type=1 and ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' THEN     
   isnull((Select Partner_Name from MOOC_Partners where Partner_Id = JSON_VALUE(M.Module_Metadata,'$.moduleCourseType')), isnull(MT.pluralForm, MT.type_name))
  ELSE isnull(MT.pluralForm, MT.type_name)
  END AS Partner_Name,
  cpmv.Provider_Id,
  U.UDF_Associations AS UDF_Associations,
  MF.UDF_Fields_With_Restriction AS UDF_Fields_With_Restriction,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 AND JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		0
	ELSE
		1
	END AS Check_Learner_Discoverability, 
  MTAG.Module_Tags,
  MTAG.Primary_Module_Tags,
  MTAG.Secondary_Module_Tags,
  CASE
  --2. It is either a Live Module or published Live/selfpaced Module having Allow_Self_Enrollment set to true
  WHEN ( M.Module_Type = 2 or (M.Module_State in (2,4))) and M.Allow_Self_Enrollment = 1 THEN
	1
  ELSE 0
  END AS Is_Learner_Searchable,
  CASE 
  WHEN M.Module_Type = 2 AND 
	   (M.Module_Metadata IS NOT NULL AND LEN(M.Module_Metadata) > 0) AND ISJSON(M.Module_Metadata) > 0  AND ISNULL(JSON_VALUE(M.Module_Metadata,'$.scheduledDate'), '') != ''
  THEN 1
  ELSE 
	CASE 
	WHEN M.Module_State in (2,4) THEN 
	1
	ELSE 0
	END
  END 	AS Is_Trainer_Searchable,		
  (
	select concat('[', string_agg(module_dates, ','), ']') from (
		select distinct  
			CASE
			WHEN Batch_Start_date is null and Batch_End_Date is not null THEN
				concat('"',FORMAT(Batch_End_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is not null and Batch_End_Date is null THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is null and Batch_End_Date is null THEN
				null
			WHEN FORMAT(Batch_Start_date, 'yyyyMM') = FORMAT(Batch_End_date, 'yyyyMM') THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			ELSE
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM') ,'"')
			END as Module_Dates,
			Module_Id
		from module_batches
		where module_id = M.module_id
	) MD group by module_id
  ) Module_Dates,
  M.Updated_On,
  CASE
  WHEN B.Batch_Count is null AND M.Module_Type = 4 THEN
	datefromparts(1970, 1, 1)
  WHEN B.Batch_End_Date_Count != B.Batch_Count AND M.Module_Type = 4 THEN
	null
  ELSE
	B.Batch_End_Date
  END AS Batch_End_Date,
  M.Module_Author,
  isnull(ma.Self_Enrollment_Count, 0) Self_Enrollment_Count,
  CASE WHEN (M.Module_Type = 1 AND M.Module_State NOT in (2,4)) -- To filter out the re-opened / draft modules for the enrolled users setting this as NULL
  THEN NULL
  ELSE 
  ma.Enrolled_User_Ids END as Enrolled_User_Ids,
  CASE
  -- other than MOOC courses all will have multi lingual activities
  WHEN M.Module_Type != 3 THEN
	(
		select concat('[', ISNULL(string_agg(concat('"',ISNULL(ActivityLanguages.language_code, 'en'),'"'), ','), '"en"'), ']') from
		(
			select distinct JSON_VALUE(mapping_meta_data, '$.contentLanguage') language_code from Module_Activities_Mapping 
			where module_id = M.Module_ID
		) as ActivityLanguages
	)
  WHEN ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' AND ISJSON(ltrim(rtrim(isnull(M.Module_Metadata, '')))) = 1 THEN
	concat('["', isnull(JSON_VALUE(M.Module_Metadata, '$.language'), 'en'), '"]')
  ELSE
	'["en"]'
  END AS Languages,

  CASE 
  WHEN m.Module_Type = 1 or m.Module_Type = 3 THEN 
	cast(NULLIF(Module_Est_Time,0) as float)
  WHEN m.Module_Type = 4 THEN 
	cast(B.Estimated_Duration as float)
  WHEN m.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN 
	cast(NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'), JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0) as float)
  ELSE 
	null 
  END as Estimated_Duration,

  CASE 
  WHEN m.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN  -- for Live take the session scheduled date
	cast(JSON_VALUE(m.Module_Metadata, '$.scheduledDate') as datetime2)
  WHEN m.Module_Type = 4 THEN --for ILT module take the latest batch date
	ISNULL(B.Batch_Start_date, B.Batch_End_date)
  ELSE
	m.Module_Publish_Date
  END as Module_Publish_Date,

  CASE
  WHEN m.Module_Type = 1 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN
	--check if lock due date is enabled
	IIF((CAST(ISNULL(JSON_VALUE(m.Module_Metadata, '$.isFixedDueDate'), 0) as bit) = 1 AND CAST(ISNULL(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded'),0) as bit) = 1), m.Module_Due_date, null)
  ELSE
	null
  END as Fixed_Due_Date,
  M.Is_Retired,
  M.Removed_On

FROM Modules M
INNER JOIN Content_Providers_Modules_View cpmv on cpmv.Module_ID = M.Module_ID
INNER JOIN Skills S on S.Skill_ID = m.Skill_Id
INNER JOIN Programs p on S.Program_Id = P.Program_Id
INNER JOIN (
	--For all modules versionNumber,ParentModuleId will not be null
	SELECT
		MAX(Md.Version_Number) as versionNumber, MAX(Md.Module_Id) as moduleId
	FROM Modules Md
	WHERE 
		(
			--For selfpaced module, if versioned then azure index will be updated only for latest published module 
			Md.Module_Type = 1
			AND ISJSON(ISNULL(md.Module_Metadata, '')) > 0
			AND (
					CAST(ISNULL(JSON_VALUE(md.Module_Metadata,'$.versionSetting.isVersionEnabled'),0) AS BIT) = 0
				OR 
					CAST(ISNULL(JSON_VALUE(md.Module_Metadata,'$.versionSetting.isVersionEnabled'),0) AS BIT) = 1
					AND 
					(
						Md.Module_State IN (2, 4)
						OR CAST(JSON_VALUE(md.Module_Metadata,'$.isReopened') AS BIT) = 1
					)
			)
		)
		OR 
		(	--For other type modules (not self-paced)
			Md.Module_type <> 1
		)
	GROUP By ISNULL(Md.Parent_Module_Id,Md.Module_Id)
)maxVersion ON (M.Module_Id = maxVersion.moduleId) AND (maxVersion.versionNumber IS NULL OR M.Version_Number = maxVersion.versionNumber)
left join (
	select module_id,
	concat('[', string_agg(CONCAT('"',field_id,':', list_item_id,'"'), ','), ']') UDF_Associations
	from Module_User_Defined_Field_Associations
	group by module_id
) U on M.Module_ID = U.Module_Id 
LEFT JOIN (
	select module_id, concat('[', string_agg(concat('"',field_id,'"'), ','), ']') UDF_Fields_With_Restriction from 
	(
		select distinct field_id, module_id from Module_User_Defined_Field_Associations
	) Module_Field_With_Restriction
	group by module_id
) MF on M.Module_Id = MF.Module_id
LEFT JOIN (
	select	module_id, 
			concat('[', string_agg(CONCAT('"', MT.Tag_Id,'"'), ','), ']') Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, CONCAT('"', MT.Tag_Name,'"'), null), ','), ']') Primary_Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, null, CONCAT('"', MT.Tag_Name,'"')), ','), ']') Secondary_Module_Tags
	from Module_Tag_Mapping MTM
	join Module_Tags MT on MT.Tag_Id = MTM.Tag_id
	group by module_id
) MTAG on M.Module_Id = MTAG.Module_Id
LEFT JOIN (
	select modules.Module_Id, 
		max(batch_end_date) Batch_End_Date, 
		max(batch_start_date) Batch_Start_Date,
		count(*) batch_count,
		count(batch_end_date) batch_end_date_count,
		(sum(NULLIF(dbo.GetEstimatedDurationForClassroom(modules.Module_Id, batch_id, tzone.[value],cast(fdhrs.[value] as varchar(10))),0)) / count(1)) Estimated_Duration
	from module_batches, modules 
	left join (
		select setting_value [value] from Application_Settings where Setting_Id = 13
	) tzone on 1 = 1
	left join (
		select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) [value] from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0
	) as fdhrs on 1 = 1
	where module_batches.module_id = modules.module_id
	and module_type = 4
	and Batch_Status in (
		2, --published
		3, --completed
		4 --republished
	)
	group by modules.Module_Id
) B on M.Module_Id = B.Module_Id
inner join (
	select en_terminology.*, MT.* from (
		select Type_Id, Type_Name,
		CASE
			WHEN TYPE_ID = 1 THEN
				'term_selfpaced_module'
			WHEN TYPE_ID = 2 THEN
				'term_live_module'
			WHEN TYPE_ID = 3 THEN
				'term_mooc_module'
			WHEN TYPE_ID = 4 THEN
				'term_classroom_module'
			END as item_identifier
		from constants_module_types ) MT
	left join (
		select en_terminology.* from Organization_Information O
		cross apply
		openjson(O.terminology_information) as terminologies
		cross apply 
		openjson(terminologies.[value]) 
		with (
			itemIdentifier nvarchar(200),
			itemName nvarchar(200),
			pluralForm nvarchar(200)
		) as en_terminology
		where [key] = 'en'
	) as en_terminology on MT.item_identifier = en_terminology.itemIdentifier
) MT on M.Module_Type = Mt.Type_Id
left join (
	select sum(
			 case 
			 when Enrollment_Type = 2 then
				1
			 else 0 end
			) Self_Enrollment_Count, 
		   Module_Id,
		   -- casting has to be done if not then 
		   -- EntityFramework takes the maximum length of column values
		   -- instead of taking varchar(MAX)
		   concat('[', string_agg(concat('"', cast(User_Id as nvarchar(max)), '"'), ','), ']') Enrolled_User_Ids,
		   max(Audience_Metadata) Audience_Metadata
	from Module_Audiences
	group by Module_ID
) ma on m.Module_ID = ma.Module_ID
GO
---- End of Script 9


/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 1/18/2023 4:42:32 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[UpdateJourneySummaryForUser]
@userIds NVARCHAR(MAX),
@journeyId INT,
@canMarkComplete bit = 1
AS
BEGIN  

DECLARE @userId INT;
DECLARE @Query NVARCHAR(MAX)

 --DECLARE @journeyId INT = 335
 --DECLARE @userIds NVARCHAR(MAX) = '1448'
 --Declare @canMarkComplete bit = 1

-- drop table if exists #tmpJourneyElement  
-- drop table if exists #tmpJourneyEvaluationInfo  
-- drop table if exists #tmpUserIds  
-- drop table if exists #tmpJourneySummary  
-- drop table if exists #tblJourneyDates


CREATE TABLE #tmpJourneyElement  
(  
    elementId INT,  
    isComplete BIT,  
    userId INT,
    isParticipated BIT  
)  
 
CREATE TABLE #tmpJourneyEvaluationInfo  
(  
    Journey_Id INT,  
    Evaluation_Id INT,  
    Evaluation_Run_Id INT,  
    User_Id INT  
)  
 
CREATE TABLE #tmpUserIds  
(  
    userId INT  
)  

CREATE TABLE #tblJourneyDates
(
    User_Id INT,
    Start_Date DATETIME,
    End_Date DATETIME
)

INSERT INTO #tmpUserIds  
Select CAST(value as INT) from string_split(@userIds,',')  
 
DECLARE @elementCount INT = (Select count(1) From Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)  
 
IF @elementCount > 0  
BEGIN  
-- Module Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 1 )  
 BEGIN  
    INSERT INTO #tmpJourneyElement  
    Select distinct
    jm.Learning_Item_Id,  
    ma.Is_Complete,  
    ma.User_Id,
    CASE WHEN ma.Started_On IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END  
    From  
    Journey_Mandatory_Learning jm  
    INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID  
    INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId  
    WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1
 END  
 -- Artifacts Detais 
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 2 )  
 BEGIN  
    INSERT INTO #tmpJourneyElement  
    Select distinct
    jm.Learning_Item_Id,  
    aa.Is_Complete,  
    aa.User_Id,
    CASE WHEN aa.Started_On IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END  
    From  
    Journey_Mandatory_Learning jm  
    INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id  
    INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id  
    INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId  
    WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2  
 END  
 -- Evaluation Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 4 )  
 BEGIN  
    INSERT INTO #tmpJourneyEvaluationInfo  
    Select  
    jm.Journey_Id,  
    Evaluation_Id,  
    Evaluation_Run_Id,  
    ju.User_Id  
    From  
    Journey_Mandatory_Learning jm  
    INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id  
    CROSS APPLY OPENJSON(ju.Journey_User_Meta)  
    WITH(  
    EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON  
    )  
    CROSS APPLY OPENJSON(EvaluationRuns) WITH (  
    LaunchDay INT '$.launchDay',  
    Evaluation nvarchar(max) '$.evaluations' AS JSON  
    )  
    CROSS APPLY OPENJSON(Evaluation) WITH (  
    Evaluation_Id INT '$.evaluationId',  
    Evaluation_Run_Id INT '$.evaluationRunId'  
    )  
    WHERE jm.Journey_Id = @journeyId
    GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
    
    INSERT INTO #tmpJourneyElement
    SELECT
    ea.Evaluation_Id,  
    CASE WHEN AVG(ea.Evaluation_Status) = 1 THEN 1 ELSE 0 END,  
    ea.Evaluatee_User_Id,
    CASE WHEN MAX(ea.Started_On) IS NOT NULL THEN 1 ELSE 0 END   
    FROM Journey_Mandatory_Learning jm  
    LEFT JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id  
    LEFT JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id  
    INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId  
    WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4  
    GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id  
 END  
 -- OJT Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 5 )
 BEGIN
    INSERT INTO #tmpJourneyElement
    SELECT O.OJT_Id,
    CASE WHEN ISNULL(EA.Evaluation_Status,0) = 7 THEN 1 ELSE 0 END,
    OAS.Audience_User_Id,
    CASE WHEN OAS.Start_Date IS NOT NULL THEN 1 ELSE 0 END
    FROM Journey_Mandatory_Learning JML
    INNER JOIN OJT O ON O.OJT_Id = JML.Learning_Item_Id
    INNER JOIN Journey_Users JU ON JU.Journey_Id = JML.Journey_Id
    INNER JOIN OJT_Audience_Summary OAS ON O.OJT_Id = OAS.OJT_Id and OAS.Audience_User_Id = JU.User_Id
    INNER JOIN #tmpUserIds ON OAS.Audience_User_Id = #tmpUserIds.userId
    INNER JOIN Evaluation_Audiences EA ON EA.Evaluation_Id = OAS.Evaluation_Id AND EA.Evaluatee_User_Id = OAS.Audience_User_Id
    WHERE JML.Learning_Item_Type = 5 AND JML.Journey_Id = @journeyId AND OAS.IsEnrolled = 1
 END  
 

 CREATE TABLE #tmpJourneySummary  
 (  
    Journey_Id INT,  
    User_Id INT,  
    Learning_Items_Assigned INT,  
    Learning_Items_Completed INT,  
    Learning_Items_Count INT,  
    Is_Complete INT,
    Learning_Items_Started INT
 )  
 
 INSERT INTO #tmpJourneySummary  
  SELECT  
  @journeyId,  
  userId,  
  (SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,@elementCount  
  ,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
  ,(SELECT ISNULL(SUM( CASE WHEN isParticipated = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
  FROM #tmpUserIds  

 --Update Start Date and End for the Journey Users
SET @Query = N'
INSERT INTO #tblJourneyDates
SELECT
a.User_Id,
MIN(Start_Date),
MAX(End_Date)
FROM
(
    Select Journey_Users.User_Id as User_Id, Learning_Item_Id, Module_Audiences.Started_On as Start_Date, Completed_On as End_Date from
    Journey_Mandatory_Learning
    INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
    INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
    LEFT JOIN Module_Audiences ON Module_Audiences.Module_ID = Journey_Mandatory_Learning.Learning_Item_Id and Module_Audiences.User_Id = Journey_Users.User_Id
    Where Learning_Item_Type = 1 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
    UNION
    Select Journey_Users.User_Id as User_Id, Learning_Item_Id, Artifact_Audiences.Started_On as Start_Date, Completed_On as End_Date from
    Journey_Mandatory_Learning
    INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
    INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
    INNER JOIN Artifacts ON Artifacts.Id = Journey_Mandatory_Learning.Learning_Item_Id
    LEFT JOIN Artifact_Audiences ON Artifact_Audiences.Artifact_Id = Artifacts.Artifact_Id and Artifact_Audiences.User_Id = Journey_Users.User_Id
    Where Learning_Item_Type = 2 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
    UNION
    Select Journey_Users.User_Id as User_Id, Learning_Item_Id, OAS.Start_Date, OAS.End_Date
    From Journey_Mandatory_Learning
    INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
    INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
    LEFT JOIN OJT_Audience_Summary OAS ON OAS.OJT_Id = Journey_Mandatory_Learning.Learning_Item_Id AND OAS.Audience_User_Id = #tmpUserIds.userId
    Where Learning_Item_Type = 5 and Journey_Mandatory_Learning.Journey_Id = ' + CAST (@journeyId AS VARCHAR (100)) + '
	UNION
    Select Journey_Users.User_Id as User_Id, Learning_Item_Id, ea.Started_On, CASE WHEN ea.Evaluation_Status = 1 THEN ea.Updated_On ELSE NULL END
    From Journey_Mandatory_Learning jml
    INNER JOIN Journey_Users On Journey_Users.Journey_Id = jml.Journey_Id
    INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
    LEFT JOIN #tmpJourneyEvaluationInfo tje on tje.Journey_Id = jml.Journey_Id and jml.Learning_Item_Id = tje.Evaluation_Id and tje.User_Id = #tmpUserIds.userId
    LEFT JOIN Evaluation_Audiences ea on ea.Evaluation_Id = tje.Evaluation_Id and ea.Evaluation_Run_Id = tje.Evaluation_Run_Id and ea.Evaluatee_User_Id = tje.User_Id  
    Where Learning_Item_Type = 4 and jml.Journey_Id = ' + CAST (@journeyId AS VARCHAR (100)) + '
)a
INNER JOIN Journey_Users on Journey_Users.User_Id = a.User_Id
INNER JOIN Learner_Journeys on Learner_Journeys.Journey_Id = Journey_Users.Journey_Id
INNER JOIN Users on Users.User_Id = a.User_Id
WHERE Learner_Journeys.Journey_Id = ' + cast(@journeyId as varchar(100)) + 'GROUP BY a.User_Id'

EXEC(@Query)

 --Updating existing records  
DECLARE @updateQuery nvarchar(max) = 'UPDATE Journey_User_Summary  
	SET '+ IIF(@canMarkComplete = 1,'Is_Complete =  #tmpJourneySummary.Is_Complete,','') +'  
	Learning_Items_Assigned = #tmpJourneySummary.Learning_Items_Assigned,  
	Learning_Items_Completed = #tmpJourneySummary.Learning_Items_Completed,  
	Learning_Items_Count =  #tmpJourneySummary.Learning_Items_Count,
	Started_On = #tblJourneyDates.Start_Date,
	Completed_On = CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END,
   Learning_Items_Started = #tmpJourneySummary.Learning_Items_Started
	FROM Journey_User_Summary  
	JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id  
	JOIN #tblJourneyDates on #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
	WHERE Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(10)) + ''

EXEC (@updateQuery)
   
 --Inserting records if not already present in the table  
 INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete,Started_On,Completed_On,Learning_Items_Started)  
 SELECT  
 #tmpJourneySummary.Journey_Id,  
 #tmpJourneySummary.User_Id,  
 #tmpJourneySummary.Learning_Items_Assigned,  
 #tmpJourneySummary.Learning_Items_Completed,  
 #tmpJourneySummary.Learning_Items_Count,  
 #tmpJourneySummary.Is_Complete,
 #tblJourneyDates.Start_Date,
 CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END,
 #tmpJourneySummary.Learning_Items_Started
 from #tmpJourneySummary
 INNER JOIN #tblJourneyDates ON #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
 LEFT JOIN Journey_User_Summary on #tmpJourneySummary.Journey_Id = Journey_User_Summary.Journey_Id  
 AND #tmpJourneySummary.User_Id = Journey_User_Summary.User_Id  
 WHERE Journey_User_Summary.User_Id IS NULL  
END  
ELSE  
 BEGIN  
    INSERT INTO #tmpUserIds  
    Select CAST(value as INT) from string_split(@userIds,',')  
    --Updating the Existing Records Counts to 0 when Journey has no Items.  
    UPDATE Journey_User_Summary  
    SET Is_Complete =  0,  
    Learning_Items_Assigned = 0,  
    Learning_Items_Completed = 0,  
    Learning_Items_Count =  0,
    Started_On = null,
    Completed_On = null,
    Learning_Items_Started = 0
    FROM Journey_User_Summary  
    JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId  
    WHERE Journey_User_Summary.Journey_Id = @journeyId  
 END  
END
GO
---- End of Script 10


-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Create Date: 10/Nov/2022
-- Description: Stored procedure to take the participants of a Classroom batch based on the enrollment mode and other filters
-- =============================================
CREATE OR ALTER PROCEDURE GetClassroomParticipants
(    
	@moduleId INT ,
	@batchId INT,
	@participantMode INT,
	@searchString NVARCHAR(MAX) = NULL,
	@searchStringEncrypted NVARCHAR(MAX) = NULL,
	@firstName NVARCHAR(150) = NULL,
	@lastName NVARCHAR(150) = NULL,
	@email NVARCHAR(150) = NULL,
	@userName NVARCHAR(150) = NULL,
	@userNameForEncryption NVARCHAR(150) = NULL,
	@emailForEncryption  NVARCHAR(150) = NULL,
	@udfFilterJson NVARCHAR(MAX) = NULL, --'[{"fieldId":40,"fieldValue":"421,1296,2558"}]'
	@sortByField NVARCHAR(150) = NULL,
	@sortOrder NVARCHAR(10) = NULL,
	@fetchAllUsers BIT = 0,
	@offSet INT = 0,
	@fetchCount INT = 0,
	@adminUserId INT = 1,
	@isReport BIT = 0,
	@isInstructorList BIT = 0,
	@inviteList BIT = 0,
	@timezoneOffsetInMins INT,
	@totalUserCount INT = 0 OUTPUT,
	@teamFilterIds NVARCHAR(MAX) = NULL
)
AS
BEGIN
   DECLARE @ColumnEncrytpionEnabled BIT
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)


DECLARE @displayTime BIT 
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);

SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') FROM Application_Settings WHERE Setting_Id = 41)

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

DROP TABLE IF EXISTS #tblFilteredUserIds
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);

DROP TABLE IF EXISTS #moduleAudienceIds
CREATE TABLE #moduleAudienceIds
(
	User_Id INT
)	


DECLARE @isUserFilterAvailable BIT = 0;

IF(@udfFilterJson IS NOT NULL OR @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userNameForEncryption IS NOT NULL  OR @emailForEncryption IS NOT NULL OR @searchStringEncrypted IS NOT NULL OR @teamFilterIds IS NOT NULL)
BEGIN
	SET @isUserFilterAvailable = 1;
END


-- Skill score is not part of this list
IF(@sortByField = 'skillScore')
BEGIN
	SET @sortByField = 'U.Updated_On'
END

IF((@sortByField IS NULL OR (@sortByField = 'userName' OR @sortByField = 'email')) AND ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	SET @sortByField = 'U.Updated_On'
END
ELSE
BEGIN
	IF(@sortByField = 'userDisplayName')
		SET @sortByField = 'U.Display_Name'
	ELSE IF(@sortByField = 'userName')
		SET @sortByField = 'U.User_Name'
END


IF(@inviteList = 1)
BEGIN
	INSERT INTO #moduleAudienceIds
		SELECT ModuleAudience.userId
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		WHERE moduleId = @moduleId AND batchId = @batchId;
END


IF(@isUserFilterAvailable = 1)
BEGIN
	IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIdsForEncryptedDB @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,NULL,NULL,NULL,NULL,@searchStringEncrypted,NULL,null,NULL,NULL,NULL,NULL,@teamFilterIds
		END
	ELSE
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIds @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userName,@email,NULL,NULL,NULL,NULL,@searchString,NULL,null,NULL,NULL,NULL,NULL,@teamFilterIds
		END
END
ELSE
BEGIN
	IF(@isInstructorList = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
			SELECT Instructor_User_Id from Module_Batch_Instructors WHERE Module_ID = @moduleId AND Batch_Id = @batchId
	END
	ELSE
	BEGIN
	IF(@inviteList = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
					SELECT Module_Nomination_Invitees.User_Id from Module_Nomination_Invitees 
					WHERE Module_ID = @moduleId AND Batch_Id = @batchId
					AND (@participantMode = 1 OR not exists (select * From #moduleAudienceIds where User_Id = Module_Nomination_Invitees.User_Id))
		END
		ELSE
			BEGIN
				INSERT INTO #tblFilteredUserIds
					SELECT User_Id from Module_Audiences WHERE Module_ID = @moduleId
			END
	END
END


IF(@isInstructorList = 1)
BEGIN
	SET @totalUserCount = (SELECT COUNT(1) FROM Module_Batch_Instructors WHERE Module_Id = @moduleId AND Batch_Id = @batchId)
END
ELSE
BEGIN
	IF(@inviteList = 1)
	BEGIN
		SET @totalUserCount = (SELECT COUNT(1) FROM Module_Nomination_Invitees 
		JOIN #tblFilteredUserIds on #tblFilteredUserIds.User_Id = Module_Nomination_Invitees.User_Id
		WHERE Module_Nomination_Invitees.Module_Id = @moduleId AND Batch_Id = @batchId AND User_Status = @participantMode)
	END 
	ELSE
	BEGIN

		SET @totalUserCount = (SELECT COUNT(ModuleAudience.userId)
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		JOIN #tblFilteredUserIds ON ModuleAudience.userId = #tblFilteredUserIds.User_Id
		WHERE moduleId = @moduleId AND batchId = @batchId
		AND (participantMode = @participantMode OR @participantMode IS NULL)
		);
	END
END


DECLARE @Query NVARCHAR(MAX) = '';


IF(@fetchAllUsers = 1)
BEGIN
	IF(@isInstructorList =1)
	BEGIN
		SELECT Instructor_User_Id FROM Module_Batch_Instructors MBI
		JOIN #tblFilteredUserIds on MBI.Instructor_User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId
	END
	IF(@inviteList = 1)
	BEGIN
		SELECT MNI.User_Id as userId FROM Module_Nomination_Invitees MNI
		JOIN #tblFilteredUserIds on MNI.User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId AND User_Status = @participantMode
	END
	ELSE
	BEGIN
		SELECT ModuleAudience.userId
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		JOIN #tblFilteredUserIds ON ModuleAudience.userId = #tblFilteredUserIds.User_Id
		WHERE moduleId = @moduleId AND batchId = @batchId;
	END
	return
END


DECLARE @dateType NVARCHAR(30)
IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'


IF(@isInstructorList = 1)
	BEGIN
		SET @Query = 'SELECT 
			Module_Id AS moduleId,
			Instructor_User_Id AS participantId,
			Email AS emailId,
			Display_Name AS participantName,
			First_Name AS userFirstName,
			CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
			Last_Name AS userLastName,
			User_Name AS userName,
			First_Name AS FirstName,
			Last_Name AS LastName,
			Profile_Pic AS ProfilePic,
			Email,
			U.User_Id AS UserId,
			U.User_Name AS UserName,
			'+ @UdfSummaryColumnName +'
		FROM Module_Batch_Instructors MBI
		JOIN #tblFilteredUserIds on MBI.Instructor_User_Id = #tblFilteredUserIds.User_Id
		JOIN Users U ON MBI.Instructor_User_Id = U.User_Id
		LEFT JOIN UDF_Summary on U.User_Id = UDF_Summary.User_Id
		WHERE Module_Id = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND Batch_Id = '+CAST(@batchId AS NVARCHAR(10)) +'
		ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
		+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
	END 
ELSE
	BEGIN
		IF(@inviteList = 1)
			BEGIN
			   SET @Query = 'SELECT U.Email as emailId,
			    U.User_Id AS UserId,
				Profile_Pic as userProfileImage,
				Display_Name participantName,
				First_Name userFirstName,
				Last_Name userLastName,
				User_Name userName,
				First_Name FirstName,
				First_Name LastName,
				Profile_Pic ProfilePic,
				Email,
				User_Name UserName,
				User_Profile_Links userProfileLinks,
				CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
				'+ @UdfSummaryColumnName +' FROM Module_Nomination_Invitees MNI
				JOIN #tblFilteredUserIds ON MNI.User_Id = #tblFilteredUserIds.User_Id
				JOIN Users U on MNI.User_Id = U.User_Id
				LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id 
				WHERE MNI.User_Status = '+ CAST(@participantMode AS NVARCHAR(10)) +' AND MNI.Module_Id = '+CAST(@moduleId AS NVARCHAR(10)) +' AND MNI.Batch_Id = '+CAST(@batchId AS NVARCHAR(10))+'
				ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
				+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY';
			END
		ELSE
			BEGIN
				SET @Query = '
				SELECT ModuleAudience.*,
				U.Email as emailId,
				Profile_Pic as userProfileImage,
				Display_Name participantName,
				First_Name userFirstName,
				Last_Name userLastName,
				User_Name userName,
				First_Name FirstName,
				First_Name LastName,
				Profile_Pic ProfilePic,
				Email,
				User_Name UserName,
				User_Profile_Links userProfileLinks,
				CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
				'+ @UdfSummaryColumnName +'
				FROM
				(
					SELECT Module_Id as moduleId,
					User_Id as participantId,
					User_Id as UserId,
					participantMode,
					Audience_Metadata  as metaInfo,
					batchId,
					Participation_Log as participationLog,
					CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as enrolledDate
					FROM Module_Audiences
					cross apply 
					( 
						select 
						JSON_VALUE(Audience_Metadata,''$.participantMode'') as participantMode,
						JSON_VALUE(Audience_Metadata,''$.batchId'') as batchId
						union  
						select  
						participantMode,batchId
						from OPENJSON(Audience_Metadata,''$.additionalBatches'') 
						with 
						( 
							participantMode int ''$.participantMode'', 
							batchId int ''$.batchId''
						) 
					)as audMeta
				) AS ModuleAudience
				JOIN #tblFilteredUserIds on ModuleAudience.userId = #tblFilteredUserIds.User_Id
				JOIN Users U on ModuleAudience.userId = U.User_Id
				LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id
				WHERE moduleId = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND batchId = '+CAST(@batchId AS NVARCHAR(10)) + ' AND participantMode = '+ CAST(@participantMode AS NVARCHAR(10)) +'
				ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
				+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
			END
	END

EXEC(@Query)
END
GO
---- End of Script 11

---- End of Script 12


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetBatchListWithCounts]
	@moduleId INT, 
	@userId INT,
	@skillMasterUserContextsId INT,
	@deliverClassroomModulesSkillLevelPermission INT,
	@addClassroomModulesSkillLevelPermission INT,
	@viewClassroomModulesSkillLevelPermission INT,
	@addClassroomBatchesSkillLevelPermission INT, 
	@searchText NVARCHAR (100),
	@offset INT, 
	@fetchFutureBatches BIT, 
	@limit INT, 
	@orderBy NVARCHAR (50), 
	@orderByType NVARCHAR (4), 
	@batchesToExclude NVARCHAR (MAX), 
	@batchName NVARCHAR (MAX)=NULL, 
	@userName NVARCHAR (MAX)=NULL, 
	@email NVARCHAR (150)=NULL,
	@authorName NVARCHAR (MAX)=NULL, 
	@userNameEncrypted NVARCHAR (150)=NULL, 
	@emailEncrypted NVARCHAR (150)=NULL, 
	@authorNameEncrypted NVARCHAR (150)=NULL, 
	@status NVARCHAR (10)=NULL, 
	@startDate DATETIME=NULL, 
	@endDate DATETIME=NULL, 
	@sessionName NVARCHAR (1000)=NULL,
	@timezoneOffsetInMins INT = NULL ,
	@isReport BIT  = NULL,
	@ignoreFetchCount bit = NULL
AS

BEGIN  
   DROP TABLE IF EXISTS #userPermissions,#tblFilteredBatches,#audienceBatchIds,#moduleBatches,#moduleAudiencesParticipationLogDetail,#classroomModuleUsers  
 

    SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1  

	DECLARE @isOnlyInstructor AS INT;  
    DECLARE @isBatchCreator AS INT;  
    DECLARE @batchFilterQuery AS NVARCHAR (MAX);  
    DECLARE @requiredJoinsQuery AS NVARCHAR (MAX) = NULL;  
    DECLARE @filteredBatchQueryString AS NVARCHAR (MAX) = NULL;  
    DECLARE @ColumnEncryptionEnabled AS BIT = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)  
                                               FROM   Application_Settings  
                                               WHERE  Setting_Id = 41);  
    DECLARE @filteredUserId AS INT = NULL;  
    IF (@ColumnEncryptionEnabled = 1  
        AND @userNameEncrypted IS NOT NULL)  
        BEGIN  
            SET @filteredUserId = (SELECT TOP 1 User_Id  
                                   FROM   Users  
                                   WHERE  User_Name = @userNameEncrypted);     
    END  
  IF (1 = ISNULL(@ColumnEncryptionEnabled, 0))  
  BEGIN  
  SET @batchFilterQuery =   
    IIF (@batchName IS NOT NULL AND @batchName <> '', ' batchName = ''' + @batchName + ''' AND ', '') +   
    IIF (@userNameEncrypted is not null, '(mau.User_ID = ' + CAST (ISNULL(@filteredUserId, 0) AS NVARCHAR (10)) + ') AND ','')+  
    IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN ( ' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') +   
    IIF (@startDate IS NOT NULL AND @startDate <> '' AND @moduleId <> 0, ' batchStartDate >=''' + CAST (CAST(SWITCHOFFSET(@startDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + ''' AND ', '') +   
    IIF (@endDate IS NOT NULL AND @endDate <> ''  AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name = ''' + @sessionName + '''  AND ', '') +
    IIF (@authorNameEncrypted IS NOT NULL AND @authorNameEncrypted <> '', ' bau.[Display_Name] = ''' + @authorNameEncrypted + '''  AND ', ''); 
  END  
  ELSE  
  BEGIN  
  SET @batchFilterQuery =   
    IIF (@batchName IS NOT NULL  AND @batchName <> '', ' batchName LIKE ''%' + @batchName + '%'' AND ', '') +   
    IIF (@userName IS NOT NULL  AND @userName <> '', '((mau.User_Name LIKE ''%' + @userName + '%'' OR mau.First_Name LIKE ''%' + @userName + '%'' OR mau.Last_Name LIKE ''%' + @userName + '%'') OR (bau.User_Name LIKE ''%' + @userName + '%'' OR bau.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'') OR (miu.User_Name LIKE ''%' + @userName + '%'' OR miu.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%''))  AND ', '') +   
    IIF (@email IS NOT NULL  AND @email <> '', ' (mau.Email LIKE ''%' + @email + '%'' OR bau.Email LIKE ''%' + @email + '%'' OR miu.Email LIKE ''%' + @email + '%'')  AND ', '') +   
    IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN (' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') +   
    IIF (@startDate IS NOT NULL  AND @startDate <> '' AND @moduleId <> 0, ' batchStartDate >=''' + CAST (CAST(SWITCHOFFSET(@startDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + ''' AND ', '') +   
 
    IIF (@endDate IS NOT NULL AND @endDate <> '' AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name LIKE ''%' + @sessionName + '%''  AND ', '') +   
    IIF (@authorName IS NOT NULL AND @authorName <> '', 'bau.User_Name LIKE ''%'+ @authorName +'%'' OR bau.First_Name LIKE ''%' + @authorName + '%'' OR bau.Last_Name LIKE ''%' + @authorName + '%'' OR bau.[Display_Name] LIKE ''%' + @authorName + '%''  AND ', '');

  END  
  IF @batchFilterQuery IS NOT NULL  
  AND @batchFilterQuery <> ''  
  BEGIN  
    SET @batchFilterQuery = TRIM('and ' FROM Concat('where ', @batchFilterQuery));  
    SET @requiredJoinsQuery = IIF (((@userName IS NOT NULL)  
    OR (@email IS NOT NULL)  
    OR (@filteredUserId > 0)), ' JOIN #audienceBatchIds ma on  ma.batchId = mb.batchId    
    LEFT JOIN Users mau on ma.userId = mau.User_Id   
    LEFT JOIN Module_Batch_Instructors mbi on mb.batchId = mbi.Batch_Id  
    LEFT JOIN Users miu on mbi.Instructor_User_Id = miu.User_Id', '') + IIF ((@sessionName IS NOT NULL  
    AND @sessionName <> ''), ' JOIN Batch_Sessions bs on mb.batchId = bs.Batch_id ', '');  
        END  
    IF (@orderBy IS NULL  
        OR @orderBy = '')  
        BEGIN  
            SET @orderBy = 'batchId';  
            SET @orderByType = 'desc';  
        END  
    SELECT DISTINCT [permission].User_Role_Permission_Id  
    INTO   #userPermissions  
    FROM   User_Roles AS permission  
           INNER JOIN  
           Skill_Users_Mapping AS [skillUser]  
           ON permission.User_Role_Name = skillUser.Skill_User_Role_Name  
           INNER JOIN  
           Modules AS [module]  
           ON skillUser.Skill_ID = module.Skill_ID  
    WHERE  [module].Module_Id = @moduleId 
           AND [skillUser].User_Id = @userId  
           AND [skillUser].User_Context_Id = @skillMasterUserContextsId;  
	SET @isOnlyInstructor = (SELECT 1  
                             WHERE  EXISTS (SELECT User_Role_Permission_Id  
                                            FROM   #userPermissions  
                                            WHERE  User_Role_Permission_Id = @deliverClassroomModulesSkillLevelPermission)  
                                    AND NOT EXISTS (SELECT User_Role_Permission_Id  
           FROM   #userPermissions  
                                                    WHERE  User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission  
                                                           OR User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission  
                                                           OR User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission));  
    SET @isBatchCreator = (SELECT 1  
                           WHERE  EXISTS (SELECT User_Role_Permission_Id  
                                          FROM   #userPermissions  
                                          WHERE  User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission)  
AND NOT EXISTS (SELECT User_Role_Permission_Id  
                                                  FROM   #userPermissions  
                                                  WHERE  User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission  
                                                     OR User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission));  
    SET @isOnlyInstructor = ISNULL(@isOnlyInstructor, 0);  
    SET @isBatchCreator = ISNULL(@isBatchCreator, 0);  
  
  
    
    CREATE TABLE #tblFilteredBatches (  
        batchId        INT           ,  
        batchName      NVARCHAR (MAX),  
        batchStartDate DATETIME      ,  
        batchEndDate   DATETIME      ,  
        batchMetaData  NVARCHAR (MAX),  
        batchStatus    INT           ,  
        batchAuthorId  INT           ,  
        moduleId       INT             
    );  
    CREATE TABLE #audienceBatchIds (  
        userId  INT,  
        batchId INT  
    );  
    IF ((@userName IS NOT NULL  
     AND @userName <> '')  
        OR (@email IS NOT NULL  
            AND @email <> ''))  
    BEGIN  
		INSERT INTO #audienceBatchIds  
		SELECT User_Id,  
					   audmeta.batchId  
		FROM   Module_Audiences   
		CROSS APPLY (SELECT   
		JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,  
		JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId  
  
		UNION ALL  
		SELECT participantMode,  
		 batchId  
		FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta  
		WHERE  Module_ID = @moduleId
  
		UNION ALL  
  
		SELECT Instructor_User_Id,Batch_Id from Module_Batch_Instructors WHERE Module_Id = @moduleId 
  
    END 
    SELECT [batch].[Batch_Id] AS batchId,  
           [batch].[Batch_Name] AS batchName,  
           [batch].[Batch_Start_Date] AS batchStartDate,  
           [batch].[Batch_End_Date] AS batchEndDate,  
           [batch].[Batch_MetaData] AS batchMetaData,  
           [batch].[Batch_Status] AS batchStatus,  
           [batch].[Created_By] AS batchAuthorId,  
           [batch].[Module_Id] AS moduleId  
    INTO   #moduleBatches  
    FROM   Module_Batches AS [batch]  
    WHERE  Module_Id = @moduleId   
           AND ([batch].[Batch_Name] IS NOT NULL  
                AND [batch].[Batch_Name] LIKE CONCAT('%', @searchText, '%'))  
           AND 1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END  
           AND [batch].[Batch_Id] NOT IN (SELECT value  
                                          FROM   OPENJSON (@batchesToExclude))  
           AND ((@isBatchCreator = 1  
                 AND ([batch].Created_By = @userId 
                      OR EXISTS (SELECT Instructor_User_Id  
                                 FROM   Module_Batch_Instructors AS [moduleBatchInstructor]  
                                 WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id  
                                        AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id  
                                        AND [moduleBatchInstructor].Instructor_User_Id = @userId)))  
                OR (@isOnlyInstructor = 1  
                    AND EXISTS (SELECT Instructor_User_Id  
                                FROM   Module_Batch_Instructors AS [moduleBatchInstructor]  
                                WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id  
                                       AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id  
                                       AND [moduleBatchInstructor].Instructor_User_Id = @userId))  
                OR (@isOnlyInstructor = 0  
                    AND @isBatchCreator = 0));  
  
  
  
    DECLARE @Query AS NVARCHAR (MAX) = NULL;  
    SET @Query = 'INSERT INTO #tblFilteredBatches  
    SELECT distinct mb.* from #moduleBatches mb  
 INNER JOIN Users bau On bau.User_Id =  mb.batchAuthorId  
 ' + ISNULL(@requiredJoinsQuery, '') + ' ' + ISNULL(@batchFilterQuery, '') + '
 '+IIF(@ignoreFetchCount IS NOT NULL AND @ignoreFetchCount = 1 ,'','
		 ORDER BY ' + @orderBy + ' ' + @orderByType + '  
		 OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY
');  
   
  EXECUTE (@Query);  
  

  IF(@isReport IS NOT NULL AND @isReport = 1)
  BEGIN
	 SELECT batchId FROM  #tblFilteredBatches ;
	 RETURN;
  END

    SELECT COUNT([batch].batchId)  
    FROM   #moduleBatches AS [batch]  ;
 


	SELECT #tblFilteredBatches.*,  
	 Users.Display_Name AS batchAuthorName,  
     M.Module_Name as moduleName,  
     S.Skill_ID as skillId,  
     S.Skill_Name as skillName,  
     P.Program_Id as programId,  
     P.Program_Name as programName  
    FROM   #tblFilteredBatches 
           INNER JOIN  
           USERS  
           ON Users.User_Id = batchAuthorId  
     JOIN Modules M on M.Module_ID = #tblFilteredBatches.moduleId  
     JOIN Skills S on S.Skill_ID = M.Skill_ID  
     JOIN Programs P on P.Program_Id = S.Program_Id;  
 

	 SELECT  Batch_id AS batchId,COUNT(Module_SessionRecord_Id) as sessionCount FROM   Batch_Sessions  
           INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = Module_Id AND mb.batchId = Batch_id  
		GROUP BY Batch_id;  

    SELECT Module_ID,  
           User_Id,  
           participantMode,  
           (SELECT attendance,  
                   sessionParticipationLog,  
                   participation.batchId  
            FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Participation_Log  
    INTO   #moduleAudiencesParticipationLogDetail  
FROM   module_audiences CROSS APPLY (SELECT JSON_VALUE(Participation_Log, '$.attendance') AS attendance,  
                JSON_Query(Participation_Log, '$.sessionParticipationLog') AS sessionParticipationLog,  
                JSON_VALUE(Participation_Log, '$.batchId') AS batchId  
            UNION  
            SELECT attendance,  
                sessionParticipationLog,  
                batchId  
            FROM   OPENJSON (Participation_Log, '$.additionalParticipationLogs')   
   WITH (  
   attendance INT '$.attendance',   
   sessionParticipationLog NVARCHAR (MAX) '$.sessionParticipationLog' AS JSON,  
   batchId INT '$.batchId'  
   )) AS participation   
   CROSS APPLY (SELECT JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,  
   JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId  
   Where Module_Id = @moduleId
   UNION ALL
   SELECT participantMode, batchId 
   FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta  
           INNER JOIN  
           #tblFilteredBatches AS moduleBatch  
           ON audMeta.batchId = moduleBatch.batchId  
WHERE  module_audiences.Module_ID = @moduleId  
           AND audMeta.batchId = participation.batchId and CHARINDEX('{',Audience_Metadata) > 0;  
	SELECT  ma.Module_Id,  
   ma.User_Id,  
   mb.Batch_Id,  
   CAST (ma.participantMode AS INT) AS Batch_user_status,  
   CASE WHEN ISJSON(ma.participation_log) > 0  
   AND (JSON_VALUE(ma.Participation_log, '$.sessionParticipationLog') IS NULL  
   OR JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog') = '[]')  
   AND JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.attendance') = 0 THEN 'present' WHEN ISJSON(ma.participation_log) > 0  
   AND (SELECT CAST (JSON_VALUE(Setting_Value, '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT)  
   FROM   Application_Settings  
   WHERE  Setting_Id = 44) = 0  
   AND EXISTS (SELECT attendance  
   FROM   OPENJSON (JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog')) WITH (attendance INT '$.attendance')  
   WHERE  attendance = 0) THEN 'present' WHEN ISJSON(ma.participation_log) > 0  
   AND (SELECT CAST (JSON_VALUE(Setting_Value, '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT)  
   FROM   Application_Settings  
   WHERE  Setting_Id = 44) = 1  
   AND (0 = ALL (SELECT attendance FROM   OPENJSON (JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog')) WITH (attendance INT '$.attendance'))) THEN 'present' ELSE 'absent' END AS Attendance_status, 
           mb.Batch_Status AS batchStatus  
    INTO   #classroomModuleUsers  
    FROM   #moduleAudiencesParticipationLogDetail AS ma  
           LEFT OUTER JOIN  
           Module_Batches AS mb  
           ON CAST (JSON_VALUE(ISNULL(NULLIF (ma.Participation_Log, ''), '{}'), '$.batchId') AS INT) = mb.batch_id  
    WHERE  ma.Module_ID = @moduleId 
    SELECT *  
    FROM   #classroomModuleUsers;  
    SELECT invite.*  
    FROM   Module_Nomination_Invitees AS invite  
           INNER JOIN  
    #tblFilteredBatches AS mb  
           ON mb.moduleId = invite.Module_Id  
     AND mb.batchId = invite.batch_id  
           LEFT OUTER JOIN  
           #classroomModuleUsers AS clUsers  
        ON invite.Module_Id = clUsers.Module_Id  
   AND invite.Batch_Id = clUsers.Batch_Id  
              AND invite.User_Id = clUsers.User_Id  
    WHERE   invite.Module_ID = @moduleId;  
  
 SELECT  
 Batch_Id AS batchId,  
 Instructor_User_Id AS UserId,  
 Instructor_User_Id AS instructorId,
 U.Email AS email,  
 U.User_Name AS UserName,  
 U.Display_Name AS instructorName  
 FROM Module_Batch_Instructors MBI  
 INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = MBI.Module_Id  
     AND mb.batchId = MBI.Batch_Id   
 JOIN Users U ON MBI.Instructor_User_Id = U.User_Id  
 WHERE  MBI.Module_ID = @moduleId;  
  
 SELECT FA.Attachment_Context_Id AS attachmentContextId,  
 FA.Attachment_Context_Type AS attachmentContextType,  
 FA.Attachment_Id AS attachmentId,  
 FA.Orginal_File_Url AS fileUrl  
 from File_Attachments FA  
 INNER JOIN #tblFilteredBatches ON FA.Attachment_Context_Id = #tblFilteredBatches.batchId  
 AND FA.Attachment_Context_Type = 7 -- Batch attachment  
  
END
GO
---- End of Script 13


/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestions]    Script Date: 7/30/2022 6:51:23 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE OR ALTER PROCEDURE [dbo].[GetScormReportByQuestions]
	@activityIds NVARCHAR(MAX),
	@adminUserId INT,
	@userName NVARCHAR(150) = NULL,
	@firstName NVARCHAR(150) = NULL,
	@lastName NVARCHAR(150) = NULL,
	@email NVARCHAR(150) = NULL,
	@userNameEncrypted NVARCHAR(150) = NULL,
	@emailEncrypted NVARCHAR(150) = NULL,
	@udfFilterJson NVARCHAR(MAX) = NULL,
	@userStatus INT,
	@batchIdsJson NVARCHAR(MAX) = NULL
AS
BEGIN

--Declare @activityIds nvarchar(max) = '97450'
--Declare @adminUserId INT = 1

--DROP TABLE if exists #tblQuestionInteractions
--DROP TABLE if exists #tblQuestionsIds
--DROP TABLE if exists #tblCompletedAnalytics
--DROP TABLE if exists #tblNotCompletedAnalytics
--DROP TABLE if exists #tblActivityIds
--DROP TABLE if exists #tblAllowedUSerIds
--DROP TABLE if exists #tblActivityStatus
--DROP TABLE if exists #tblAnalyticsIds

--IF OBJECT_ID('tempdb..#tblQuestionInteractions') IS NOT NULL
--    DROP TABLE #tblQuestionInteractions

--IF OBJECT_ID('tempdb..#tblQuestionsIds') IS NOT NULL
--    DROP TABLE #tblQuestionsIds

--IF OBJECT_ID('tempdb..#tblCompletedAnalytics') IS NOT NULL
--DROP TABLE #tblCompletedAnalytics


--IF OBJECT_ID('tempdb..#tblNotCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblNotCompletedAnalytics

DECLARE @moduleId INT
	DECLARE @ColumnEncrytpionEnabled BIT
		SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblQuestionInteractions
(
Id INT IDENTITY(1,1),
Analytics_Id INT,
User_Id INT,
Question_Id nvarchar(MAX),
Result nvarchar(50),
Start_Time DATETIME
)

CREATE TABLE #tblActivityIds
(
  Activity_Id INT
);

CREATE TABLE #tblQuestionsIds
(
Question_Id nvarchar(MAX)
)

CREATE TABLE #tblCompletedAnalytics
(
Analytics_Id INT,
User_Id INT,
RowNumber INT
)

CREATE TABLE #tblNotCompletedAnalytics
(
Analytics_Id INT,
RowNumber INT
)
create table #tblActivityStatus
(
	AnalyticsId int,
	userId int,
	activityId int,
	completionStatus nvarchar(max),
	successStatus nvarchar(max)
)

CREATE TABLE #tblInputBatchIds
	(
		batchId INT
	)
CREATE TABLE #tblModuleUserIds
	(
		User_Id INT
	)

INSERT INTO #tblActivityIds
  SELECT value from openjson(@activityIds)

CREATE TABLE #tblTempAllowedUserIds
(
	userId INT
)

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

SET @moduleId = (SELECT TOP 1 Module_Id from Module_Activities_Mapping MAM
					 JOIN #tblActivityIds on MAM.Activity_ID = #tblActivityIds.Activity_Id)

DECLARE @isUserFilterApplied BIT = 0;
	IF(@udfFilterJson IS NOT NULL OR  @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userName IS NOT NULL OR @email IS NOT NULL OR @userStatus IS NOT NULL)
	BEGIN
		SET @isUserFilterApplied = 1;
	END

	if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		INSERT INTO #tblTempAllowedUserIds
			EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameEncrypted,@emailEncrypted,null,@userStatus,null,1,null,null,null,null
	END
	ELSE
	BEGIN
		INSERT INTO #tblTempAllowedUserIds
			EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,@userStatus,null,1,null,null,null,null
	END
	
DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblTempAllowedUserIds);

Drop table if exists #learnerActivityAnalytics
CREATE TABLE #learnerActivityAnalytics
(
	Analytics_Id INT,
	Activity_Id INT,
	User_Id INT,
	Start_Time DATETIME,
	End_Time DATETIME,
	Meta_Data NVARCHAR(MAX)
)

Create NonClustered Index NclIndx_#learnerActivityAnalytics_Activity_Id_User_Id On #learnerActivityAnalytics
(Activity_Id , User_Id)

insert into #learnerActivityAnalytics
select
Analytics_Id,
Learner_Activity_Analytics.Activity_Id,
User_Id,
Start_Time,
End_Time,
Meta_Data
from #tblActivityIds
inner join Learner_Activity_Analytics on #tblActivityIds.Activity_Id = Learner_Activity_Analytics.Activity_Id

delete from #learnerActivityAnalytics where Meta_Data is null or Meta_Data = '' or ISJSON(Meta_Data) < 1


IF(@allowedUserCount = 0 AND @isUserFilterApplied = 0)
BEGIN
INSERT INTO #tblTempAllowedUserIds
  Select Distinct User_Id from #learnerActivityAnalytics
	 JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
END


IF(@batchIdsJson IS NOT NULL)
BEGIN
	INSERT INTO #tblInputBatchIds
		SELECT value FROM OPENJSON(@batchIdsJson)

	INSERT INTO #tblAllowedUserIds
		SELECT User_Id
		FROM   Module_Audiences 
		CROSS APPLY (
			SELECT 
				JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId

			UNION ALL
			SELECT 
				participantMode,
				batchId
		FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta
		JOIN #tblInputBatchIds tb on audMeta.batchId = tb.batchId
		JOIN #tblTempAllowedUserIds ttau on ttau.userId = User_Id
		WHERE  Module_ID = @moduleId


END
ELSE 
BEGIN
	INSERT INTO #tblAllowedUserIds
		SELECT * FROM #tblTempAllowedUserIds
END

Insert into #tblActivityStatus
Select Analytics_Id,User_Id, #learnerActivityAnalytics.Activity_Id, Json_Value(Meta_Data,'$.cmi.completion_status') as completionStatus, Json_Value(Meta_Data,'$.cmi.success_status') as successStatus
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0 

insert into #tblCompletedAnalytics
select distinct
Analytics_Id,
User_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY END_TIME DESC) AS Row_Number
From #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
Inner Join #tblActivityStatus on #learnerActivityAnalytics.User_Id = #tblActivityStatus.userId and #learnerActivityAnalytics.Analytics_Id = #tblActivityStatus.AnalyticsId and
(#tblActivityStatus.completionStatus =  'completed' or #tblActivityStatus.completionStatus = 'passed' or #tblActivityStatus.successStatus = 'completed' or #tblActivityStatus.successStatus = 'passed' )


insert into #tblNotCompletedAnalytics
select distinct 
#learnerActivityAnalytics.Analytics_Id,
ROW_NUMBER() OVER (PARTITION BY #learnerActivityAnalytics.User_Id ORDER BY Start_Time DESC) AS Row_Number
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
inner join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
Inner Join #tblActivityStatus on #learnerActivityAnalytics.User_Id = #tblActivityStatus.userId 
Left Join #tblCompletedAnalytics on #tblCompletedAnalytics.User_Id = #tblAllowedUserIds.userId
where #tblCompletedAnalytics.User_Id is null


Create table #tblAnalyticsIds(analyticsId int)

Insert into #tblAnalyticsIds
select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
union 
select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1

insert into #tblQuestionInteractions  

select 
#learnerActivityAnalytics.Analytics_Id,
User_Id,
JSON_VALUE(value,'$.id') as id,
JSON_VALUE(value,'$.result') as result,
Start_Time
from #learnerActivityAnalytics 
inner join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
Inner Join #tblAnalyticsIds on #learnerActivityAnalytics.Analytics_Id = #tblAnalyticsIds.analyticsId
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0 and  value is not null and value <> '' and ISJSON(value) > 0  and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(iif(ISJSON(value) > 0,value,'{}') ,'$.id') like '%_0_0')


insert into #tblQuestionsIds

select 
distinct Question_Id 
from #tblQuestionInteractions
order by Question_Id

select
'Question ' + cast(ROW_NUMBER() OVER (ORDER BY Question_Id ASC) as varchar(4)) AS Question,
(
	select COUNT(DISTINCT User_Id) from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
) as numberOfUsersAnswered,
(
	select COUNT(DISTINCT User_Id) from
	(
		select 
		User_Id,
		Result,
		ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
		from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
	)a where result = 'correct' and Row_Number = 1
) as numberAnsweredFirst,
(
	select COUNT(DISTINCT User_Id) from
	(
		select 
		User_Id,
		Result,
		ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
		from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
	)a where result = 'correct' and Row_Number > 1 and User_Id in
	(
		select User_Id from
		(
			select 
			User_Id,
			Result,
			ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
			from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
		)a where result <> 'correct' and Row_Number = 1
	)
) as numberAnsweredInSecondOrMore
from
#tblQuestionsIds 
order by Question_Id
END
GO
---- End of Script 14


/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestionsByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetScormReportByQuestionsByUser]
GO
/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestionsByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE   PROCEDURE [dbo].[GetScormReportByQuestionsByUser]
	@activityId INT,
	@isReport BIT,
	@adminUserId INT
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblQuestionInteractions') IS NOT NULL
--    DROP TABLE #tblQuestionInteractions

--IF OBJECT_ID('tempdb..#tblQuestionsIds') IS NOT NULL
--DROP TABLE #tblQuestionsIds

--IF OBJECT_ID('tempdb..#tblCompletedAnalytics') IS NOT NULL
--DROP TABLE #tblCompletedAnalytics


--IF OBJECT_ID('tempdb..#tblNotCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblNotCompletedAnalytics

--IF OBJECT_ID('tempdb..#tblUserQuestionDetails') IS NOT NULL
--    DROP TABLE #tblUserQuestionDetails

	
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(FieldName)
FROM (SELECT DISTINCT case when @isReport = 1 then Field_Name else cast(Field_Id as varchar(10)) end as FieldName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblQuestionInteractions
(
Id INT IDENTITY(1,1),
Analytics_Id INT,
User_Id INT,
Question_Id nvarchar(100),
Result nvarchar(50),
Start_Time DATETIME
)

CREATE TABLE #tblQuestionsIds
(
Question_Id nvarchar(100)
)

CREATE TABLE #tblCompletedAnalytics
(
Analytics_Id INT,
User_Id INT,
RowNumber INT
)

CREATE TABLE #tblNotCompletedAnalytics
(
Analytics_Id INT,
RowNumber INT
)

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_Id from Learner_Activity_Analytics where Activity_ID = @activityId	 
END

insert into #tblCompletedAnalytics
select 
Analytics_Id,
User_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time ASC) AS Row_Number
from Learner_Activity_Analytics 
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
where Activity_ID = @activityId 
and Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') in ('completed','passed'))


insert into #tblNotCompletedAnalytics
select 
Analytics_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time DESC) AS Row_Number
from Learner_Activity_Analytics 
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
where Activity_ID = @activityId 
and Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and User_Id not in
(
	select User_Id from #tblCompletedAnalytics
)

insert into #tblQuestionInteractions  

select 
Analytics_Id,
User_Id,
JSON_VALUE(value,'$.id') as id,
JSON_VALUE(value,'$.result') as result,
Start_Time
from Learner_Activity_Analytics 
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Analytics_Id in
(
	select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
	union 
	select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1
) and ISJSON(Meta_Data) > 0   and  ISJSON(value) > 0 and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(iif(ISJSON(value) > 0,value,'{}') ,'$.id') like '%_0_0');

insert into #tblQuestionsIds

select 
distinct Question_Id 
from #tblQuestionInteractions
order by Question_Id;

CREATE TABLE #tblUserQuestionDetails
(
Question_Id nvarchar(100),
User_Id INT,
attempts INT,
result nvarchar(20)
)

insert into #tblUserQuestionDetails

select
Question_Id,
User_Id,
COUNT(1) as attempts,
(
	case when exists
	(
		select 1 from #tblQuestionInteractions where 
		User_Id = groupedInteractions.User_Id and 
		Question_Id = groupedInteractions.Question_Id and
		Result = 'correct'
	)
	then 'Correct'
	when exists
	(
		select 1 from #tblQuestionInteractions where 
		User_Id = groupedInteractions.User_Id and 
		Question_Id = groupedInteractions.Question_Id and
		Result <> 'correct'
	)
	then 'Wrong'
	else
	'N/A'
	end
) as result
from #tblQuestionInteractions groupedInteractions 
where Question_Id in
(
	select Question_Id from #tblQuestionInteractions
)
group by Question_Id,User_Id

--select * from tblUserQuestionDetails

SET @Query = 
N'
select 
''Question '' + cast(ROW_NUMBER() OVER (ORDER BY Question_Id ASC) as varchar(4)) AS Question,
(
	select * from
	(
		select 
		'
		+ case when @isReport = 0
		then
		'#tblUserQuestionDetails.User_Id as userId,'
		else
		''
		end
		+
		'User_Name as ' + case when @isReport = 0 then 'userName' else '[User Id]' end + ',
		First_Name as ' + case when @isReport = 0 then 'firstName' else '[First Name]' end + ',
		Last_Name as ' + case when @isReport = 0 then 'lastName' else '[Last Name]' end + ',
		attempts as ' + case when @isReport = 0 then 'attempts' else '[Attempts]' end + ',
		result as ' + case when @isReport = 0 then 'result' else '[Result]' end + ',
		' + case when @isReport = 1 then
		'Organisation_Meta_Data_Definitions.Field_Name as fieldName,'
		else
		'Organisation_Meta_Data_Definitions.Field_Id as fieldName,'
		end
		+ 
		'case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from
		#tblUserQuestionDetails
		inner join Users on #tblUserQuestionDetails.User_Id = Users.User_Id
		inner join #tblAllowedUserIds on #tblUserQuestionDetails.User_Id = #tblAllowedUserIds.userId
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where #tblUserQuestionDetails.Question_Id = #tblQuestionsIds.Question_Id
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
	order by ' + case when @isReport = 0 then 
	'(ISNULL(firstName,'''') + ISNULL(lastName,'''')) '
	else
	'(ISNULL([First Name],'''') + ISNULL([Last Name],'''')) '
	end
	+
	'FOR JSON PATH
) as userDetailJson
from
#tblQuestionsIds 
order by Question_Id
'

EXEC(@Query)


END

GO
---- End of Script 15


CREATE OR ALTER FUNCTION [dbo].[GetTimeSpentQuery](@inputJson NVARCHAR(MAX))  
RETURNS NVARCHAR(MAX)  
AS  
BEGIN  
  

-- @fetchType 1 = Pagination Details, 2 = Results  
DECLARE @fetchType INT   
DECLARE @moduleType INT 
DECLARE @activityType INT   
DECLARE @provider INT   
DECLARE @offset INT   
DECLARE @fetchCount INT 
DECLARE @orderBy NVARCHAR(50)   
DECLARE @orderByType NVARCHAR(50)  
DECLARE @fromTimePeriod DATETIME  
DECLARE @toTimePeriod DATETIME   
DECLARE @whereQuery nvarchar(max)  
DECLARE @isReport bit 
DECLARE @includeTotalCount bit 
DECLARE @timezoneOffsetInMins int  
DECLARE @isudFilter int   
DECLARE @hasUserFilter int  

SET @fetchType = JSON_VALUE(@inputJson, '$.fetchType')
SET @moduleType = JSON_VALUE(@inputJson, '$.moduleType')
SET @activityType = JSON_VALUE(@inputJson, '$.activityType')
SET @provider = JSON_VALUE(@inputJson, '$.provider')
SET @offset = JSON_VALUE(@inputJson, '$.offset')
SET @fetchCount = JSON_VALUE(@inputJson, '$.fetchCount')
SET @orderBy = JSON_VALUE(@inputJson, '$.orderBy')
SET @orderByType = JSON_VALUE(@inputJson, '$.orderByType')
SET @fromTimePeriod = JSON_VALUE(@inputJson, '$.fromTimePeriod')
SET @toTimePeriod = JSON_VALUE(@inputJson, '$.toTimePeriod')
SET @whereQuery = JSON_VALUE(@inputJson, '$.whereQuery')
SET @isReport = JSON_VALUE(@inputJson, '$.isReport')
SET @includeTotalCount = JSON_VALUE(@inputJson, '$.includeTotalCount')
SET @timezoneOffsetInMins = JSON_VALUE(@inputJson, '$.timezoneOffsetInMins')
SET @isudFilter = JSON_VALUE(@inputJson, '$.isudfFilter')
SET @hasUserFilter = JSON_VALUE(@inputJson, '$.hasUserFilter')

DECLARE @spSelectColumns NVARCHAR(MAX)  
DECLARE @spQuery NVARCHAR(MAX) 
DECLARE @iltQuery NVARCHAR(MAX)   
DECLARE @iltPrePostQuery NVARCHAR(MAX)   
DECLARE @moocQuery NVARCHAR(MAX)   
DECLARE @artifactQuery  NVARCHAR(MAX)  
DECLARE @liveQuery NVARCHAR(MAX)
DECLARE @userIdsFilterQuery nvarchar(max) 
declare @ManagerHeaderColumnName AS nvarchar(max);
declare @ManagerHeaderColumnUserName AS nvarchar(max);

SET @userIdsFilterQuery  = '';
SET @spQuery = ''  
SET @iltQuery = ''
SET @iltPrePostQuery = ''
SET @moocQuery = '' 
SET @artifactQuery = ''
SET @liveQuery = ''

DECLARE @Query NVARCHAR(MAX)  
DECLARE @udfSummaryColumnName NVARCHAR(MAX)  
DECLARE @udfSummaryFields NVARCHAR(MAX)  
DECLARE @isUdfOrderBy BIT   
DECLARE @managerColumnName nvarchar(max)  
DECLARE @managerColumnUserName nvarchar(max)  
DECLARE @ColumnEncrytpionEnabled BIT
DECLARE @Gmeet INT = 50005
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','')   
    + columnName  
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'MAX(Field_Value_' + cast(Field_ID as varchar(10)) else 'MAX(List_Item_Value_' + cast(Field_ID as varchar(10)) end + ') as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name
) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  


SELECT @udfSummaryFields = ISNULL(@udfSummaryFields + ',','')   
    + columnName  
FROM (SELECT Field_Id, IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF EXISTS(select value from string_split(@udfSummaryFields,',') where value = @orderBy)  
SET @isUdfOrderBy = 1  

IF @isReport = 1  
BEGIN  
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
			FROM   (SELECT '(select Display_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
					FROM   Manager_Type_Definitions) AS columnNames;
SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
			FROM   (SELECT '(select User_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
					FROM   Manager_Type_Definitions) AS columnNames;
END  
  
declare @moduleTerminology VARCHAR(300) 
declare @artifactTerminology VARCHAR(300)
declare @spTerminology VARCHAR(300)
declare @iltTerminology VARCHAR(300)    
declare @moocTerminology VARCHAR(300) 
declare @liveTerminology VARCHAR(300)
declare @batchTerminology VARCHAR(300) 

SET @moduleTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')  
SET @artifactTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')  
SET @spTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')  
SET @iltTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')    
SET @moocTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
SET @liveTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_live_module' and Language = 'en')  
SET @batchTerminology = 'Batch' 

  
declare @activityTypeHeaderAlias VARCHAR(300) 
declare @activityNameHeaderAlias VARCHAR(300)
declare @providerHeaderAlias VARCHAR(300) 
declare @moduleTypeHeaderAlias VARCHAR(300) 
declare @moduleNameHeaderAlias VARCHAR(300)
declare @activityStatusHeaderAlias VARCHAR(300) 
declare @durationHeaderAlias VARCHAR(300) 
declare @enrolledOnHeaderAlias VARCHAR(300) 
declare @completedOnHeaderAlias VARCHAR(300) 
declare @languageHeaderAlias VARCHAR(300)
declare @userIdAlias VARCHAR(300)
declare @userNameAlias VARCHAR(300) 
declare @emailAlias VARCHAR(300) 
declare @userStatusAlias VARCHAR(300) 

SET @activityTypeHeaderAlias = iif(@isReport = 1, '[Activity Type]', 'activityType')  
SET @activityNameHeaderAlias = iif(@isReport = 1, '[Activity Name]', 'activityName')  
SET @providerHeaderAlias = iif(@isReport = 1, '[Provider]', 'provider')  
SET @moduleTypeHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')  
SET @moduleNameHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')  
SET @activityStatusHeaderAlias = iif(@isReport = 1, '[Activity Status]', 'activityStatus')  
SET @durationHeaderAlias = iif(@isReport = 1, '[Duration (mins)]', 'duration')  
SET @enrolledOnHeaderAlias = iif(@isReport = 1, '[Enrolled On]', 'enrolledOn')  
SET @completedOnHeaderAlias = iif(@isReport = 1, '[Completed On]', 'completedOn')  
SET @languageHeaderAlias = iif(@isReport = 1, '[Language]', 'language')  
SET @userIdAlias = iif(@isReport = 1, '[User ID]', 'userId')  
SET @userNameAlias = iif(@isReport = 1, '[User Name]', 'userName')  
SET @emailAlias = iif(@isReport = 1, '[Email]', 'email')  
SET @userStatusAlias = iif(@isReport = 1, '[User Status]', 'userStatus')  


DECLARE @isArtifactAvailable bit 
SET @isArtifactAvailable  = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);  

declare @userDetailsColumns nvarchar(max)
declare @dummySelectQuery nvarchar(max) 
SET @userDetailsColumns = '' ;
SET @dummySelectQuery = '' ;


set @userDetailsColumns = N'
		null ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		null  ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		null ' + iif(@isReport = 1, '[Email]', 'email') + ',
		null  ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
'

set @dummySelectQuery = N' 
	select top 0 
		' + @userDetailsColumns + '
		' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
		' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
		null ' + @languageHeaderAlias + ',
		null ' + @moduleNameHeaderAlias + ',
		null ' + @moduleTypeHeaderAlias + ',
		null ' + @providerHeaderAlias +',
		null ' + @activityTypeHeaderAlias + ',
		null ' + @activityNameHeaderAlias + ',
		null ' + @activityStatusHeaderAlias + ',
		null ' + @durationHeaderAlias + ',
		null timeSpent,
		null ' + @enrolledOnHeaderAlias + ',
		null ' + @completedOnHeaderAlias + '
		' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
	from Users
	LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
'

IF isnull(@moduleType, 1) = 1  
BEGIN  
    SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'cast(Activities.Activity_Id as nvarchar(100)) as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'1 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @spTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',case   
        when Document_Activity_Details.Activity_Id is not null then  
            ''Go1 Activity''  
        else Constants_Activity_Types.Type_Name   
        end as ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1   
    then ''Completed''  
    else ''In Progress''  
    end as ' + @activityStatusHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
            2 * MAX(Activities.Estimated_Duration)
        )
    ) / 60.0 as decimal(18,2)) timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        2 * MAX(Activities.Estimated_Duration)  
    ) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
            2 * MAX(Activities.Estimated_Duration)
        )
    ) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @spQuery = N'               
    select  
        ' + @spSelectColumns + '  
    from   
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 1') + '  
    inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
    inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
    inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
    ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
    ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
        on Constants_Language.Disprz_Language_Code in (  
            iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
            iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
        )','') + '  
    ' + IIF(@orderBy = 'activityType' or @activityType is not null or @fetchType = 2,'left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id  
        and Document_Activity_Details.file_extn=''zip''  
        and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1','') + '  
    ' + IIF(@orderBy = 'provider' or @provider is not null or @fetchType = 2,'left join MOOC_PARTNERS on IIF(Modules.Module_Metadata = '''',0,cast(JSON_VALUE(Modules.Module_Metadata,''$.moduleCourseType'') as int)) = Partner_Id','') + '  
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
            select min(start_time) start_time, activity_id, user_id   
            from Learner_Activity_Analytics innerActAnalytics  
            where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
            group by activity_id, user_id   
        ) Activity_Audiences ','') + '  
  
    where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
    and Learner_Activity_Analytics.Meta_Data <> ''''
    and Modules.Module_Type=1  
    ' + iif(  
            @activityType is not null,   
            iif(  
                @activityType = 100,   
                ' and Document_Activity_Details.Activity_Id is not null '  
                , ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)))   
        , '') + '  
    ' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '  
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Learner_Activity_Analytics.User_Id,  
        Activities.Activity_ID  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
        ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Document_Activity_Details.Activity_Id','') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name','') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '              
    ' 
END  

IF isnull(@moduleType, 2) = 2 and @activityType is null and @provider is null
BEGIN
SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'null as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'null as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @liveTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null as ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',null as ' + @activityStatusHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Module_Est_Time as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',Cumulative_Time_Spent timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(Cumulative_Time_Spent as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',
		cast(cast(Cumulative_Time_Spent as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
	'

	SET @liveQuery = N'
	select  
        ' + @spSelectColumns + '  
    from  
	' + IIF(@fetchType = 1,'Module_Audiences', '#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id ') + '
	INNER JOIN Modules ON Modules.Module_Id = Module_Audiences.Module_Id AND Modules.Module_Type = 2
	' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
	WHERE Module_Audiences.Is_Complete = 1
	AND Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '
	GROUP BY
	Module_Audiences.User_Id
	' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
	' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '
	' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
	' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Module_Name','') + '
	' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',Module_Type','') + '
	' + IIF(@orderBy = 'duration' or @fetchType = 2,',Module_Est_Time','') + '
	' + IIF(@orderBy = 'timeSpent' or @fetchType = 2,',Cumulative_Time_Spent','') + '
	' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Module_Audiences.Published_On','') + '
	' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Module_Audiences.Completed_On','') + '
	'
END
 
IF isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null  
BEGIN  
set @iltQuery = N'  
select 
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Modules.Module_Id  as nvarchar(100))as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'4 as Entity_Type','') + '  
  
		' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  + '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',''' + @batchTerminology + ''' ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Module_Batches.Batch_Name ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when ((Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0) OR Attendance_Status = ''present'')  
            then ''Completed''  
            when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)  
            then ''In Progress''  
            else  
            ''Not Started''  
            end as ' + @activityStatusHeaderAlias,'') + '  
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',
				(CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
						THEN CAST(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) AS decimal(18, 2))
						WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
							THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
						WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
							THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
						ELSE 0
				END) as ' + @durationHeaderAlias,'') + '  
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',
                CAST(SUM(CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
                        THEN CAST(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) AS decimal(18, 2))
                        WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
                                THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                        WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null AND Session_Start_Date is not null AND Live_Session_Provider_Type = ' + CAST(@Gmeet AS nvarchar(1000)) +' AND ISJson(MP.Meta_Data) = 1 AND CAST(JSON_VALUE(MP.Meta_Data,''$.isBasicGmeet'') as bit) = 1
                                THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                        WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
						THEN CAST(JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'') AS decimal(18, 2))
                    ELSE 0
                END) AS decimal(18, 2)) AS timeSpent', '') + '
        ' + IIF((@orderBy = 'timeSpent' OR @fetchType = 2) AND ISNULL(@isReport, 0) = 1, ',
                CAST(SUM(CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
                        THEN CAST(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) AS decimal(18, 2))
                        WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
                                THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                        WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null AND Session_Start_Date is not null AND Live_Session_Provider_Type = ' + CAST(@Gmeet AS nvarchar(1000)) +' AND ISJson(MP.Meta_Data) = 1 AND CAST(JSON_VALUE(MP.Meta_Data,''$.isBasicGmeet'') as bit) = 1
                                THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                        WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
                        THEN CAST(JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'') AS decimal(18, 2))
                        ELSE 0
                END) AS NVARCHAR(150)) AS [Time Spent (mins)]','') + '
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(#tblClassroomBatches.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,
				',CASE WHEN Module_Audiences.Completed_On IS NOT NULL
				THEN cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) 
				ELSE cast(SWITCHOFFSET(Module_Audiences.Updated_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) END ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    FROM   
    ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 4') + '  
          
    INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID  
    INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID   
    INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id  
	LEFT JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id	
	LEFT JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
	LEFT JOIN MOOC_Partners MP on MP.Partner_Id = Live_Session_To_Entity_Mappings.Live_Session_Provider_Type
	LEFT JOIN Live_Session_To_Entity_Module_Audiences ON Live_Session_To_Entity_Module_Audiences.Entity_Id = Batch_Sessions.Module_SessionRecord_Id AND Module_Audiences.User_Id = Live_Session_To_Entity_Module_Audiences.User_Id
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    WHERE Modules.Module_Type = 4  AND (Batch_Status = 3 OR Live_Session_To_Entity_Mappings.Entity_Id is null)
    AND Module_Audiences.Audience_Metadata IS NOT NULL and Module_Audiences.Audience_Metadata <> ''''  
    and Attendance_Status = ''present''
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
		Module_Batches.Batch_Id,
        Modules.Module_Id,   
        Modules.Module_Name,   
        Module_Audiences.User_Id,   
        Module_Batches.Batch_Name,  
        Modules.Module_Est_Time,  
        Module_Audiences.Is_Complete,  
		#tblClassroomBatches.Attendance_status,
        Module_Audiences.Completion_Percentage,  
        #tblClassroomBatches.Enrolled_On,  
        Module_Audiences.Completed_On,
		Module_Audiences.Updated_On,
		Batch_Start_Date, Batch_End_Date,
		Session_Start_Date, Session_End_Date,
		Live_Session_To_Entity_Mappings.Entity_Id,
		Live_Session_To_Entity_Module_Audiences.Audience_Metadata,
		MP.Meta_Data,
		Live_Session_To_Entity_Mappings.Live_Session_Provider_Type
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  
'  
END  

if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
BEGIN  
    SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'cast(Learner_Activity_Analytics.Activity_Id  as nvarchar(100)) as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'40 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1 
				then ''Completed''
				else ''In Progress''
				end as ' + @activityStatusHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(
					sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
					IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                        JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                        2 * MAX(Activities.Estimated_Duration)
                    )
				) / 60.0 as decimal(18,2)) timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
				sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
				2 * MAX(Activities.Estimated_Duration)  
			) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
				sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
				IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                    JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                    2 * MAX(Activities.Estimated_Duration)
                )
			) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @iltPrePostQuery = N'  
              
    select  
        ' + @spSelectColumns + '  
    from   
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 40') + '  
    inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
    inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
    inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
    ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
    ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
        on Constants_Language.Disprz_Language_Code in (  
            iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
            iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
        )','') + '
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
            select min(start_time) start_time, activity_id, user_id   
            from Learner_Activity_Analytics innerActAnalytics  
            where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
            group by activity_id, user_id   
        ) Activity_Audiences ','') + '  
  
    where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
    and Modules.Module_Type=4  
    ' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)), '') + '   
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Learner_Activity_Analytics.User_Id,  
        Learner_Activity_Analytics.Activity_Id 
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
        ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
        '  + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
'  
END   

if isnull(@moduleType, 3) = 3 and @activityType is null
BEGIN  
    SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'cast(Modules.Module_Id as nvarchar(100)) as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'3 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '		
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @moocTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
				then ''Completed''
				when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
				then ''In Progress''
				else
				''Not Started''
				end as ' + @activityStatusHeaderAlias,'') + '   
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Modules.Module_Est_Time as decimal(18,2)) ' + @durationHeaderAlias,'') + '  
		' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end as decimal(18,2)) as timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @moocQuery = N'               
    select  
        ' + @spSelectColumns + '  
    from   
        ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 3') + ' 
		INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID 
		inner join MOOC_Course_Catalog on MOOC_Course_Catalog.MOOC_Course_ID = Modules.Module_LessonId
		inner join MOOC_PARTNERS on MOOC_PARTNERS.Partner_Id = MOOC_Course_Catalog.Partner_Id        
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
	' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
        on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    WHERE Modules.Module_Type = 3
    and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
	' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Modules.Module_Id,   
        Modules.Module_Name,   
        Module_Audiences.User_Id,   
		Module_Audiences.Cumulative_Time_Spent,
        Modules.Module_Est_Time,  
        Module_Audiences.Is_Complete,  
        Module_Audiences.Completion_Percentage,  
        Module_Audiences.Published_On,  
        Module_Audiences.Completed_On,
		MOOC_PARTNERS.Partner_Name
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  			 
		' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  			
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '                    
    ' 
END  

if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1 and isnull(@provider, 60000) between 60000 and 69999
BEGIN 
SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'Artifacts.Artifact_Id as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'5 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') + '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English''' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Artifacts.Artifact_Name ' + @moduleNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @artifactTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',concat(Constants_Artifact_Providers.Provider_Name, '' - '', Constants_Artifact_Providers.Provider_Type)  ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Artifact_Audiences.Is_Complete = 1
				then ''Completed''
				else ''In Progress'' end as ' + @activityStatusHeaderAlias,'') + '   
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Artifacts.Estimated_Duration_Seconds/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
		' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(
					dbo.MinOfTwo(
						sum(Learner_Artifact_Analytics.Time_Spent), 
						1.5 * max(Artifacts.Estimated_Duration_Seconds)
					) / 60.0 
				as decimal(18,2)) as timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(
					dbo.MinOfTwo(
						sum(Learner_Artifact_Analytics.Time_Spent), 
						1.5 * max(Artifacts.Estimated_Duration_Seconds)
					) / 60.0 
				as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(
					dbo.MinOfTwo(
						sum(Learner_Artifact_Analytics.Time_Spent), 
						1.5 * max(Artifacts.Estimated_Duration_Seconds)
					) / 60.0 
				as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + ' 
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '   
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @artifactQuery = N'               
        select  
        ' + @spSelectColumns + '  
    from   
        ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics','#tblEntities INNER JOIN Learner_Artifact_Analytics
		on  #tblEntities.User_Id = Learner_Artifact_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Artifact_Analytics.Artifact_Id and Entity_Type = 5') + ' 
			INNER JOIN Artifacts ON Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
			INNER JOIN Artifact_Audiences on Artifact_Audiences.User_Id = Learner_Artifact_Analytics.User_Id and Artifact_Audiences.Artifact_Id = Learner_Artifact_Analytics.Artifact_Id
			LEFT JOIN Constants_Artifact_Providers 
				on Artifacts.Artifact_Provider = Constants_Artifact_Providers.Provider_Code
				and Artifacts.Artifact_Provider_Type = Constants_Artifact_Providers.Provider_Type   
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Artifact_Analytics.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + ' 		
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  		
    WHERE  Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
	' + iif(@provider is not null, ' and Constants_Artifact_Providers.Provider_Id = ' + cast(@provider as varchar(100)), '') + '
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Artifacts.Artifact_Id, 
		Artifacts.Artifact_Name, 
		Learner_Artifact_Analytics.User_Id, 
		Artifacts.Estimated_Duration_Seconds,
		Artifact_Audiences.Is_Complete,
		Artifact_Audiences.Enrolled_On,
		Artifact_Audiences.Completed_On,
		Constants_Artifact_Providers.Provider_Type,
		Constants_Artifact_Providers.Provider_Name
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  		        
    ' 
END  

DECLARE @subQuery NVARCHAR(MAX)
SET @subQuery = ''  
IF @spQuery <> ''  
SET @subQuery = @spQuery  

IF @liveQuery <> ''
BEGIN
IF @subQuery <> ''
	SET @subQuery = @subQuery + ' UNION ALL ' + @liveQuery
ELSE
	SET @subQuery = @liveQuery
END
  
IF @iltQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' + @iltQuery  
ELSE  
    SET @subQuery = @iltQuery  
END  

IF @iltPrePostQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' +  @iltPrePostQuery 
ELSE  
    SET @subQuery = @iltPrePostQuery  
END

IF @moocQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' +  @moocQuery 
ELSE  
    SET @subQuery = @moocQuery  
END

IF @artifactQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' +  @artifactQuery 
ELSE  
    SET @subQuery = @artifactQuery  
END

IF(@subQuery <> '')
BEGIN
IF @fetchType = 1  
BEGIN     
	SET @Query = N'  
	insert into #tblEntities  
	select DISTINCT TotalCount,User_Id,Entity_Id,Entity_Type from  
	(  
		select ' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount', 'null as TotalCount') + ',User_Id,Entity_Id,Entity_Type from  
		(  
		' + @subQuery + '  
		)a ' 
		+
		iif(@isReport = 1,
			' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias)+',Entity_Type,Entity_Id ','order by [' + @orderBy + '],Entity_Type,Entity_Id ') + ISNULL(@orderByType,'asc ') + '  
		' + IIF(@fetchType = 1,'OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS ','') + '  
		' + IIF(@fetchType = 1,'FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY','') + '  
	)a 	
	'  
END  
ELSE
BEGIN
	SET @Query = @subQuery + iif(@isReport = 1,
			' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias),'order by [' + @orderBy + '] ') + ISNULL(@orderByType,'asc ')   
END  
END
ELSE IF(@fetchType = 2)
BEGIN  
SET @Query = @dummySelectQuery
END
  
RETURN @Query  
  
END
GO
---- End of Script 16


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO 

CREATE OR ALTER PROCEDURE [dbo].[GetBuzzPostsDetails]	
	@buzzPostId INT
AS
BEGIN

-- DROP TABLE IF EXISTS #tblBuzzPosts

DECLARE 
	@everyOne INT = 1,
	@specificAudience INT = 2,
	@specificContext INT = 3,
	@specificTeam INT = 4,
	@all INT = 5,
	@specific INT = 6,
	@specificModule INT = 7 

CREATE TABLE #tblBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300),
contextImage NVARCHAR(300)
)

INSERT INTO #tblBuzzPosts
	SELECT 
		BuzzPosts.BuzzPost_Id,
		BuzzPosts.Buzz_Context_Id,
		BuzzPosts.Updated_On,
		BuzzPosts.Created_By,
		BuzzPosts.Status,
		CASE 
			WHEN BuzzPosts.BuzzPost_Share_Type = @specificTeam THEN Teams.Team_Name
			WHEN BuzzPosts.BuzzPost_Share_Type = @specificModule THEN Module_Name
			ELSE Skills.Skill_Name
		END AS contextName,
		CASE 
			WHEN BuzzPosts.BuzzPost_Share_Type = @specificModule THEN Module_Image_Url
			ELSE NULL
		END AS contextImage
	FROM BuzzPosts
	LEFT JOIN Skills ON Skills.Skill_ID = BuzzPosts.Buzz_Context_Id
	LEFT JOIN Teams ON Teams.Team_Id = BuzzPosts.Buzz_Context_Id AND BuzzPosts.Buzz_Context_Type = 4
	LEFT JOIN Modules ON Module_ID = BuzzPosts.Buzz_Context_Id
	WHERE BuzzPosts.BuzzPost_Id = @buzzPostId

SELECT 
	BuzzPosts.BuzzPost_Id as buzzPostId,
	BuzzPosts.Created_By as createdBy,
	BuzzPost_Content as buzzPostContent,
	View_Count as viewCount,
	Display_Name as authorName,
	( 
		SELECT
			User_Id,
			Field_Id,
			Field_Value
		FROM User_Meta_Data
		WHERE User_Meta_Data.User_Id = Users.User_Id
		FOR JSON PATH
	) as userMetaListJson,
	Profile_Pic as authorProfileImage,
	Video_Reply_Count as videoReplyCount,
	Audio_Reply_Count as audioReplyCount,
	Buzz_Context_Id as buzzPostContextId,
	BuzzPost_Share_Type as buzzPostShareType,
	Text_Reply_Count as textReplyCount,
	Reply_Count as totalReplyCount,
	contextName,
	contextImage,
	BuzzPosts.Status as status,
	BuzzPosts.Created_On createdOn,
	BuzzPost_Type as buzzPostType,
	( 
		SELECT  
		BuzzPost_Audience.User_Id as userId 
		from BuzzPost_Audience
		where BuzzPost_Audience.BuzzPost_Id = BuzzPosts.BuzzPost_Id
		FOR JSON PATH
	) as audiencesJson,
	BuzzPost_MetaData as buzzPostMetaData,
	( 
		SELECT 
		BuzzPost_Id as buzzPostId,
		Attachment_Id as attachmentId,
		Attachment_MetaData as attachmentMetaData,
		File_Extn as fileExtension,
		Orginal_File_Url as fileUrl,
		Is_Downloadable as isDownloadable
		FROM BuzzPost_Attachments
		WHERE BuzzPost_Id = BuzzPosts.BuzzPost_Id
		FOR JSON PATH
	) as attachmentsJson
	FROM #tblBuzzPosts
INNER JOIN BuzzPosts on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
INNER JOIN Users on BuzzPosts.Created_By = Users.User_Id 
WHERE BuzzPosts.BuzzPost_Id = @buzzPostId

END

GO
---- End of Script 17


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
    DECLARE @inludeAllShareTypes AS BIT;
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @OrderByQuery AS NVARCHAR (MAX);
    DECLARE @OrdeByType AS NVARCHAR (100);
    DECLARE @DateFilterQuery AS NVARCHAR (MAX);
    DECLARE @RelevanceQuery AS NVARCHAR (MAX);
    DECLARE @CommentedQuery AS NVARCHAR (MAX);
    DECLARE @searchQuery AS NVARCHAR (MAX);
    DECLARE @getAllPosts AS BIT;
    SET @inludeAllShareTypes = 0;
    SET @CommentedQuery = '';
    SET @getAllPosts = 0;
    IF (@shareType IS NULL)
        SET @inludeAllShareTypes = 1;
    IF (@relevanceFilters IS NULL
        OR LEN(@relevanceFilters) = 0)
        SET @getAllPosts = 1;
    DECLARE @tblContextIdsCount AS INT;
    SET @tblContextIdsCount = 0;
    DECLARE @tblContextIds TABLE (
        Context_Id INT);
    DECLARE @tblRelevanceIds TABLE (
        Relevance_Id INT);
    IF (@contextIds IS NOT NULL
        AND LEN(@contextIds) > 0)
        BEGIN
            INSERT INTO @tblContextIds
            SELECT Item
            FROM   UTIL_SplitString(@contextIds, ',');
            SELECT @tblContextIdsCount = COUNT(*)
            FROM   @tblContextIds;
        END
    IF (@relevanceFilters IS NOT NULL
        AND LEN(@relevanceFilters) > 0)
        BEGIN
            INSERT INTO @tblRelevanceIds
            SELECT Item
            FROM   UTIL_SplitString(@relevanceFilters, ',');
        END
    DECLARE @canIncludeMyPosts AS BIT;
    DECLARE @canIncludeOtherPosts AS BIT;
    DECLARE @canIncludeCommentedPosts AS BIT;
    SET @canIncludeMyPosts = 0;
    SET @canIncludeOtherPosts = 0;
    SET @canIncludeCommentedPosts = 0;
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 1)
        BEGIN
            SET @canIncludeMyPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 2)
        BEGIN
            SET @canIncludeOtherPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 3)
        BEGIN
            SET @canIncludeCommentedPosts = 1;
        END
    IF (@canIncludeMyPosts = 1
        AND @canIncludeOtherPosts = 1)
        BEGIN
            SET @getAllPosts = 1;
        END
    IF OBJECT_ID('tempdb..#tblProgramIds') IS NOT NULL
        DROP TABLE #tblProgramIds;
    IF OBJECT_ID('tempdb..#tblBuzzPosts') IS NOT NULL
        DROP TABLE #tblBuzzPosts;
    CREATE TABLE #tblProgramIds (
        Program_Id INT
    );
    CREATE TABLE #tblBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblProgramBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblSkillBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblModuleBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblDirectProgramBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblTeamBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblOpenBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblDirectBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblDraftPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblRelevancePosts (
        BuzzPost_Id INT
    );
    CREATE TABLE #tmpBuzzPostss (
        uniqueId            INT            IDENTITY (1, 1) PRIMARY KEY,
        buzzPostId          INT            NOT NULL,
        buzzPostContent     NVARCHAR (MAX) NOT NULL,
        buzzPostContextId   INT            NOT NULL,
        buzzPostShareType   INT            NOT NULL,
        buzzPostContextType INT            NOT NULL,
        buzzPostType        INT            NOT NULL,
        buzzPostMetaData    NVARCHAR (MAX) NOT NULL,
        createdOn           DATETIME       NOT NULL,
        updatedOn           DATETIME       NOT NULL,
        createdBy           INT            NOT NULL,
        status              INT            NOT NULL,
        viewCount           INT            NOT NULL,
        audioReplyCount     INT            NOT NULL,
        videoReplyCount     INT            NOT NULL,
        textReplyCount      INT            NOT NULL,
        totalReplyCount     INT            NOT NULL,
        attachmentsJson     NVARCHAR (MAX),
        isUnRead            BIT            NOT NULL,
        authorId            INT           ,
        authorProfileImage  NVARCHAR (500),
        commentedText       NVARCHAR (MAX),
        contextName         NVARCHAR (200),
        contextImage        NVARCHAR (MAX),
        businessRoleName    NVARCHAR (200)
    );
    CREATE TABLE #tmpUniqueBuzzPostIds (
        buzzPostId INT NOT NULL
    );
    IF @programId IS NOT NULL
        INSERT INTO #tblProgramIds
        SELECT @programId AS Program_Id;
    ELSE
        INSERT INTO #tblProgramIds
        SELECT DISTINCT Program_Id
        FROM   Skill_Users_Mapping
               INNER JOIN
               Skills
               ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
        WHERE  User_Id = @userId;
    IF @inludeAllShareTypes = 1
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblProgramBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   (SELECT TOP 1 Program_Name
                    FROM   Programs
                    WHERE  Program_Id = BuzzPosts.Buzz_Context_Id) AS contextName,
                    NULL AS contextImage
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 1
                   AND ((@tblContextIdsCount = 0
                         AND Buzz_Context_Id IN (SELECT Program_Id
                                                 FROM   #tblProgramIds))
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 3
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Skill_Name AS contextName,
                   NULL As contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   Skill_Users_Mapping
                   ON BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID
                      AND BuzzPost_Share_Type = 3
                   INNER JOIN
                   Skills
                   ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
            WHERE  BuzzPost_Share_Type = 3
                   AND Skill_Users_Mapping.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 7
        BEGIN
            INSERT INTO #tblModuleBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName,
                   Module_Image_URL AS moduleImage
            FROM   BuzzPosts
                   INNER JOIN
                   Module_Audiences
                   ON BuzzPosts.Buzz_Context_Id = Module_Audiences.Module_ID
                      AND BuzzPost_Share_Type = 7
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = Module_Audiences.Module_ID
            WHERE  BuzzPost_Share_Type = 7
                   AND Module_Audiences.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
            INSERT INTO #tblModuleBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName,
                   Module_Image_URL AS moduleImage
            FROM   BuzzPosts
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = BuzzPosts.Buzz_Context_Id
                   INNER JOIN
                   Skill_Users_Mapping AS SU
                   ON SU.Skill_ID = Modules.Skill_ID
                      AND User_Context_Id = 1
                   INNER JOIN
                   Skills AS S
                   ON S.Skill_ID = SU.Skill_Id
            WHERE  BuzzPost_Share_Type = 7
                   AND SU.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = 1
                   AND BuzzPosts.BuzzPost_Id > ISNULL(0, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 2
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblDirectProgramBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 2
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR BuzzPosts.Created_By = @userId)
                   AND (BuzzPost_Type != 1
                        OR Buzz_Context_Id IN (SELECT Program_Id
                                               FROM   #tblProgramIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 4
        BEGIN
            INSERT INTO #tblTeamBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Team_Name AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   Team_Members
                   ON BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id
                      AND BuzzPost_Share_Type = 4
                   INNER JOIN
                   Teams
                   ON Team_Members.Team_Id = Teams.Team_Id
            WHERE  BuzzPost_Share_Type = 4
                   AND (@tblContextIdsCount = 0
                        OR Teams.Team_Id IN (SELECT Context_Id
                                             FROM   @tblContextIds))
                   AND Member_Id = @userId
                   AND Member_Status = 2
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 5
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 5
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 6
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 6
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR (BuzzPosts.Created_By = @userId
                            AND BuzzPost_MetaData NOT LIKE '%journey%'))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @isDraftIncluded = 1
        BEGIN
            INSERT INTO #tblDraftPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
            WHERE  (@inludeAllShareTypes = 1
                    OR BuzzPosts.BuzzPost_Share_Type = @shareType)
                   AND (@tblContextIdsCount = 0
                        OR (BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id
                                                          FROM   @tblContextIds)))
                   AND BuzzPosts.Created_By = @userId
                   AND Status = 1
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    BEGIN
        INSERT INTO #tblBuzzPosts
        SELECT *
        FROM   #tblProgramBuzzPosts
        UNION
        SELECT *
        FROM   #tblSkillBuzzPosts
        UNION
        SELECT *
        FROM   #tblDirectBuzzPosts
        UNION
        SELECT *
        FROM   #tblDirectProgramBuzzPosts
        UNION
        SELECT *
        FROM   #tblTeamBuzzPosts
        UNION
        SELECT *
        FROM   #tblOpenBuzzPosts
        UNION
        SELECT *
        FROM   #tblDraftPosts
        UNION
        SELECT *
        FROM   #tblModuleBuzzPosts;
    END
    SET @totalBuzzCount = (SELECT COUNT(1)
                           FROM   #tblBuzzPosts);
    SET @OrdeByType = CASE WHEN @sortType % 2 = 0 THEN 'asc' ELSE 'desc' END;
    SET @OrderByQuery = (CASE WHEN @sortType < 2 THEN 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc' WHEN @sortType < 4 THEN 'order by BuzzPosts.Updated_On ' + @OrdeByType WHEN @sortType < 6 THEN 'order by BuzzPosts.Created_On ' + @OrdeByType WHEN @sortType < 8 THEN 'order by BuzzPosts.View_Count ' + @OrdeByType WHEN @sortType < 10 THEN 'order by BuzzPosts.Text_Reply_Count ' + @OrdeByType ELSE '' END);
    SET @DateFilterQuery = (CASE WHEN @dateFilterType = 2 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0' WHEN @dateFilterType = 1 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' WHEN @dateFilterType = 4 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' WHEN @dateFilterType = 5 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' WHEN @dateFilterType = 6 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' WHEN @dateFilterType = 7 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' WHEN @dateFilterType = 8 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' WHEN @dateFilterType = 9 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' ELSE '' END);
    IF (@canIncludeCommentedPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT DISTINCT BuzzPost_Comments.BuzzPost_Id
            FROM   BuzzPost_Comments
                   INNER JOIN
                   BuzzPost_Views
                   ON BuzzPost_Comments.View_Id = BuzzPost_Views.View_Id
            WHERE  BuzzPost_Views.User_Id = @userId;
        END
    IF (@canIncludeMyPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT BuzzPost_Id
            FROM   #tblBuzzPosts
            WHERE  Created_By = @userId
                   AND Status = 2;
        END
    IF (@canIncludeOtherPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT BuzzPost_Id
            FROM   #tblBuzzPosts
            WHERE  Created_By != @userId;
        END
    IF ((@searchText IS NULL
         OR @searchText = ''))
        SET @searchQuery = '';
    ELSE
        IF ((@DateFilterQuery IS NOT NULL
             AND @DateFilterQuery != ''))
            SET @searchQuery = ' and BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
        ELSE
            SET @searchQuery = ' where BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
    IF (@getAllPosts != 1)
        BEGIN
            SET @CommentedQuery = ' INNER JOIN #tblRelevancePosts ON BuzzPosts.BuzzPost_Id = #tblRelevancePosts.BuzzPost_Id ';
        END
    SET @Query = '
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
Reply_Count as totalReplyCount,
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

	 case when BuzzPosts.Created_By = ' + CAST (@userId AS VARCHAR (20)) + ' 
	 AND 
	(
		(
			not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' + CAST (@userId AS VARCHAR (20)) + ' 
			) 
			and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
		) 
		OR 
		(
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = ' + CAST (@userId AS VARCHAR (20)) + '  order by Viewed_On desc)
			<
			-- Latest comment posted by other users
			(select top 1 buzzcomment.Commented_On from BuzzPost_Comments buzzcomment JOIN BuzzPost_Views buzzView on 
			buzzcomment.View_Id = buzzView.View_Id  where buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id AND
			buzzView.User_Id != ' + CAST (@userId AS VARCHAR (20)) + '  order by buzzcomment.Commented_On desc)
		)
	)
	then 1
	
	
	when Buzzposts.Created_By != ' + CAST (@userId AS VARCHAR (20)) + ' 
	AND 

	not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' + CAST (@userId AS VARCHAR (20)) + ' 
	)	
	then 1

	else 0

	end
) as bit) as isUnRead,
User_Id as authorId,
Profile_Pic as authorProfileImage,
null as commentedText,
contextName,
contextImage,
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
' + @CommentedQuery + ' ' + @DateFilterQuery + @searchQuery + ' ' + @OrderByQuery + ' OFFSET ' + CAST (@offset AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY';
    IF (@returnData = 1)
        BEGIN
            EXECUTE (@Query);
        END
    INSERT INTO #tmpUniqueBuzzPostIds
    SELECT DISTINCT buzzPostId
    FROM   #tmpBuzzPostss;

    --SET @Query = '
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
totalReplyCount,
attachmentsJson,
isUnRead,
(Select Display_Name from Users where User_Id = authorId) as authorName,
authorProfileImage,
(case when isUnRead = 1
then 
(select top(1)  us.Display_Name as fullName

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
 )
else null end ) as commentedName,
(case when isUnRead = 1
then 
(select top(1)  

			(	
				case when bc.Reply_To_Comment_Id != 0

				then 0 

				else 1 

				end

			) as commentType

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
 )
else null end ) as commentedType,
(case when isUnRead = 1
then 
(select top(1)  

			bc.Commented_On as commentedOn

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
)
else null end ) as commentedOn,
contextName,
contextImage,
businessRoleName	
from #tmpBuzzPostss
INNER JOIN #tmpUniqueBuzzPostIds on #tmpBuzzPostss.buzzPostId = #tmpUniqueBuzzPostIds.buzzPostId
order by uniqueId
END
GO
---- End of Script 18


IF NOT EXISTS (SELECT 1 FROM Application_Settings CROSS APPLY OPENJSON(Setting_Value, '$.adminReportItems') WHERE Setting_id = 48 and JSON_VALUE(value, '$.reportId') = 'downloadablereport')
BEGIN
	UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, 'append $.adminReportItems',
    JSON_QUERY(N'{"name":"Miscellaneous Reports","iconCls":"","enabled":true,"reportViewType":"reports","sectionName":"","url":"https://disprzanalytics-mfe.disprz.com/#downloadableReport","reportId":"downloadablereport"}'))
    WHERE Setting_Id = 48;
END
GO
---- End of Script 19


IF (SELECT CAST(JSON_VALUE(Setting_Value, '$.clientDefaults.isCustomTranslationAvailable') AS BIT) FROM Application_settings WHERE Setting_Id = 42) IS NULL
    BEGIN
		UPDATE Application_Settings 
			SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.isCustomTranslationAvailable',CAST(0 AS BIT)) 
			WHERE Setting_Id = 42
    END
GO
---- End of Script 20

UPDATE BuzzPosts
SET Reply_Count = (
    SELECT COUNT(DISTINCT Comment_Id)
    FROM BuzzPost_Comments AS BC
    WHERE BC.Reply_To_Comment_Id = 0
    AND BC.BuzzPost_Id = BuzzPosts.BuzzPost_Id
)

GO

---- End of Script 21


