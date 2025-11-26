

Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.journeyFeatureConfiguration.journeySequenceWebUrl ',N'https://standardjourneys-mfe.disprz.com/') where Setting_Id = 42
GO
---- End of Script 1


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

DECLARE @excludeMissedModulesInTodo BIT = (SELECT JSON_VALUE(Setting_Value,'$.clientDefaults.excludePastDueModulesInTodo') FROM Application_Settings  WHERE Setting_Id = 42)

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

-- ArtifactTimeSpent refers to Artifact Learning Hours here. 
-- The estimated duration of the artifact is considered if the time spent by the user is greater than the estimated time for the artifact.
DECLARE @artifactTimeSpentMinutes INT = 0;
-- Check whether artifact is enabled and then get the artifact time spent
IF (select JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') from Application_Settings where Setting_Id = 44) = 'true' 
BEGIN
	select  
		@artifactTimeSpentMinutes = isnull(
			sum(
				case when Artifacts.Estimated_Duration_Seconds < Artifact_Audiences.Cumulative_Time_Spent then
					Artifacts.Estimated_Duration_Seconds
				else 
					Artifact_Audiences.Cumulative_Time_Spent
				end
			) / 60, 0
		)
		from Artifact_Audiences
		inner join Artifacts on Artifacts.Artifact_Id = Artifact_Audiences.Artifact_Id
		where user_id = @userId
END

-- Module Related Analytics
--DROP TABLE IF EXISTS #tblSelfPacedModules
--DROP TABLE IF EXISTS #tblClassRoomModules
--DROP TABLE IF EXISTS #tblUserModuleDetails

CREATE TABLE #tblClassRoomModules
(
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT,
	Attendance INT
)

CREATE TABLE #tblSelfPacedModules
(
	Module_Id INT,
	Estimated_Duration INT
)

CREATE TABLE #tblUserModuleDetails
(
	Module_Id INT,
	Module_Type INT,
	Module_Due_Date DATETIME,
	Completion_Due_Date DATETIME,
	Module_Metadata NVARCHAR(MAX),
	Module_State INT,
	Module_Est_Time INT,
	Audience_Metadata NVARCHAR(MAX),
	Is_Complete BIT,
	Completion_Percentage FLOAT,
	Cumulative_Time_Spent INT
)

insert into #tblUserModuleDetails
select
distinct Module_Audiences.Module_Id,
Module_Type,
Module_Due_Date,
Completion_Due_Date,
Module_Metadata,
Module_State,
Module_Est_Time,
Audience_Metadata,
Is_Complete,
Completion_Percentage,
Cumulative_Time_Spent
from Module_Audiences
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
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

insert into #tblClassRoomModules
select Module_Id,cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int),
(
	select TOP 1 Batch_Status from Module_Batches where  Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) 
)batchStatus
,
(
	select TOP 1 1 as attendance from Classroom_Module_Session_Users where Module_Id = #tblUserModuleDetails.Module_Id and User_Id = @userId and Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) and Attendance_Status = 1
) 
from #tblUserModuleDetails
where
Module_Type = 4

insert into #tblSelfPacedModules
select
#tblUserModuleDetails.Module_Id,
SUM(Estimated_Duration/60) as Estimated_Duration
from #tblUserModuleDetails
inner join Module_Activities_Mapping on #tblUserModuleDetails.Module_Id = Module_Activities_Mapping.Module_Id
inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id 
inner join Activities on Learner_Activity_Completion.Activity_Id = Activities.Activity_Id
where 
User_Id = @userId
and Module_Type = 1
group by #tblUserModuleDetails.Module_Id

select 
@enrolledModulesCount = COUNT(#tblUserModuleDetails.Module_Id),
@completedModulesCount = COUNT(case when Is_Complete = 1 then 1 else null end),
@missedModulesCount = COUNT
(
	case when Is_Complete <> 1 
	then
		case when Module_Type = 1
		then
			case when --SP Modules locked after due date, and due date is before current time, is considered Missed
				Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and cast(JSON_VALUE(Module_Metadata,'$.isDueLockNeeded') as bit) = 1
				and Module_Due_Date is not null and DATEDIFF(MINUTE,Module_Due_Date,GETUTCDATE()) > 0
			then 
				1
			WHEN 
			(@excludeMissedModulesInTodo = 1 AND Completion_Due_Date < GETUTCDATE())
			THEN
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
					-- Shouldn't count the non started module for missed module count as per the ticket DIS-8224
					--or(Module_State = 1 and DATEDIFF(minute,GETUTCDATE(),cast(JSON_VALUE(Module_Metadata,'$.scheduledDate') as datetime)) < 60) -- when a trainer has forgot to start the session with-in an hour from scheduled time it should get rescheduled. From learner pperspective this will be a missed module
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
				when Module_Type = 1 then NULLIF(Estimated_Duration,0)
				when Module_Type = 2 and Is_Complete = 1 and Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'),JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0)
				when Module_Type = 4 and Is_Complete = 1 and Audience_Metadata is not null and Audience_Metadata <> '' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(#tblUserModuleDetails.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int),@timeZone,@fullDayHours),0)
				when Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
				when Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Completion_Percentage/Module_Est_Time) * 100 as int)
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
from #tblUserModuleDetails
left join #tblSelfPacedModules on #tblUserModuleDetails.Module_Id = #tblSelfPacedModules.Module_Id
left join #tblClassRoomModules on #tblUserModuleDetails.Module_Id = #tblClassRoomModules.Module_Id

set @timeSpentMinutes = @timeSpentMinutes + @artifactTimeSpentMinutes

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

---- End of Script 2


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ======================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent summary analytics
-- ======================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentSummaryAnalytics]
(
    @udfFilterJson NVARCHAR(MAX),
    @offset INT,
    @fetchCount INT,
    @adminUserId INT,
    @firstName NVARCHAR(100),
    @lastName NVARCHAR(100),
    @userName NVARCHAR(150),
    @email NVARCHAR(150),
    @userStatus INT,
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(50),
    @fromTimePeriod DATETIME,
    @toTimePeriod DATETIME,
    @searchText NVARCHAR(150),
    @isReport BIT,
	@includeTotalCount BIT,
    @outputColumnNames NVARCHAR(MAX) = ''
)
AS
BEGIN
    set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
    set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

    declare @totalCount bigint = 0;
    declare @udfSummaryColumn nvarchar(max);
    declare @udfSummaryColumnWithAlias nvarchar(max);
    declare @subAdminFilter nvarchar(max);

    declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
    declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit)
    from Application_Settings
    where  Setting_Id = 33);
    declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

    declare @moduleTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_module' and Language = 'en')
    declare @artifactTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_artefact' and Language = 'en')
    declare @spTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
    declare @iltTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_classroom_module' and Language = 'en')
    declare @moocTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_mooc_module' and Language = 'en')

    declare @artifactTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @artifactTerminology + ' (mins)]', 'timeSpentArtifacts')
    declare @iltPrePostTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' Materials (mins)]', 'timeSpentILTPrePostReads')
    declare @iltTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' (mins)]', 'timeSpentILT')
    declare @spTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @spTerminology + ' (mins)]', 'timeSpentSP')
    declare @go1TimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On Go1 ' + @moduleTerminology + ' (mins)]', 'timeSpentGo1')
    declare @moocTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @moocTerminology + ' (mins)]', 'timeSpentMooc')
    declare @totalTimeSpentHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Total Time Spent (mins)]', 'totalTimeSpent')
    declare @userIdHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[User ID]', 'userId')
    declare @userNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[User Name]', 'userName')
    declare @emailHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Email]', 'email')
    declare @userStatusAlias VARCHAR(300) = iif(@isReport = 1, '[User Status]', 'userStatus')

