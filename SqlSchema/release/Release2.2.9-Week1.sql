-- New App Setting for User Certificate Configuration under System Settings JSON - Setting 42
-- By Vignesh
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.disprzWorkflows') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for disprz workflows under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.disprzWorkflows', 
			JSON_QUERY('{"enabled": false,"workflowEditor": "https://disprzzap.azurewebsites.net/", "allowedNumberOfWorkflows":2}')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for disprz workflow already present under Setting_Id = 42';
GO


-- Add new setting to enable all session attendance should be marked to make the batch completion
IF (Select JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') from Application_Settings where Setting_Id = 44) IS NULL
BEGIN
Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion',CAST(0 AS BIT)) where Setting_Id = 44
END 
GO


CREATE OR ALTER VIEW [dbo].[Classroom_Module_Users]
AS

Select ma.Module_Id,

ma.User_Id,
mb.Batch_Id,
CASE When ISJSON (ma.Audience_metadata) > 0 
THEN CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.participantMode') as int) ELSE 0 END as Batch_user_status, 
CASE 
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.attendance') = 0 then 'present'
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 0
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND
EXISTS
(
	select 
	attendance
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog'))
	with 
	(
		attendance int '$.attendance'
	)
	where attendance = 0
)

THEN 'present'
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 1 
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND
(
	0
	=
	ALL
	(
		select 
		attendance
		from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog'))
		with 
		(
			attendance int '$.attendance'
		)
	)
)
THEN 'present' ELSE 'absent' end as Attendance_status,
CASE 
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') THEN JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.comments')
WHEN ISJSON (ma.participation_log) > 0 AND ISJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) > 0
THEN 
(
	select 
	STRING_AGG(NULLIF(comments,''),',')
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog'))
	with 
	(
		comments NVARCHAR(MAX) '$.comments'
	)
)
ELSE null END as Comments,
(
	select
	COUNT(1) as TotalSessions
	from Batch_Sessions
	where 
	Module_Id = ma.Module_Id and Batch_Id = mb.batch_id
	group by Module_Id,Batch_Id
	union
	select null as TotalSessions
	where not exists
	(
		select
		COUNT(1) as TotalSessions
		from Batch_Sessions
		where 
		Module_Id = ma.Module_Id and Batch_Id = mb.batch_id
		group by Module_Id,Batch_Id
	)
) as TotalSessions,
CASE 
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL 
AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]')
THEN
(
	select 
	COUNT(1)
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog'))
	with 
	(
		attendance int '$.attendance'
	)
	where attendance = 0
)
ELSE
null
END as SessionsAttended,
CASE WHEN (ISJSON (ma.participation_log) > 0 ) THEN JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') ELSE null END as SessionParticipationLog,
ma.Published_On as EnrolledOn,
CASE WHEN 
ISJSON (MODULE.Module_Metadata) > 0 AND JSON_VALUE(ISNULL(NULLIF(MODULE.Module_Metadata,''),'{}'),'$.surveyId') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(MODULE.Module_Metadata,''),'{}'),'$.surveyId') != ''
THEN
1 ELSE 0 END AS isSurveyAvailable,

CASE WHEN exists
(
select 1 from openjson(ma.Audience_metadata) where[key] = 'webhookResponse' and value is not null and value <> ''
)
THEN
1 ELSE 0 END AS isSurveyAttended,

mb.Batch_Status as batchStatus