CREATE TABLE #tblTimeSpentQueries
(
    header nvarchar(200),
    column_name nvarchar(200),
    query nvarchar(max)
)

CREATE TABLE #tblSummaryReport
(
    User_Id int,
    Time_Spent_Artifact decimal(18, 2),
    Time_Spent_ILT_PrePostReads decimal(18, 2),
    Time_Spent_ILT decimal(18, 2),
    Time_Spent_SP decimal(18, 2),
    Time_Spent_Go1 decimal(18, 2),
    Time_Spent_Mooc decimal(18, 2),
    Total_Time_Spent decimal(18, 2)
)

    -- default order by field
    SET  @orderBy = ISNULL(@orderBy,'userName')

    -- Sub Admin Filter
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
            (select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ')
    from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
        from Admin_User_Data_Access_Restrictions
        where Admin_user_id = @adminUserId
        group by admin_user_id, field_id
                  ) as tmp)
        , '');

-- udf filter
IF @udfFilterJson is not null
begin
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
                    (
                        select
            string_agg(
                                    case when fieldValue is null
                                             then
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
                                         else
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'
                                        end,
                                    ' and '
                                )
        from OPENJSON(@udfFilterJson)
                                      WITH
                                          (
                                          fieldId   NVARCHAR(20)   '$.fieldId',
                                          fieldValue  NVARCHAR(300)  '$.fieldValue'
                                          )as udfFilter
                    )
                , '')
end

    -- first name filter
    if ISNULL(@firstName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''

    -- last name filter
    if ISNULL(@lastName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''

    -- user name filter
    if ISNULL(@userName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''

    -- email filter
    if ISNULL(@email, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''

    -- user status filter
    if ISNULL(@userStatus, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
	
	set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' (Users.Is_Archived is null or Users.Is_Archived <> 1) '

    print(@whereQuery)

    if ISNULL(@searchText, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
        (
            Users.First_Name like ''%' + @searchText + '%''
            or Users.Last_Name like ''%' + @searchText + '%''
            or Users.User_Name like ''%' + @searchText + '%''
            or Users.Email like ''%' + @searchText + '%''
        )
        '

    IF isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1
BEGIN
        set @query = N'
            select @totalCount = count(1) 
            from Users
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery;
exec sp_executesql @query, N'@totalCount bigint out', @totalCount out
END

DECLARE @includetblSummaryReport BIT = 1
if isnull(@isReport, 0) <> 1 and @orderBy in (@artifactTimeSpentAlias,@iltPrePostTimeSpentAlias,@iltTimeSpentAlias,@spTimeSpentAlias,@go1TimeSpentAlias,@moocTimeSpentAlias)
begin
    SET @includetblSummaryReport = 0
end

    if @isArtifactAvailable = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @artifactTimeSpentAlias, 'Time_Spent_Artifact', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(
                        dbo.MinOfTwo(
                            sum(Learner_Artifact_Analytics.Time_Spent), 
                            1.5 * max(Artifacts.Estimated_Duration_Seconds)
                        ) / 60.0 
                    as decimal(18,2)) as timeSpent,
                    Learner_Artifact_Analytics.User_Id
                from Learner_Artifact_Analytics '
		+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Artifact_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
                ' inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
                where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                group by Artifacts.Artifact_Id, Learner_Artifact_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltPrePostTimeSpentAlias, 'Time_Spent_ILT_PrePostReads', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(
                    dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        (2 * MAX(Activities.Estimated_Duration))
                    ) / 60.0
                as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
            ' inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type = 4 -- ILT
            group by Activities.Activity_Id, Learner_Activity_Analytics.User_Id
        ) tmp
        group by user_id
    ');


insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltTimeSpentAlias, 'Time_Spent_ILT', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent,
                Module_Audiences.User_Id
            FROM Module_Audiences '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+
            ' INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
                AND Module_Batches.Batch_Id = Module_Audiences.Audience_Batch_Id 
            WHERE Modules.Module_Type = 4
            AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
            and Module_Audiences.Is_Complete = 1
            and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            group by Modules.Module_Id, Module_Audiences.User_Id
        ) as tmp
        group by user_id
    ');

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @spTimeSpentAlias, 'Time_Spent_SP', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
                cast(dbo.MinOfTwo(
                    sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                    2 * MAX(Activities.Estimated_Duration)
                ) / 60.0 as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
            ' inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
            left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type=1 -- SP
            and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
            group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
        ) as tmp
        group by user_id
    ')

    if @isGo1Available = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @go1TimeSpentAlias, 'Time_Spent_Go1', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        2 * MAX(Activities.Estimated_Duration)
                    ) / 60.0 as decimal(18,2)) timeSpent,
                    Learner_Activity_Analytics.User_Id 
                from Learner_Activity_Analytics '
		+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
                ' inner join Module_Activities_Mapping on Learner_Activity_Analytics.Activity_ID = Module_Activities_Mapping.Activity_Id
                inner join Activities ON Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
                inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
                inner join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                and Modules.Module_Type=1 -- SP
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
                group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values(@moocTimeSpentAlias, 'Time_Spent_Mooc', N'
        select
            cast(sum(
                case when Module_Audiences.Cumulative_Time_Spent > 0 then
                    dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
                else 
                    (Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
                end
            )
            as decimal(18,2)) timeSpent,
            Module_Audiences.User_Id
        from Module_Audiences '
	+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+
        ' inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
        where Modules.Module_Type=3 -- MOOC
        and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        group by Module_Audiences.User_Id
    ');

SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    if (not exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy) and @orderBy != @totalTimeSpentHeaderAlias) or isnull(@isReport, 0) = 1
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select user_id from (
                select 
                    Users.User_Id,
                    Users.User_Name ' + @userIdHeaderAlias + ',
                    Users.First_Name + '' '' + Users.Last_Name ' + @userNameHeaderAlias + ',
                    Users.Email ' + @emailHeaderAlias + ',
                    case
                        when Users.User_Status = 1 then
                            ''Active''
                        when Users.User_Status = 2 then
                            ''Inactive''
                        when Users.User_Status = 3 then
                            ''Locked''
                        when Users.User_Status = 4 then
                            ''Guest''
                        else ''Unknown''
                    end as ' + @userStatusAlias + '
                    ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
                from users 
                left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
                ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         ' ) tmp ' +
                         iif(@isReport = 1, ' order by [User Name] ',
                             iif(@orderBy = @totalTimeSpentHeaderAlias, '', 'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
                 OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
                 FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                                 )
                             )
        exec(@query)
end

    if @orderBy = @totalTimeSpentHeaderAlias
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select users.user_id 
            from users 
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery
        exec(@query)
end

    if isnull(@isReport, 0) <> 1 and exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy)
begin
        set @query = N'
            insert into #tblSummaryReport (user_id, ' + (select column_name
        from #tblTimeSpentQueries
        where header = @orderBy) + ') 
            select users.user_id,  tmp.timeSpent
            from users 
            left join (
                ' + (select query
        from #tblTimeSpentQueries
        where header = @orderBy) + '
            ) tmp on tmp.user_id = users.user_id
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         'order by tmp.timeSpent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
        exec(@query)
end


    declare @timeSpentQuery nvarchar(max)
    declare @column nvarchar(200) = (select column_name
    from #tblTimeSpentQueries
    where header = @orderBy)

    --loop through other columns and then update the column values
    declare query_cursor cursor for
select column_name, query
from #tblTimeSpentQueries
where header != @orderBy

    open query_cursor

    fetch next from query_cursor into @column, @timeSpentQuery

    while @@FETCH_STATUS = 0
begin
        set @query = N'
            update t1
                set t1.' + @column + ' = t2.timeSpent
            from #tblSummaryReport t1 
            inner join (
            ' + @timeSpentQuery + '
            ) as t2 on t1.user_id = t2.user_id'

        exec(@query)

        fetch next from query_cursor into @column, @timeSpentQuery
end

CLOSE query_cursor  
DEALLOCATE query_cursor

update #tblSummaryReport
set Total_Time_Spent = ISNULL(Time_Spent_Artifact, 0)
    + ISNULL(Time_Spent_Go1, 0)
    + ISNULL(Time_Spent_ILT, 0)
    + ISNULL(Time_Spent_ILT_PrePostReads, 0)
    + ISNULL(Time_Spent_Mooc, 0)
    + ISNULL(Time_Spent_SP, 0)

    set @query = N'
        select 
            ' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
            Users.User_Name ' + @userIdHeaderAlias + ',
            Users.First_Name + '' '' + Users.Last_Name ' + @userNameHeaderAlias + ',
            Users.Email ' + @emailHeaderAlias + ',
            case
                when Users.User_Status = 1 then
                    ''Active''
                when Users.User_Status = 2 then
                    ''Inactive''
                when Users.User_Status = 3 then
                    ''Locked''
                when Users.User_Status = 4 then
                    ''Guest''
                else ''Unknown''
            end as ' + @userStatusAlias + ',
            ' + iif(@isArtifactAvailable = 1, '#tblSummaryReport.Time_Spent_Artifact ' + @artifactTimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_ILT_PrePostReads ' + @iltPrePostTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_ILT ' + @iltTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_SP ' + @spTimeSpentAlias + ',
             ' + iif(@isGo1Available = 1, '#tblSummaryReport.Time_Spent_Go1 ' + @go1TimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_Mooc ' + @moocTimeSpentAlias + ',
            #tblSummaryReport.Total_Time_Spent ' + @totalTimeSpentHeaderAlias + '
            ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
        from Users
        inner join #tblSummaryReport on #tblSummaryReport.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id'
        + iif(@orderBy = @totalTimeSpentHeaderAlias,
              ' order by #tblSummaryReport.Total_Time_Spent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                     , iif(@isReport = 1, ' order by [User Name] ', ''))

SET @query = IIF(ISNULL(@outputColumnNames, '') <> '' , ' select ' + @outputColumnNames +' from ('+ @query +') as U ', @query)
    exec(@query)
END
GO

---- End of Script 3


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE MarkActivityAsComplete
	@activityId INT,
	@moduleId INT,
	@userId INT
AS
BEGIN


DECLARE @activityCompletionRowsAffectedCount INT = 0;
DECLARE @moduleSummaryRowsAffectedCount INT = 0;
DECLARE @skillAnalyticsRowsAffectedCount INT = 0;

-- Activity Completion Update or Insert --
UPDATE Learner_Activity_Completion set Is_Complete = 1, Updated_On = GETUTCDATE(),Completed_On = GETUTCDATE()
		where Activity_Id = @activityId AND User_Id = @userId 

SELECT @activityCompletionRowsAffectedCount = @@ROWCOUNT

IF @activityCompletionRowsAffectedCount = 0
	BEGIN
		
		   INSERT INTO Learner_Activity_Completion (Activity_Id,User_Id,Is_Complete,Completion_Metadata,
		   Completed_On,Cumulative_Time_Spent,Updated_On)
		   VALUES (@activityId,@userId,1,'',GETUTCDATE(),0,GETUTCDATE());
		-- #End Activity Completion Insert --
	END

-- Learner module summary Update or Insert -- 
 UPDATE Learner_Module_Summary SET Updated_On = GETUTCDATE(), 
	   Completed_Activities = (Completed_Activities + 1) WHERE Module_Id = @moduleId AND User_Id = @userId

SELECT @moduleSummaryRowsAffectedCount = @@ROWCOUNT

IF @moduleSummaryRowsAffectedCount = 0
	BEGIN
		INSERT INTO Learner_Module_Summary (Module_Id,User_Id,Completed_Activities,Updated_On) VALUES 
	   (@moduleId,@userId,1,GETUTCDATE()) 
	END
-- #End Learner module summary check and Insert --



-- Learner_Skill_Analytics check and Insert --
CREATE TABLE #moduleRecord
(
	 moduleId INT,
	 skillId INT,
	 moduleType INT,
	 activityCount INT
)
INSERT INTO #moduleRecord
	Select Module_ID,Skill_ID,Module_Type,(Select count(distinct JSON_VALUE(Mapping_Meta_Data,'$.groupId')) from Module_Activities_Mapping where Module_Id = @moduleId) from Modules where Module_ID = @moduleId

DECLARE @moduleType INT = (Select top 1 moduleType from #moduleRecord);
DECLARE @skillId INT = (Select top 1 skillId from #moduleRecord);
DECLARE @activityCount INT = (Select top 1 activityCount from #moduleRecord);

IF(@moduleType = 1)
	BEGIN
	-- // Commenting this as part of DIS-7130
	---- # Learner_Skill_Analytics Update OR Insert --
	--	UPDATE Learner_Skill_Analytics SET Completed_Activities_Count = Completed_Activities_Count + 1,
	--	Completed_Activities_Percentage = (CAST(Completed_Activities_Count + 1  AS DECIMAL(18,2))/ @activityCount)*100,
	--	Updated_On = GETUTCDATE() 
	--	WHERE Skill_Id = @skillId AND User_Id = @userId

	--	SELECT @skillAnalyticsRowsAffectedCount = @@ROWCOUNT;
	--	IF @skillAnalyticsRowsAffectedCount = 0
	--		BEGIN
	--			INSERT INTO Learner_Skill_Analytics 
	--			(Skill_Id,User_Id,Completed_Activities_Count,Cumulative_Time_Spent,Completed_Activities_Percentage,Updated_On) values
	--			(@skillId,@userId,1,0,(CAST(1  AS DECIMAL(18,2))/@activityCount) * 100,GETUTCDATE())
	--		END
	---- #End Learner_Skill_Analytics check and Insert --

		-- Learner Module Completion --

		CREATE TABLE #completedActivities
		(
			activityId INT,
			groupId NVARCHAR(MAX)
		)

		CREATE TABLE #availableActivities
		(
			activityId INT,
			groupId NVARCHAR(MAX)
		)

		CREATE TABLE #completedMandatoryActivites
		(
			activityId INT,
			groupId NVARCHAR(MAX)
		)

		CREATE TABLE #mandatoryActivities
		(
		  activityId INT,
		  groupID NVARCHAR(MAX)
		)

		INSERT INTO #completedActivities
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Learner_Activity_Completion lac on maa.Activity_Id = lac.Activity_Id
			AND lac.User_Id = @userId
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId 

		INSERT INTO #completedMandatoryActivites
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Learner_Activity_Completion lac on maa.Activity_Id = lac.Activity_Id
			AND lac.User_Id = @userId
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId and a.Is_Mandatory = 1

		INSERT INTO #mandatoryActivities
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId and a.Is_Mandatory = 1

		INSERT INTO #availableActivities
			Select maa.Activity_ID,JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping maa
			JOIN Activities a on maa.Activity_Id = a.Activity_Id
			WHERE maa.Module_ID = @moduleId

		DECLARE @completedActivitiesCount INT = (select count(distinct groupId) from #completedActivities);
		DECLARE @availableActivitiesCount INT  = (Select count(distinct groupId) from #availableActivities);


		-- Some mandatory activities are incomplete --
		IF EXISTS (Select activityId from #mandatoryActivities WHERE NOT EXISTS(Select 1 from #completedMandatoryActivites 
		WHERE #completedMandatoryActivites.groupId = #mandatoryActivities.groupID))
			BEGIN
				UPDATE Module_Audiences SET Completion_Percentage = CAST((CAST(@completedActivitiesCount  AS DECIMAL(18,2))
				/ @availableActivitiesCount) * 100 AS decimal(18,2)),Updated_On = GETUTCDATE() WHERE Module_ID = @moduleId AND User_Id = @userId
			END
		ELSE
			BEGIN

				-- Updating Time spent --
				UPDATE Module_Audiences SET Cumulative_Time_Spent = (SELECT SUM(DATEDIFF(MINUTE,la.Start_Time,la.End_Time)) from Module_Activities_Mapping maa
					JOIN Learner_Activity_Analytics la on maa.Activity_ID = la.Activity_Id
					AND la.User_Id = @userId where maa.Module_ID = @moduleId) ,Updated_On = GETUTCDATE()
						WHERE Module_ID = @moduleId AND User_Id = @userId


					-- All mandatory activities are completed and module not marked as completed --
				IF EXISTS(Select 1 from Module_Audiences WHERE Module_ID = @moduleId AND User_Id = @userId AND Is_Complete = 0)
					BEGIN
						UPDATE Module_Audiences SET Completion_Percentage = 
						CAST((CAST(@completedActivitiesCount AS DECIMAL(18,2))
						/ @availableActivitiesCount * 100) AS decimal(18,2)),
						Is_Complete = 1, Completed_On = GETUTCDATE(),Updated_On = GETUTCDATE()
						WHERE Module_ID = @moduleId AND User_Id = @userId

						-- Updating completed module count in skill analytics --
						UPDATE Learner_Skill_Analytics SET Completed_Modules_Count = Completed_Modules_Count + 1,
						Completed_Modules_Percentage = (CAST(Completed_Modules_Count + 1   AS DECIMAL(18,2)) / (Select count(*) from Module_Audiences ma
						JOIN Modules m on ma.Module_ID = m.Module_ID
						JOIN Learner_Skill_Analytics lsa on m.Skill_ID = lsa.Skill_Id AND lsa.User_Id = @userId
						WHERE m.Skill_ID = @skillId
						AND ma.User_Id = @userId) *100),
						Updated_On = GETUTCDATE()
						WHERE Skill_Id = @skillId AND User_Id = @userId
					END
				ELSE
					BEGIN
						UPDATE Module_Audiences SET Completion_Percentage = 
						CAST((CAST(@completedActivitiesCount AS DECIMAL(18,2))
						/ @availableActivitiesCount * 100) AS decimal(18,2)),Updated_On = GETUTCDATE()
						WHERE Module_ID = @moduleId AND User_Id = @userId

						UPDATE Learner_Skill_Analytics SET Completed_Modules_Count = Completed_Modules_Count + 1,
						Completed_Modules_Percentage = (CAST(Completed_Modules_Count + 1   AS DECIMAL(18,2)) / (Select count(*) from Module_Audiences ma
						JOIN Modules m on ma.Module_ID = m.Module_ID
						JOIN Learner_Skill_Analytics lsa on m.Skill_ID = lsa.Skill_Id AND lsa.User_Id = @userId
						WHERE m.Skill_ID = @skillId
						AND ma.User_Id = @userId) *100),
						Updated_On = GETUTCDATE()
						WHERE Skill_Id = @skillId AND User_Id = @userId
					END
			END
	END
END
GO
---- End of Script 4


DROP TABLE IF EXISTS #tmpPublishedDate

CREATE TABLE #tmpPublishedDate
(
	journeyId int,
	publishedDate datetime
)

INSERT INTO #tmpPublishedDate
SELECT Journey_Id as journeyId, MIN(Launched_Date) as publishedDate FROM Journey_Users
GROUP BY Journey_Id ORDER BY Journey_Id

UPDATE LJ
	SET LJ.Journey_MetaData = IIF(LJ.Journey_MetaData is NULL or LJ.Journey_MetaData = '',
	'',
	JSON_MODIFY(JSON_MODIFY(LJ.Journey_MetaData, '$.isPublished', CAST(1 as bit)), '$.publishedOn', CONVERT(VARCHAR(25),a.publishedDate, 127)))
	FROM #tmpPublishedDate a
	JOIN Learner_Journeys LJ ON a.journeyId = LJ.Journey_Id
WHERE LJ.Journey_Type = 1 AND JSON_VALUE(LJ.Journey_MetaData, '$.isPublished') = 'false' AND
JSON_VALUE(LJ.Journey_MetaData, '$.publishedOn') IS NULL
GO
---- End of Script 5


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
(
   @udfFilterJson NVARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userStatus INT,
	@moduleType INT,
	@activityType INT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@searchText NVARCHAR(150),
	@timezoneOffsetInMins INT,
	@provider INT,
	@isReport BIT,
	@includeTotalCount BIT
)
AS

BEGIN
IF @isReport = 1
BEGIN
    SET @offset = null
    SET @fetchCount = null
    SET @includeTotalCount = null
	SET @orderBy = null
END


set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

declare @subAdminFilter nvarchar(max);
declare @whereQuery nvarchar(max) = '';
declare @query nvarchar(max) = '';
declare @managerColumnName AS nvarchar(max);
declare @managerColumnUserName AS nvarchar(max);
declare @managerTableColumns AS nvarchar(max);


SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1


-- default order by field

SET  @orderBy = ISNULL(@orderBy,'userName')
DECLARE @includeUDFFilter INT = 0

-- Sub Admin Filter
set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
(select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ') 
        from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
            from Admin_User_Data_Access_Restrictions 
            where Admin_user_id = @adminUserId
            group by admin_user_id, field_id
        ) as tmp)
, '');

-- udf filter
IF @udfFilterJson is not null
begin
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
    (
        select
            string_agg(
                case when fieldValue is null  
                then  
                    'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '  
                else  
                    'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'   
                end,
                ' and '
            )
        from OPENJSON(@udfFilterJson)  
        WITH   
        (     
            fieldId   NVARCHAR(20)   '$.fieldId',    
            fieldValue  NVARCHAR(300)  '$.fieldValue'  
        )as udfFilter 
    )
    , '')
end

if(CHARINDEX('udf_summary',@whereQuery) > 0)
	SET @includeUDFFilter = 1
 
-- first name filter
if ISNULL(@firstName, '') <> ''
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''
    
-- last name filter
if ISNULL(@lastName, '') <> ''
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''
    
-- user name filter
if ISNULL(@userName, '') <> ''
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''

-- email filter
if ISNULL(@email, '') <> ''
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''
    
-- user status filter
if ISNULL(@userStatus, '') <> ''
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))

if ISNULL(@searchText, '') <> ''
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
    (
        Users.First_Name like ''%' + @searchText + '%''
        or Users.Last_Name like ''%' + @searchText + '%''
        or Users.User_Name like ''%' + @searchText + '%''
        or Users.Email like ''%' + @searchText + '%''
    )
    '
-- fetching manager info when @isReport = 1 and is only enabled for report's export functionality

if @isReport = 1
BEGIN
SELECT @managerColumnName = ISNULL(@managerColumnName + ',','') 
        + QUOTENAME(Manager_Type_Name)
FROM (SELECT 
DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

SELECT @managerColumnUserName= ISNULL(@managerColumnUserName + ',','') 
        + QUOTENAME(Manager_Type_Name)
FROM (SELECT 
DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

SELECT @managerTableColumns= ISNULL(@managerTableColumns + ',','') 
        + columnName 
FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
Manager_Type_Id FROM Manager_Type_Definitions)
AS columnNames

SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
        + columnUserId 
FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
FROM Manager_Type_Definitions)
AS columnUserIds

    drop table if exists #tblUserManagerMapping

    Create TABLE #tblUserManagerMapping
    (
        User_Id INT
    )

    SET @Query = 'ALTER TABLE #tblUserManagerMapping ADD ' + @managerTableColumns
EXEC(@Query)

SET @Query =
N'
    insert into #tblUserManagerMapping
    Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
    (select * from
    (
        select 
        Users.User_Id,
        Manager_Type_Name as Manager_Type_Name,     
        (
            select top 1 (First_Name + '' '' + Last_Name) from Users
            where User_Id = User_Managers.Manager_Id
        ) as Manager_Name
        from Users
        left join User_Managers on Users.User_Id = User_Managers.User_Id
        left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
    ) as sourcetable
    PIVOT 
    (
        MAX(Manager_Name) FOR Manager_Type_Name in (' + @managerColumnName + ')
    ) as PivotTable) as p1
    JOIN
    (select * from
    (
        select 
        Users.User_Id,
        case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
        (
            select top 1 User_Name from Users
            where User_Id = User_Managers.Manager_Id
        ) as Manager_User_Id
        from Users
        left join User_Managers on Users.User_Id = User_Managers.User_Id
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


DROP TABLE IF EXISTS #tblEntities
CREATE TABLE #tblEntities
(
    TotalCount INT,
    User_Id INT,
    Entity_Id  NVARCHAR(MAX),
    Entity_Type INT
)

DECLARE @inputJson NVARCHAR(MAX)

SET @inputJson = 
(
    SELECT
    1 as fetchType,
    @moduleType as moduleType,
    @activityType as activityType,
    @provider as [provider],
    @offset as offset,
    @fetchCount as fetchCount,
    @orderBy as orderBy,
    @orderByType as orderByType,
    @fromTimePeriod as fromTimePeriod,
    @toTimePeriod as toTimePeriod,
    @whereQuery as whereQuery,
    @isReport as isReport,
    @includeTotalCount as includeTotalCount,
    @timezoneOffsetInMins as timezoneOffsetInMins,
    @includeUDFFilter as isudfFilter
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
)

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)

SET @inputJson = JSON_MODIFY(@inputJson, '$.fetchType', 2)

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)
	
END
GO


---- End of Script 6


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
CREATE TABLE #tblModuleBuzzPosts  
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
CREATE TABLE #tblFilterModules
(  
moduleId int,  
moduleName NVARCHAR(500),  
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
/* Module Level BuzzPosts */  
IF @inludeAllShareTypes = 1 OR @shareType = 7  
BEGIN  
Insert into #tblModuleBuzzPosts  
select   
BuzzPosts.BuzzPost_Id,  
BuzzPosts.Buzz_Context_Id,  
BuzzPosts.Updated_On,  
BuzzPosts.created_On,  
BuzzPosts.Created_By,  
BuzzPosts.Status,  
Module_Name as contextName  
from BuzzPosts  
inner join Module_Audiences on BuzzPosts.Buzz_Context_Id = Module_Audiences.Module_ID and BuzzPost_Share_Type = 7 
inner join Modules on Modules.Module_ID = Module_Audiences.Module_ID
where BuzzPost_Share_Type = 7 and Module_Audiences.User_Id = @userId and    
(  
 (@tblContextIdsCount = 0)   
 OR   
 Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)  
)  
and Status = 2 and BuzzPost_Type = @buzzPostType
----this is for trainer to see the post
Insert into #tblModuleBuzzPosts   
select     
BuzzPosts.BuzzPost_Id,  
BuzzPosts.Buzz_Context_Id,  
BuzzPosts.Updated_On,  
BuzzPosts.created_On,  
BuzzPosts.Created_By,  
BuzzPosts.Status,  
Module_Name as contextName  
from BuzzPosts 
inner join Modules on Modules.Module_ID = BuzzPosts.Buzz_Context_Id  
inner join Skill_Users_Mapping SU on SU.Skill_ID = Modules.Skill_ID and  User_Context_Id = 1
inner join Skills S on S.Skill_ID = SU.Skill_Id
where BuzzPost_Share_Type = 7 and   SU.User_Id = @userId  and      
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
union  
  Select * from #tblModuleBuzzPosts 
END



INSERT INTO #tblFilterSkills
SELECT DISTINCT skillId,skillName, count(1) as buzzCount from
(
SELECT
contextId as skillId,contextName as skillName  from #tblSkillBuzzPosts 
)as tfs where tfs.skillId ! = 0 GROUP BY tfs.skillId,tfs.skillName;

INSERT INTO #tblFilterModules 
SELECT DISTINCT moduleId,moduleName, count(1) as buzzCount from  
(  
SELECT  
contextId as moduleId,contextName as moduleName  from #tblModuleBuzzPosts   
)as tfs where tfs.moduleId ! = 0 GROUP BY tfs.moduleId,tfs.moduleName;  
   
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
) as RelevanceFiltersJson,
(  
 select * from #tblFilterModules  
 FOR JSON PATH, INCLUDE_NULL_VALUES  
) as ModuleJson 
END 
GO
---- End of Script 7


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

CREATE TABLE #tblModuleBuzzPosts  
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
/* Module Level BuzzPosts */  
IF @inludeAllShareTypes = 1 OR @shareType = 7 
BEGIN  
Insert into #tblModuleBuzzPosts  
select   
BuzzPosts.BuzzPost_Id,  
BuzzPosts.Buzz_Context_Id,  
BuzzPosts.Updated_On,  
BuzzPosts.Created_By,  
BuzzPosts.Status,  
Module_Name as contextName  
from BuzzPosts  
inner join Module_Audiences on BuzzPosts.Buzz_Context_Id = Module_Audiences.Module_ID and BuzzPost_Share_Type = 7 
inner join Modules on Modules.Module_ID = Module_Audiences.Module_ID
where BuzzPost_Share_Type = 7 and Module_Audiences.User_Id = @userId and    
(  
 (@tblContextIdsCount = 0)   
 OR   
 Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)  
)  
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)  