from  
(

		select 
		Module_ID,
		User_Id,
		Completion_Due_Date,
		Published_On,
		Is_complete,
		Completed_On,
		Updated_On,
		Is_Replay_Accessible,
		Participant_Duration,
		(
		select attendance,comments,sessionParticipationLog,participation.batchId  for json path,WITHOUT_ARRAY_WRAPPER
		) as Participation_Log,
		(
		select enrollmentType,participantMode,audMeta.batchId,webhookResponse  for json path,WITHOUT_ARRAY_WRAPPER
		) as Audience_Metadata,
		Completion_Percentage,
		Cumulative_Time_Spent,
		Enrollment_Type
		from module_audiences
		cross apply
		(
			select JSON_VALUE(Participation_Log,'$.attendance') as attendance,JSON_VALUE(Participation_Log,'$.comments') as comments,JSON_Query(Participation_Log,'$.sessionParticipationLog') as sessionParticipationLog,JSON_VALUE(Participation_Log,'$.batchId') as batchId
			union 
			select 
				attendance,comments,sessionParticipationLog,batchId
				from OPENJSON(Participation_Log,'$.additionalParticipationLogs')
				with (
					attendance int '$.attendance',
					comments NVARCHAR(MAX) '$.comments',
					sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON, 
					batchId int '$.batchId'
				)
		)as participation
		cross apply
		(
			select JSON_VALUE(Audience_Metadata,'$.enrollmentType') as enrollmentType,JSON_VALUE(Audience_Metadata,'$.participantMode') as participantMode,JSON_VALUE(Audience_Metadata,'$.batchId') as batchId,(select value from openjson(Audience_metadata) where[key] = 'webhookResponse')  as webhookResponse
			union 
			select 
				enrollmentType,participantMode,batchId,webhookResponse
				from OPENJSON(Audience_Metadata,'$.additionalBatches')
				with (
					enrollmentType int '$.enrollmentType',
					participantMode int '$.participantMode',
					batchId int '$.batchId',
					webhookResponse NVARCHAR(MAX) '$.webhookResponse'
		)
)as audMeta
 where module_id in (select Module_ID from modules where Module_Type = 4) and audMeta.batchId = participation.batchId
) as ma 

left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.batchId') as int) = mb.batch_id 

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID

GO





CREATE OR ALTER PROCEDURE [dbo].[FilterModuleIds]
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleType INT,
	@partnerId INT,
	@moduleIds VARCHAR(MAX)
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredModuleIds

CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

DECLARE @Query AS NVARCHAR(MAX)

SET @Query = N'
insert into #tblFilteredModuleIds
select DISTINCT Modules.Module_Id from 
Modules 
' + IIF(ISNULL(@programId,0) > 0, 'inner join Skills on Modules.Skill_Id = Skills.Skill_Id inner join Programs on Skills.Program_Id = Programs.Program_Id','') + '
where 
(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))'
+ IIF(@moduleId is not null, ' and Modules.Module_Id = ' + cast(@moduleId as varchar(10)) ,'') 
+ IIF(@skillId is not null, ' and Modules.Skill_Id = ' + cast(@skillId as varchar(10)) ,'') 
+ IIF(@programId is not null, ' and Programs.Program_Id = ' + cast(@programId as varchar(10)) ,'') 
+ IIF(@moduleType is not null, ' and Module_Type = ' + cast(@moduleType as varchar(10)) ,'') 
+ IIF(@moduleIds is not null, ' and Modules.Module_Id in (SELECT value FROM STRING_SPLIT(''' +  @moduleIds + ''','',''))' ,'')
+ case when @partnerId is not null
then
'
and
(
	(
		Module_Type = 1
		and
		IIF(Module_Metadata = '''',0,cast(JSON_VALUE(Module_Metadata,''$.moduleCourseType'') as int)) = ' + cast(@partnerId as varchar(10)) + '
	)
	or
	(
		Module_Type = 3
		and
		exists
		(
			select MOOC_Course_Catalog.Partner_Id from MOOC_Course_Catalog 
			inner join MOOC_PARTNERS on MOOC_Course_Catalog.Partner_Id = MOOC_PARTNERS.Partner_Id
			where Module_LessonId = MOOC_Course_ID and MOOC_Course_Catalog.Partner_Id = ' + cast(@partnerId as varchar(10)) + '
		)
	)
)
'
else
''
end

EXEC(@Query)