----this is for trainer to see the post
Insert into #tblModuleBuzzPosts   
select     
BuzzPosts.BuzzPost_Id,    
BuzzPosts.Buzz_Context_Id,    
BuzzPosts.Updated_On,    
BuzzPosts.Created_By,    
BuzzPosts.Status,    
Module_Name as contextName    
from BuzzPosts    
inner join Modules on Modules.Module_ID = BuzzPosts.Buzz_Context_Id  
inner join Skill_Users_Mapping SU on SU.Skill_ID = Modules.Skill_ID and  User_Context_Id = 1
inner join Skills S on S.Skill_ID = SU.Skill_Id
where BuzzPost_Share_Type = 7 and   SU.User_Id = @userId  and      
(    
 (@tblContextIdsCount = 0)     
 OR     
 Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)    
)    
and Status = 2 and BuzzPost_Type = 1 and BuzzPosts.BuzzPost_Id > ISNULL(0,0)  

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
union  
  Select * from #tblModuleBuzzPosts  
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
(First_Name + ''  '' + Last_Name) as authorName,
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
---- End of Script 8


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

DECLARE @excludeMissedModulesInTodo BIT = (SELECT JSON_VALUE(Setting_Value,'$.clientDefaults.excludePastDueModulesInTodo') FROM Application_Settings  WHERE Setting_Id = 42)

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

-- ArtifactTimeSpent refers to Artifact Learning Hours here. 
-- The estimated duration of the artifact is considered if the time spent by the user is greater than the estimated time for the artifact.
DECLARE @artifactTimeSpentMinutes INT = 0;
-- Check whether artifact is enabled and then get the artifact time spent
IF (select JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') from Application_Settings where Setting_Id = 44) = 'true' 
BEGIN
	select  
		@artifactTimeSpentMinutes = isnull(
			sum(
				case when Artifacts.Estimated_Duration_Seconds < Artifact_Audiences.Cumulative_Time_Spent then
					Artifacts.Estimated_Duration_Seconds
				else 
					Artifact_Audiences.Cumulative_Time_Spent
				end
			) / 60, 0
		)
		from Artifact_Audiences
		inner join Artifacts on Artifacts.Artifact_Id = Artifact_Audiences.Artifact_Id
		where user_id = @userId
END

-- Module Related Analytics
--DROP TABLE IF EXISTS #tblSelfPacedModules
--DROP TABLE IF EXISTS #tblClassRoomModules
--DROP TABLE IF EXISTS #tblUserModuleDetails

CREATE TABLE #tblClassRoomModules
(
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT,
	Attendance INT
)

CREATE TABLE #tblSelfPacedModules
(
	Module_Id INT,
	Estimated_Duration INT
)

CREATE TABLE #tblUserModuleDetails
(
	Module_Id INT,
	Module_Type INT,
	Module_Due_Date DATETIME,
	Completion_Due_Date DATETIME,
	Module_Metadata NVARCHAR(MAX),
	Module_State INT,
	Module_Est_Time INT,
	Audience_Metadata NVARCHAR(MAX),
	Is_Complete BIT,
	Completion_Percentage FLOAT,
	Cumulative_Time_Spent INT
)

insert into #tblUserModuleDetails
select
distinct Module_Audiences.Module_Id,
Module_Type,
Module_Due_Date,
Completion_Due_Date,
Module_Metadata,
Module_State,
Module_Est_Time,
Audience_Metadata,
Is_Complete,
Completion_Percentage,
Cumulative_Time_Spent
from Module_Audiences
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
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

insert into #tblClassRoomModules
select Module_Id,cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int),
(
	select TOP 1 Batch_Status from Module_Batches where  Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) 
)batchStatus
,
(
	select TOP 1 1 as attendance from Classroom_Module_Session_Users where Module_Id = #tblUserModuleDetails.Module_Id and User_Id = @userId and Batch_Id = cast(JSON_VALUE(Audience_Metadata,'$.batchId') as int) and Attendance_Status = 1
) 
from #tblUserModuleDetails
where
Module_Type = 4