select * from #tblFilteredModuleIds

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
		+ IIF(@fromTimePeriod is not null, '
		(
			((Is_Complete = 0 and Completion_Percentage = 0) and Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
			or 
			((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''') 
			or 
			((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
		) 
		and ','')
		+ IIF(@toTimePeriod is not null, '
		(
			((Is_Complete = 0 and Completion_Percentage = 0) and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
			or 
			((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''') 
			or 
			((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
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
	+ IIF(@fromTimePeriod is not null, '
	(
		((Is_Complete = 0 and Completion_Percentage = 0) and Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
		or 
		((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''') 
		or 
		((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@toTimePeriod is not null, '
	(
		((Is_Complete = 0 and Completion_Percentage = 0) and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''') 
		or 
		((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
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
	+ IIF(@fromTimePeriod is not null, '
	(
		((Is_Complete = 0 and Completion_Percentage = 0) and Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
		or 
		((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''') 
		or 
		((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@toTimePeriod is not null, '
	(
		((Is_Complete = 0 and Completion_Percentage = 0) and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''') 
		or 
		((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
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



CREATE OR ALTER FUNCTION [dbo].[GetCumulativeTimeSpentForClassroom](@Module_Id int,@Batch_Id int,@User_Id int,@timeZone varchar(50),@fullDayHours DECIMAL,@startTime DATETIME,@endTime DATETIME)
RETURNS INT
AS BEGIN
	DECLARE @timeSpent INT=0;
	DECLARE @sessionCount INT=0;
	DECLARE @daysDiff INT=0;
	
	SELECT @sessionCount=COUNT(*) FROM Batch_Sessions WHERE Batch_id=@Batch_Id and Module_Id=@Module_Id;
	SELECT 
	@daysDiff = (DATEDIFF(DAY,CAST(SWITCHOFFSET(Batch_Start_Date,datepart(tz,Batch_Start_Date  AT TIME ZONE @timeZone)) as DATETIME),CAST(SWITCHOFFSET(Batch_End_Date,datepart(tz,Batch_End_Date  AT TIME ZONE @timeZone)) as DATETIME))) 
	FROM  
	Module_Batches 
	where Module_Id =  @Module_Id and Batch_Id = @Batch_Id
	and
	(
		(@startTime is null or @endTime is null)
		or
		(Batch_Start_Date >= @startTime and Batch_Start_Date <= @endTime)
	);
	
	IF(@sessionCount>1 and @daysDiff = 0)
	BEGIN
		DECLARE @participationLog NVARCHAR(MAX);
		DECLARE @sessionAttendance table(sessionId int,attendance int);

		SELECT @participationLog=Participation_Log 
		FROM Module_Audiences as ma inner join Modules as m 
		on m.Module_ID=ma.Module_ID 
		where User_ID=@User_Id AND ma.Is_Complete=1 AND m.Module_Type=4 ;

		INSERT INTO @sessionAttendance(sessionId,attendance)
		select sessionId,attendance from openjson(@participationLog,'$.sessionParticipationLog')
		WITH (attendance int,sessionId int)
		WHERE attendance=0;

		SELECT @timeSpent=COALESCE(SUM(DATEDIFF(MINUTE,Session_Start_Date,Session_End_Date)),0) FROM Batch_Sessions as bs
		INNER JOIN @sessionAttendance as sa on bs.Module_SessionRecord_Id=sa.sessionId
		WHERE Module_Id=@Module_Id and Batch_Id=@Batch_Id
		and 
		(
			(@startTime is null or @endTime is null)
			or
			(Session_Start_Date >= @startTime and Session_Start_Date <= @endTime)
		)
		GROUP BY Module_Id,Batch_Id;
	END
	ELSE
		BEGIN
			IF(@daysDiff=0)
				BEGIN
					SELECT @timeSpent=COALESCE(DATEDIFF(MINUTE,Batch_Start_Date,Batch_End_Date),0) FROM Module_Batches
					WHERE Module_Id=@Module_Id and Batch_Id=@Batch_Id
					and
					(
						(@startTime is null or @endTime is null)
						or
						(Batch_Start_Date >= @startTime and Batch_Start_Date <= @endTime)
					)
				END
			ELSE
				BEGIN
					SET @timeSpent=(@daysDiff + 1) * @fullDayHours * 60;
				END
		END
	RETURN @timeSpent;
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

--DROP TABLE IF EXISTS #tblFilterUserIds
--DROP TABLE IF EXISTS #tblSearchUserIds
--DROP TABLE IF EXISTS #tblLeaderboardDetails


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
userScore DECIMAL(18,2),
userFullName NVARCHAR(1000),
userImage NVARCHAR(1000),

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
			'Field_Value_' + cast(fieldId as varchar(10)) + ' = ' + cast(fieldValue as varchar(20))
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
SUM(Points_Earned) as userScore,
First_Name + ' ' + Last_Name as userFullName,
Profile_Pic as userImage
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
group by Leaderboard_Monthly_Summary.User_Id,First_Name,Last_Name,Profile_Pic

SET @totalUsersCount = (select COUNT(1) from #tblLeaderboardDetails)

SELECT top 1 @minYear=Year,@minMonth=Month  from Leaderboard_Monthly_Summary order by Year,Month asc;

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
) as userScore,
First_Name + ' ' + Last_Name as userFullName,
Profile_Pic as userImage
from Users  
left join #tblLeaderboardDetails on Users.User_Id = #tblLeaderboardDetails.userId
where Users.User_Id = @currentUserId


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
	+ IIF(@fromTimePeriod is not null, '
	(
		((Is_Complete = 0 and Completion_Percentage = 0) and Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
		or 
		((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''') 
		or 
		((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@toTimePeriod is not null, '
	(
		((Is_Complete = 0 and Completion_Percentage = 0) and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''') 
		or 
		((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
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

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @orderBy = 'MobileNumber' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%'
BEGIN

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = '(First_Name + '' '' + Last_Name)'
		END
		ELSE IF @orderBy = 'UserId'
		BEGIN
			SET @orderBy = 'User_Name'
		END
		ELSE IF @orderBy = 'MobileNumber'
		BEGIN
			SET @orderBy = 'Mobile_Number'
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
DECLARE @aliasMobileNumber varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'MobileNumber','[Mobile Number]')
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
User_Name as ' + @aliasUserId + ',(First_Name + '' '' + Last_Name) as ' + @aliasUserName + ',Email,Mobile_Number as ' + @aliasMobileNumber + ',ModuleCount as ' + @aliasModuleCount 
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
DECLARE @aliasMobileNumber varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'MobileNumber','[Mobile Number]')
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
Mobile_Number as ' + @aliasMobileNumber + ',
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
	+ IIF(@fromTimePeriod is not null, '
	(
		((Is_Complete = 0 and Completion_Percentage = 0) and Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
		or 
		((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''') 
		or 
		((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@toTimePeriod is not null, '
	(
		((Is_Complete = 0 and Completion_Percentage = 0) and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		((Is_Complete = 1 and Completion_Percentage > 0) and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''') 
		or 
		((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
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



CREATE OR ALTER PROCEDURE GetTopSkillsByEngagement
	@startTime DATETIME,
	@endTime DATETIME
AS
BEGIN

--DROP TABLE IF EXISTS #tblSkillDetails
--DROP TABLE IF EXISTS #tblSelfPacedModuleDetails

CREATE TABLE #tblSkillDetails
(
Skill_Id INT,
Skill_Name NVARCHAR(150),
Time_Spent INT
)

DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

CREATE TABLE #tblSelfPacedModuleDetails
(
Skill_Id INT,
Module_Id NVARCHAR(150),
User_Id INT,
Time_Spent INT
)

insert into #tblSelfPacedModuleDetails
select
Skill_Id,
Modules.Module_Id,
User_Id,
SUM
(
DATEDIFF(MINUTE,Start_Time,End_Time)
) as TimeSpent
from 
Modules
INNER JOIN Module_Activities_Mapping on Modules.Module_Id = Module_Activities_Mapping.Module_Id
INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
where
Module_Type = 1 and Start_Time >= @startTime and Start_Time <= @endTime
group by Skill_Id,Modules.Module_Id,User_Id

-- Get TimeSpent for selfpaced modules aggregated to the Skills
insert into #tblSkillDetails
select
Skills.Skill_Id,
Skill_Name,
AVG
(
Time_Spent
) as TimeSpent
from Skills
INNER JOIN #tblSelfPacedModuleDetails on Skills.Skill_Id = #tblSelfPacedModuleDetails.Skill_Id
group by Skills.Skill_Id,Skill_Name

-- Get TimeSpent for Live modules aggregated to the Skills
insert into #tblSkillDetails
select
Skills.Skill_Id,
Skill_Name,
AVG(Cumulative_Time_Spent)
from Skills
INNER JOIN Modules on Skills.Skill_Id = Modules.Skill_Id
INNER JOIN Module_Audiences on Modules.Module_Id = Module_Audiences.Module_Id
where
Module_Type = 2 and Is_Complete = 1 and Completed_On >= @startTime and Completed_On <= @endTime
group by Skills.Skill_Id,Skill_Name

-- Get TimeSpent for MOOC modules aggregated to the Skills
insert into #tblSkillDetails
select
Skills.Skill_Id,
Skill_Name,
AVG
(
case 
when Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
when Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Completion_Percentage/Module_Est_Time) * 100 as int)
else null end
) as TimeSpent
from Skills
INNER JOIN Modules on Skills.Skill_Id = Modules.Skill_Id
INNER JOIN Module_Audiences on Modules.Module_Id = Module_Audiences.Module_Id
where
Module_Type = 3 and Module_Audiences.Updated_On >= @startTime and Module_Audiences.Updated_On <= @endTime
group by Skills.Skill_Id,Skill_Name

-- Get TimeSpent for Classroom modules aggregated to the Skills
insert into #tblSkillDetails
select
Skills.Skill_Id,
Skill_Name,
AVG
(
NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int),Module_Audiences.User_Id,@timeZone,@fullDayHours,@startTime,@endTime),0)
) as TimeSpent
from Skills
INNER JOIN Modules on Skills.Skill_Id = Modules.Skill_Id
INNER JOIN Module_Audiences on Modules.Module_Id = Module_Audiences.Module_Id
where
Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1
group by Skills.Skill_Id,Skill_Name


select TOP 3 Skill_Id as skillId,Skill_Name as name,AVG(Time_Spent) as countValue
from #tblSkillDetails
group by Skill_Id,Skill_Name order by AVG(Time_Spent) desc

END

GO




/****** Object:  StoredProcedure [dbo].[GetUsersWithCertificates]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

--DIS-3538 Modified Procedure to consider timezoneoffset for valid and issued on
--Start

-- DIS-3940 Added unique number on 10/03/2020

CREATE OR ALTER   PROCEDURE [dbo].[GetUsersWithCertificates]
@offset INT=0,
@limit INT=0,	
@totalCount INT=0 OUTPUT,
@udfFilterCriteria NVARCHAR(MAX) = null,
@certificateTypes NVARCHAR(100)= null,
@issuedBy NVARCHAR(MAX)= null,
@issuedOn NVARCHAR(100)=null,
@validUntil NVARCHAR(1000)=null,
@searchText NVARCHAR(1000)=null,
@emailSearch NVARCHAR(1000)=null,
@userIdSearch NVARCHAR(1000)=null,
@firstNameSearch NVARCHAR(1000)=null,
@lastNameSearch NVARCHAR(1000)=null,
@uniqueIdSearch NVARCHAR(1000)=null,
@timeZoneOffset INT = 0

AS
BEGIN
	DECLARE @Query nvarchar(max);
	DECLARE @ColumnName AS NVARCHAR(MAX);
	DECLARE @limitAndOffsetString NVARCHAR(1000)='';
	DECLARE @whereClause NVARCHAR(MAX)=' where 1=1 ';
	DECLARE @issuedDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @issuedDatePeriods table(datePeriod INT);
	DECLARE @dateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDatePeriods table(datePeriod INT);
	declare @certCount INT=0;
	DECLARE @certificateIdsByFilter NVARCHAR(MAX)='';
	DECLARE @currentDateTime DATETIME;

	SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
	--Applicable Filters
	CREATE TABLE #applicableFilters
	(
	FilterSection varchar(1000),
	FilterName varchar(1000),
	FilterValueId int,
	FilterValueString varchar(1000),
	FilterCount int
	);

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
	SELECT 'certificateType',
	CASE WHEN uc.Certificate_Type=1 THEN 'Internal' ELSE 'External' END
	,uc.Certificate_Type,COUNT(*)
	FROM User_Certificates as uc GROUP BY uc.Certificate_Type;

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueString,FilterCount)
	SELECT DISTINCT 'issuedBy',
	uc.Issuing_Authority,
	uc.Issuing_Authority,
	COUNT(*)
	FROM User_Certificates as uc
	 GROUP BY uc.Issuing_Authority ;



	--Date Filters
	DECLARE @tmpCount INT=0;

	--Issued ON
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Yesterday','issuedOn',1,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','issuedOn',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 7 days','issuedOn',4,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 30 days','issuedOn',5,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 90 days','issuedOn',6,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 180 days','issuedOn',7,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 365 days','issuedOn',8,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days ago','issuedOn',9,@tmpCount);
		SET @tmpCount=0;
	END
	-- Issued on ends here
	--Valid Until

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','validUntil',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Tomorrow','validUntil',3,@tmpCount);
		SET @tmpCount=0;
	END
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 7 days','validUntil',10,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 30 days','validUntil',11,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 90 days','validUntil',12,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 180 days','validUntil',13,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 365 days','validUntil',14,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days','validUntil',15,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL; 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('No Expiry','validUntil',0,@tmpCount);
		SET @tmpCount=0;
	END
	--Valid until end

	--Applicable Filters End
	IF(@searchText IS NOT NULL AND LEN(@searchText)>0 )
	BEGIN
		DECLARE @searchStr nvarchar(max);
		SET @searchStr='%'+@searchText+'%';
		SET @searchStr = ''''+@searchStr+'''';
		SET @whereClause=@whereClause + ' AND (Users.User_Name LIKE '+(@searchStr)+' OR Users.First_Name LIKE '+@searchStr+' OR Users.Last_Name LIKE '+@searchStr+  ' OR Users.Email LIKE '+@searchStr+' ) ';
	END

	IF(@emailSearch IS NOT NULL AND LEN(@emailSearch)>0)
	BEGIN
		DECLARE @emailStr nvarchar(max);
		SET @emailStr='%'+@emailSearch+'%';
		SET @emailStr = ''''+@emailStr+'''';
		SET @whereClause=@whereClause + ' AND Users.Email LIKE '+(@emailStr)+'';
	END

	IF(@userIdSearch IS NOT NULL AND LEN(@userIdSearch)>0)
	BEGIN
		DECLARE @userIdStr nvarchar(max);
		SET @userIdStr='%'+@userIdSearch+'%';
		SET @userIdStr = ''''+@userIdStr+'''';
		SET @whereClause=@whereClause + ' AND Users.User_Name LIKE '+(@userIdStr)+'';
	END

	IF(@firstNameSearch IS NOT NULL AND LEN(@firstNameSearch)>0)
	BEGIN
		DECLARE @firstNameStr nvarchar(max);
		SET @firstNameStr='%'+@firstNameSearch+'%';
		SET @firstNameStr = ''''+@firstNameStr+'''';
		SET @whereClause=@whereClause + ' AND Users.First_Name LIKE '+(@firstNameStr)+'';
	END

	IF(@lastNameSearch IS NOT NULL AND LEN(@lastNameSearch)>0)
	BEGIN
		DECLARE @lastNameStr nvarchar(max);
		SET @lastNameStr='%'+@lastNameSearch+'%';
		SET @lastNameStr = ''''+@lastNameStr+'''';
		SET @whereClause=@whereClause + ' AND Users.Last_Name LIKE '+(@lastNameStr)+'';
	END

	IF(@uniqueIdSearch IS NOT NULL AND LEN(@uniqueIdSearch)>0)
	BEGIN
		DECLARE @uniqueIdStr nvarchar(max);
		SET @uniqueIdStr = ''''+@uniqueIdSearch+'''';
		SET @whereClause=@whereClause + ' AND (uc.Certificate_Type = 1 AND CONCAT_WS(''-'' ,uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+')';
	END
	

	CREATE TABLE #tblFilterUserIds(User_Id INT);
	SELECT @ColumnName= ISNULL(@ColumnName + ',','')
       + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + cast(Field_Id as varchar(10)) + ']' as columnName 
	FROM Organisation_Meta_Data_Definitions) AS columnNames

	IF(@limit>0)
	BEGIN
		DECLARE @nextStatement nvarchar(10) ='';
		SET @limitAndOffsetString='OFFSET '+CAST(@offset as nvarchar)+ ' ROWS FETCH NEXT '+CAST(@limit as varchar)+' ROWS ONLY';
	END

	IF @udfFilterCriteria is not null
	BEGIN
		SELECT @Query= ISNULL(@Query + ' INTERSECT ','') 
			   + filterQuery
		FROM (
		select 'select distinct User_Id from User_Meta_Data where Field_Id = ' + fieldId + ' and Field_Value IN ( '''  + REPLACE(cast(fieldValue as nvarchar(1000)),',',''',''') +  '''' +  ') ' as filterQuery from OPENJSON(@udfFilterCriteria)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(20)  '$.fieldValue'
		)
		) AS filters


		SET @Query =
		N'insert into #tblFilterUserIds ' + @Query



		EXEC(@Query)
		SET @whereClause=@whereClause+N' AND Users.User_Id  in ( select User_Id from #tblFilterUserIds) ';
						


	END

	IF(@certificateTypes IS NOT NULL AND LEN(@certificateTypes)>0)
	BEGIN
		SET @whereClause=@whereClause+N' AND uc.Certificate_Type in (' +@certificateTypes+ ')';
	END

	IF(@issuedBy IS NOT NULL AND LEN(@issuedBy)>0)
	BEGIN
		DECLARE @issuedByStr nvarchar(max);
		set @issuedByStr = ''''+replace(@issuedBy,',',''',''')+'''';
		SET @whereClause=@whereClause+N' AND uc.Issuing_Authority in (' + @issuedByStr +')';
	END
	IF(@issuedOn IS NOT NULL AND LEN(@issuedOn)>0)
	BEGIN
		insert into @issuedDatePeriods SELECT Item FROM UTIL_SplitString(@issuedOn,',');
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=1)) --YESTERDAY
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=4)) --LAST 7 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=5)) --LAST 30 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=6)) --LAST 90 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=7)) --LAST 180 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=8)) --LAST 365 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=9)) --Greater than 365 Days ago
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365;
	END

	IF(@validUntil IS NOT NULL AND LEN(@validUntil)>0)
	BEGIN
		insert into @validityDatePeriods SELECT Item FROM UTIL_SplitString(@validUntil,',');	
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0;		
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=3)) --Tomorrow
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=10)) --Next 7 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=11)) --Next 30 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=12)) --Next 90 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=13)) --Next 180 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=14)) --Next 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=15)) --Greater than 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=0)) --No Expiry
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL;
	END
	
	DECLARE @uniqueCertificates table(User_Certificate_ID INT);
	declare @tmp varchar(max);
	 
	IF((@validUntil IS NOT NULL AND LEN(@validUntil)> 0) AND (@issuedOn IS NOT NULL AND LEN(@issuedOn) > 0))
	BEGIN
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates INTERSECT
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	END
	ELSE
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates UNION
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	SET @tmp = '';
	SELECT @certCount=COUNT(DISTINCT User_Certificate_Id) from @uniqueCertificates;
	IF(@certCount>1)
	BEGIN
		select @tmp = @tmp + CAST( User_Certificate_Id AS VARCHAR) + ',' from @uniqueCertificates; 
		select @tmp=SUBSTRING(@tmp, 0, LEN(@tmp));
	END
	ELSE IF(@certCount=1)
		SELECT @tmp=CAST(User_Certificate_Id AS VARCHAR) from @uniqueCertificates;
	SET @certificateIdsByFilter=@certificateIdsByFilter+@tmp;	
	IF(LEN(@certificateIdsByFilter)>0)
		SET @whereClause=@whereClause + ' AND uc.User_Certificate_ID in ('+@certificateIdsByFilter+')';
	DECLARE @QueryWithoutLimit NVARCHAR(MAX);
	DECLARE @CountQuery NVARCHAR(MAX);
	DECLARE @orderbyClause NVARCHAR(MAX);
	SET @orderbyClause=N' order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) ';
	SET @QueryWithoutLimit=N'
	SELECT
	Users.User_Id as [userId],
	(ISNULL(Users.First_Name,'''') + '' '' + ISNULL(Users.Last_Name,'''')) as [userFullName],
	Users.User_Name as [userName],
	Users.User_Status as [userStatus],
	Users.Email as [email],
	CASE WHEN uc.Certificate_Type=1 THEN m.Module_Name ELSE uc.Course_Accreditation_Name END as [courseAccreditationName],
	uc.Issuing_Authority as [issuingAuthority],
	uc.Certificate_Type as [certificateType],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Issued_On) as [issuedOn],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Valid_Until) as [validUntil],
	uc.User_Certificate_ID as [userCertificateId],
	uc.Certificate_Entity_Id as [certificateEntityId],
	uc.Certificate_Image_URL as [certificateImageUrl],
	uc.Updated_On as [updatedOn],
	uc.MetaData as [metaData],
	CASE WHEN uc.Certificate_Type = 1
	THEN
	CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd''))
	ELSE
	NULL
	END as uniqueId,
	uc.Certificate_PDF_URL as [certificatePdfUrl],
	' + @ColumnName + '
	from Users
	left outer join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	inner join User_Certificates as uc on Users.User_Id = uc.User_Id
	LEFT OUTER join Module_Audiences as mad on uc.Certificate_Entity_Id = mad.Module_id  AND uc.User_Id = mad.User_Id
	left outer join Modules as m on m.Module_Id=uc.Certificate_Entity_Id ' + @whereClause + ' ';
	SET @Query = @QueryWithoutLimit +@orderbyClause + @limitAndOffsetString;
	SET @CountQuery=N'
	SELECT COUNT(1) FROM ( ' + @QueryWithoutLimit + ' ) actualQuery';
	Select * from #applicableFilters;	
	EXEC (@Query);
	CREATE TABLE #countTable (totalCount int);
	INSERT INTO #countTable
	EXEC (@CountQuery);
	SELECT @totalCount=totalCount from #countTable;
END