insert into #tblSelfPacedModules
select
#tblUserModuleDetails.Module_Id,
SUM(Estimated_Duration/60) as Estimated_Duration
from #tblUserModuleDetails
inner join Module_Activities_Mapping on #tblUserModuleDetails.Module_Id = Module_Activities_Mapping.Module_Id
inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id 
inner join Activities on Learner_Activity_Completion.Activity_Id = Activities.Activity_Id
where 
User_Id = @userId
and Module_Type = 1
group by #tblUserModuleDetails.Module_Id

select 
@enrolledModulesCount = COUNT(#tblUserModuleDetails.Module_Id),
@completedModulesCount = COUNT(case when Is_Complete = 1 then 1 else null end),
@missedModulesCount = COUNT
(
	case when Is_Complete <> 1 
	then
		case when Module_Type = 1
		then
			case when --SP Modules locked after due date, and due date is before current time, is considered Missed
				Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and cast(JSON_VALUE(Module_Metadata,'$.isDueLockNeeded') as bit) = 1
				and Module_Due_Date is not null and DATEDIFF(MINUTE,Module_Due_Date,GETUTCDATE()) > 0
			then 
				1
			WHEN 
			(@excludeMissedModulesInTodo = 1 AND Completion_Due_Date < GETUTCDATE())
			THEN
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
					-- Shouldn't count the non started module for missed module count as per the ticket DIS-8224
					--or(Module_State = 1 and DATEDIFF(minute,GETUTCDATE(),cast(JSON_VALUE(Module_Metadata,'$.scheduledDate') as datetime)) < 60) -- when a trainer has forgot to start the session with-in an hour from scheduled time it should get rescheduled. From learner pperspective this will be a missed module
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
				when Module_Type = 1 then NULLIF(Estimated_Duration,0)
				when Module_Type = 2 and Is_Complete = 1 and Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'),JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0)
				when Module_Type = 4 and Is_Complete = 1 and Audience_Metadata is not null and Audience_Metadata <> '' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(#tblUserModuleDetails.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int),@timeZone,@fullDayHours),0)
				when Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
				when Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Completion_Percentage/Module_Est_Time) * 100 as int)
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
from #tblUserModuleDetails
left join #tblSelfPacedModules on #tblUserModuleDetails.Module_Id = #tblSelfPacedModules.Module_Id
left join #tblClassRoomModules on #tblUserModuleDetails.Module_Id = #tblClassRoomModules.Module_Id

set @timeSpentMinutes = @timeSpentMinutes + @artifactTimeSpentMinutes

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

---- End of Script 9


IF OBJECT_ID ('Constants_WhatsApp_Notifications', 'U') IS NOT NULL
BEGIN
	-- Re-inserting the notification msg templates per correct placeholder format
	DELETE FROM Constants_Whatsapp_notifications;
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (1, N'WA_USER_WELCOME',N'Welcome Notification sent to users with their login credentials',N'User Accounts',N'Hi {{FirstName}} {{LastName}}!\n\nYour credentials for the {{AppName}} app are:\n\nUser Name : {{UserName}}\nPassword : {{Password}}\n\nPlease download the app at {{AppUrl}}.\n\nThanks','4564429')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (2, N'WA_MODULE_ASSIGNMENT',N'Notifying {term_learner_n} on {term_selfpaced_module_1} assignment',N'{term_selfpaced_module_n}',N'Hi {{FirstName}} {{LastName}}!\n\nYou have been assigned the {term_module_1} "{{ModuleName}}" which is due on {{DueDate}}.\n\nYou can access the {term_module_1} here {{ModuleUrl}}.\n\nThanks','4564431')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (3, N'WA_MODULE_REMINDER',N'Reminding {term_learner_n} on their pending {term_selfpaced_module_n}',N'{term_selfpaced_module_n}',N'Hi {{FirstName}} {{LastName}}! This is a reminder that your {term_module_1} "{{ModuleName}}" on {{AppName}}, is due in {{DueDays}} days, on {{DueDate}}.\n\nPlease complete the {term_module_1} now by clicking here - {{ModuleUrl}}.\n\nThanks','4600689')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (4, N'WA_FORGOT_PASSWORD',N'Intimation of forgotten password on a user account',N'User Accounts',N'Hi {{FirstName}} {{LastName}}! We just received a request on {{AppName}} to reset your password. Please click this link - {{PasswordResetLink}} - to set a new password for yourself. This link is timed and will expire in 30 minutes, for security purposes.\n\nThanks','4601037')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (5, N'WA_WELCOME_WITH_RESET_PASSWORD',N'Intimation of password reset link on a user account',N'User Accounts',N'Hi {{FirstName}} {{LastName}}! Welcome to the {{AppName}} app. Use this link to set up your password - {{ResetPasswordUrl}} - and proceed to start your journey with {{AppName}}. Please note that your {{AppName}} User ID is: {{UserName}}\n\nThanks','4601035')

END

GO

IF (Select JSON_VALUE(Setting_Value,'$.webEntitlements.isWhatsAppNotificationsEnabled') from Application_Settings Where Setting_Id = 33) IS NULL
BEGIN
	PRINT 'Updating WhatsApp enablement under System Config...';
	Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.isWhatsAppNotificationsEnabled',  cast(0 as bit)) Where Setting_Id = 33
END
ELSE
	PRINT 'WhatsApp enablement already updated in System Config...';
GO

IF (Select JSON_VALUE(Setting_Value,'$.smsProviderConfiguration.enabled') from Application_Settings Where Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Updating SMS configuration under System Config...';
	Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.smsProviderConfiguration.enabled',  cast(0 as bit)) Where Setting_Id = 42
END
ELSE
	PRINT 'SMS configuration already updated in System Config...';
GO
---- End of Script 10


/****** Object:  StoredProcedure [dbo].[CanUserAccessBuzzPost]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[CanUserAccessBuzzPost]
GO
/****** Object:  StoredProcedure [dbo].[CanUserAccessBuzzPost]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   PROCEDURE [dbo].[CanUserAccessBuzzPost]
(
   @userId INT,
   @buzzId INT
)
AS
BEGIN

DECLARE @isAccessible BIT = 0

CREATE TABLE #tblBuzzDetail
(
  created_by INT,
  share_type INT,
  context_id INT,
  context_type INT,
  buzz_meta NVARCHAR(MAX)
)

-- Basic detail of buzzPosts --
INSERT INTO #tblBuzzDetail
   Select TOP 1 Created_By,BuzzPost_share_type,Buzz_Context_Id,Buzz_Context_Type,BuzzPost_MetaData
   from BuzzPosts where BuzzPost_Id = @buzzId

-- Program Level Buzz Posts --
IF ((Select top 1 share_type from #tblBuzzDetail) = 1)
 BEGIN
  SET @isAccessible = CAST(CASE WHEN EXISTS(Select su.User_Id from Skill_Users_Mapping su
                     JOIN Skills s on su.Skill_ID = s.Skill_ID AND su.User_Id = @userId
					 where s.Program_Id IN (Select context_id from #tblBuzzDetail) group by su.user_id)
					 THEN 1 ELSE 0 END AS BIT)
 END

-- Direct buzzpost -- 
IF ((Select top 1 share_type from #tblBuzzDetail) = 2 OR (Select top 1 share_type from #tblBuzzDetail) = 6)
 BEGIN
  SET @isAccessible =  CAST(CASE WHEN EXISTS(Select User_Id from BuzzPost_Audience 
						where BuzzPost_Id = @buzzId 
						AND User_Id = @userId AND ((Select top 1 buzz_meta from #tblBuzzDetail) not like '%journey%'))
						THEN 1 ELSE 0 END AS BIT)
 END

 -- Module Level buzz posts --    
IF ((Select top 1 share_type from #tblBuzzDetail) = 7)    
 BEGIN    
  SET @isAccessible = CAST(CASE WHEN EXISTS(Select User_Id from Module_Audiences     
      where User_Id = @userId AND Module_ID = (Select top 1 context_id from #tblBuzzDetail))    
      THEN 1 ELSE 0 END AS BIT)  
  IF(@isAccessible=0)  
 BEGIN  
   SET @isAccessible = CAST(CASE WHEN EXISTS(Select User_Id from Skill_Users_Mapping     
   join Modules on Modules.Skill_ID = Skill_Users_Mapping.Skill_ID  
      where User_Id = @userId AND Modules.Module_ID = (Select top 1 context_id from #tblBuzzDetail))    
      THEN 1 ELSE 0 END AS BIT)   
  END  
 END   

-- Skill Level buzz posts --
IF ((Select top 1 share_type from #tblBuzzDetail) = 3)
 BEGIN
  SET @isAccessible = CAST(CASE WHEN EXISTS(Select User_Id from Skill_Users_Mapping 
					 where User_Id = @userId AND Skill_ID = (Select top 1 context_id from #tblBuzzDetail))
					 THEN 1 ELSE 0 END AS BIT)
 END

-- Team Level buzz posts --
IF ((Select top 1 share_type from #tblBuzzDetail) = 4)
 BEGIN
  SET @isAccessible = CAST(CASE WHEN EXISTS(Select Member_Id from Team_Members 
						where Team_Id = (Select top 1 context_id from #tblBuzzDetail) 
						AND Member_Id = @userId AND Member_Status = 2)
						 THEN 1 ELSE 0 END AS BIT)
 END

-- To all --
IF ((Select top 1 share_type from #tblBuzzDetail) = 5)
 BEGIN
  SET @isAccessible = CAST(1 AS BIT);
 END

-- Created by the current user --
IF((Select top 1 created_by from #tblBuzzDetail) = @userId)
BEGIN
  SET @isAccessible = CAST(1 AS BIT);
 END

Select @isAccessible;
END
GO
---- End of Script 11
