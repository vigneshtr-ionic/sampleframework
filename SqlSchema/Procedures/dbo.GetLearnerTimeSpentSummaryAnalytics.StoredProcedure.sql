SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- ======================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent summary analytics
-- ======================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentSummaryAnalytics](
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
    @userNameForEncryption NVARCHAR(150)=null,
    @emailForEncryption NVARCHAR(150)=null,
    @searchStringForEncryption NVARCHAR(150)=null,
    @outputColumnNames NVARCHAR(MAX) = '',
    @userIds NVARCHAR(MAX) = NULL,
    @preferredExportUdfFieldsJson NVARCHAR(MAX) = NULL
)
AS
BEGIN
    SET @searchText =  REPLACE(@searchText,'''','''''')
    SET @firstName =  REPLACE(@firstName,'''','''''')
    SET @lastName =  REPLACE(@lastName,'''','''''')
    SET @userName =  REPLACE(@userName,'''','''''')
    SET @email =  REPLACE(@email,'''','''''')
    
    set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
    set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());
    
    declare @totalCount bigint
    declare @udfSummaryColumn nvarchar(max);
    declare @udfSummaryColumnWithAlias nvarchar(max);
    declare @subAdminFilter nvarchar(max);
    SET @totalCount = 0;

    declare @whereQuery nvarchar(max)
    declare @query nvarchar(max);
    declare @userIdsFilterQuery nvarchar(max) 
    SET @whereQuery  = '';
    SET @userIdsFilterQuery  = '';
    declare @isGo1Available bit 
    SET @isGo1Available = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit)
    from Application_Settings
    where  Setting_Id = 33);
    
    declare @isArtifactAvailable bit 
    SET @isArtifactAvailable = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

    declare @moduleTerminology VARCHAR(300)
    declare @artifactTerminology VARCHAR(300)
    declare @spTerminology VARCHAR(300) 
    declare @iltTerminology VARCHAR(300) 
    declare @moocTerminology VARCHAR(300)
    declare @liveTerminology VARCHAR(300)
    DECLARE @msTeamsD INT = 50004
    DECLARE @Gmeet INT = 50005
    DECLARE @manualAttSyncType INT = 1
    
     SET @moduleTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_module' and Language = 'en')
    
    SET @artifactTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_artefact' and Language = 'en')
    
    SET @spTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
    
    SET @iltTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_classroom_module' and Language = 'en')
    
    SET @moocTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_mooc_module' and Language = 'en')
    SET @liveTerminology = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_live_module' and Language = 'en')


    declare @artifactTimeSpentAlias VARCHAR(300) 
    declare @iltPrePostTimeSpentAlias VARCHAR(300)
    declare @physicalIltTimeSpentAlias VARCHAR(300)
    declare @virtualIltTimeSpentAlias VARCHAR(300)
    declare @liveTimeSpentAlias VARCHAR(300)
    declare @spTimeSpentAlias VARCHAR(300)
    declare @go1TimeSpentAlias VARCHAR(300)
    declare @moocTimeSpentAlias VARCHAR(300)
    declare @totalTimeSpentHeaderAlias VARCHAR(300)
    declare @userIdHeaderAlias VARCHAR(300)
    declare @userNameHeaderAlias VARCHAR(300)
    declare @emailHeaderAlias VARCHAR(300)
    declare @userStatusAlias VARCHAR(300)

    SET @artifactTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @artifactTerminology + ' (mins)]', 'timeSpentArtifacts')
    SET @iltPrePostTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' Materials (mins)]', 'timeSpentILTPrePostReads')
    SET @physicalIltTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' - Physical (mins)]', 'timeSpentPhysicalILT')
    SET @virtualIltTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' - Virtual (mins)]', 'timeSpentVirtualILT')
    SET @liveTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @liveTerminology + ' (mins)]', 'timeSpentLive')
    SET @spTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @spTerminology + ' (mins)]', 'timeSpentSP')
    SET @go1TimeSpentAlias  = iif(@isReport = 1, '[Time Spent On Go1 ' + @moduleTerminology + ' (mins)]', 'timeSpentGo1')
    SET @moocTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @moocTerminology + ' (mins)]', 'timeSpentMooc')
    SET @totalTimeSpentHeaderAlias  = iif(@isReport = 1, '[Total Time Spent (mins)]', 'totalTimeSpent')
    SET @userIdHeaderAlias  = iif(@isReport = 1, '[User ID]', 'userId')
    SET @userNameHeaderAlias  = iif(@isReport = 1, '[User Name]', 'userName')
    SET @emailHeaderAlias  = iif(@isReport = 1, '[Email]', 'email')
    SET @userStatusAlias  = iif(@isReport = 1, '[User Status]', 'userStatus')
    
    DECLARE @ColumnEncrytpionEnabled BIT
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)
    
    DECLARE @totalTimeSpent As nvarchar(max) 
    DECLARE @isNewTimeSpentReportEnabled BIT
    SET @isNewTimeSpentReportEnabled = (SELECT 
                                        CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'),0) AS BIT)
                                    FROM Application_Settings
                                    where Setting_Id= 44)
    
    SET @totalTimeSpent = 'SUM(
            CASE
                WHEN Learner_Activity_Completion.Is_Complete = 1 AND Learner_Activity_Analytics.start_time > Learner_Activity_Completion.Completed_On THEN 0
               ELSE ISNULL(Learner_Activity_Analytics.Time_Spent, 0) * 60.0
           END
       )'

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
    Time_Spent_ILT_Physical decimal(18, 2),
    Time_Spent_ILT_Virtual decimal(18, 2),
    Time_Spent_Live decimal(18,2),
    Time_Spent_SP decimal(18, 2),
    Time_Spent_Go1 decimal(18, 2),
    Time_Spent_Mooc decimal(18, 2),
    Total_Time_Spent decimal(18, 2)
)

CREATE TABLE #tblFilterUserIds
(
    User_Id int
)

CREATE TABLE #tblPaginatedList
(
    User_Id int
)

CREATE TABLE #tblClassroomBatches
(
    Module_ID INT,
    User_Id INT,
    Batch_Id INT,
    Attendance_Status NVARCHAR(MAX),
    Enrolled_On DATETIME
)

CREATE TABLE #tblRevelantBatches
(
    Module_ID INT,
    Batch_Id INT
)

CREATE TABLE #tblBatchSessions
(
    Module_ID INT,
    Batch_Id INT,
    Entity_Id INT,
    Session_Start_Date DATETIME,
    Session_End_Date DATETIME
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

IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
    insert into #tblFilterUserIds
    exec FilterUserIdsForEncryptedDB null,null,null,null,null,null,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,@userIds
    IF ISNULL(@userIdsFilterQuery,'') = ''
        set @userIdsFilterQuery = ' INNER JOIN #tblFilterUserIds AS fui ON fui.User_Id = Users.User_Id ';
END
ELSE
BEGIN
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

    if ISNULL(@searchText, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
        (
            Users.First_Name like ''%' + @searchText + '%''
            or Users.Last_Name like ''%' + @searchText + '%''
            or Users.User_Name like ''%' + @searchText + '%''
            or Users.Email like ''%' + @searchText + '%''
        )
        '
END

    -- user status filter
    if ISNULL(@userStatus, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
    
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' (Users.Is_Archived is null or Users.Is_Archived <> 1) '

    print(@whereQuery)
   
    IF isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1
BEGIN
        set @query = N'
            select @totalCount = count(1) 
            from Users
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + @userIdsFilterQuery
            + iif(@whereQuery <> '', ' where ', '') + @whereQuery;

exec sp_executesql @query, N'@totalCount bigint out', @totalCount out
END

set @query = N'
            insert into #tblPaginatedList (User_id) 
            select user_id from (
                select 
                    Users.User_Id, 
                    Users.User_Name ' + @userIdHeaderAlias + ',
                    Users.Display_Name ' + @userNameHeaderAlias + ',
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
                 ' + @userIdsFilterQuery +
                + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                     ' ) tmp ' +
                     iif(@isReport = 1, ' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @userStatusAlias,' [User Name] '),
                         iif(@orderBy = @totalTimeSpentHeaderAlias, '', 'order by [' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), 'user_id', @orderBy) + '] ' + ISNULL(@orderByType,'asc ') + '
                  OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
                 FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                                 )
                             )

exec(@query)

DECLARE @includetblSummaryReport BIT
SET @includetblSummaryReport = 1

if isnull(@isReport, 0) <> 1 and @orderBy in (@artifactTimeSpentAlias,@iltPrePostTimeSpentAlias,@physicalIltTimeSpentAlias,@virtualIltTimeSpentAlias,@liveTimeSpentAlias,@spTimeSpentAlias,@go1TimeSpentAlias,@moocTimeSpentAlias)
begin
    SET @includetblSummaryReport = 0
end

    if @isArtifactAvailable = 1
begin
insert into #tblTimeSpentQueries(header, column_name, query)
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
        + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Artifact_Analytics.User_Id = #tblSummaryReport.User_Id ','')+'
        ' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Learner_Artifact_Analytics.User_Id', '') + '                
                inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
                where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                group by Artifacts.Artifact_Id, Learner_Artifact_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries(header, column_name, query)
values( @iltPrePostTimeSpentAlias, 'Time_Spent_ILT_PrePostReads', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
                 cast(
                    dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),
                         IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                            2 * MAX(Activities.Estimated_Duration)
                        )
                    ) / 60.0
                as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
        + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+'
        ' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Learner_Activity_Analytics.User_Id', '') +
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

SET @query = N'INSERT INTO #tblRevelantBatches
Select
Module_Id,
Batch_Id
FROM Module_Batches
WHERE Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
AND Module_Batches.Batch_Start_Date <=  ''' + cast(@toTimePeriod as varchar(100)) + ''''

EXEC(@query)

-- Updated #tblClassroomBatches population using new separate tables
INSERT INTO #tblClassroomBatches
SELECT 
    ma.Module_Id, 
    ma.User_Id, 
    mam.Batch_Id, 
    CASE  
        -- Present if attendance = 0 in participation log and no session data
        WHEN mpl.Attendance = 0 AND NOT EXISTS (
            SELECT 1 FROM Module_Session_Participation_Log mspl 
            WHERE mspl.Module_Id = mam.Module_Id 
            AND mspl.User_Id = mam.User_Id 
            AND ISNULL(mspl.Batch_Id, 0) = ISNULL(mam.Batch_Id, 0)
        ) THEN 'present'
        
        -- Present if considerAllSessionAttendanceForBatchCompletion = 0 and any session has attendance = 0
        WHEN (SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) 
              FROM Application_Settings WHERE Setting_Id = 44) = 0 
        AND EXISTS (
            SELECT 1 FROM Module_Session_Participation_Log mspl 
            WHERE mspl.Module_Id = mam.Module_Id 
            AND mspl.User_Id = mam.User_Id 
            AND ISNULL(mspl.Batch_Id, 0) = ISNULL(mam.Batch_Id, 0)
            AND mspl.Attendance = 0
        ) THEN 'present'
        
        -- Present if considerAllSessionAttendanceForBatchCompletion = 1 and ALL sessions have attendance = 0
        WHEN (SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) 
              FROM Application_Settings WHERE Setting_Id = 44) = 1  
        AND EXISTS (
            SELECT 1 FROM Module_Session_Participation_Log mspl 
            WHERE mspl.Module_Id = mam.Module_Id 
            AND mspl.User_Id = mam.User_Id 
            AND ISNULL(mspl.Batch_Id, 0) = ISNULL(mam.Batch_Id, 0)
        )
        AND NOT EXISTS (
            SELECT 1 FROM Module_Session_Participation_Log mspl 
            WHERE mspl.Module_Id = mam.Module_Id 
            AND mspl.User_Id = mam.User_Id 
            AND ISNULL(mspl.Batch_Id, 0) = ISNULL(mam.Batch_Id, 0)
            AND mspl.Attendance <> 0
        ) THEN 'present' 
        
        ELSE 'absent' 
    END AS Attendance_status,
    ma.Published_On AS EnrolledOn
FROM Module_Audiences ma
INNER JOIN Module_Audience_Metadata mam ON ma.Module_ID = mam.Module_Id and ma.User_Id = mam.User_Id
LEFT JOIN Module_Participation_Log mpl ON mam.Module_Id = mpl.Module_Id 
    AND mam.User_Id = mpl.User_Id 
    AND ISNULL(mam.Batch_Id, 0) = ISNULL(mpl.Batch_Id, 0)
INNER JOIN #tblRevelantBatches ON #tblRevelantBatches.Module_Id = mam.Module_Id 
    AND #tblRevelantBatches.Batch_Id = mam.Batch_Id
INNER JOIN Modules m ON m.Module_ID = mam.Module_Id
WHERE m.Module_Type = 4 -- ILT modules only
    AND mam.Batch_Id IS NOT NULL;

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @physicalIltTimeSpentAlias, 'Time_Spent_ILT_Physical', N'
        select user_id,sum(timeSpent) as timeSpent
        from
        (
            select DISTINCT
                CAST(SUM(
                        case when Session_Start_Date is null 
                            then DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)
                            else DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)
                        end) as decimal(18,2) ) AS timeSpent,
                mam.Module_Id,
                mam.User_Id
            FROM Module_Audience_Metadata mam '
            + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on mam.User_Id = #tblSummaryReport.User_Id ','')+'
            ' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = mam.User_Id', '') +
            ' INNER JOIN Modules ON Modules.Module_ID = mam.Module_Id
            INNER JOIN Module_Batches on Module_Batches.Module_Id = mam.Module_Id AND Module_Batches.Batch_Id = mam.Batch_Id
            INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = mam.Module_Id 
                AND #tblClassroomBatches.Batch_Id = mam.Batch_Id 
                AND #tblClassroomBatches.User_Id = mam.User_Id  
            LEFT JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID 
                AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id    
            LEFT JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
            WHERE Modules.Module_Type = 4 AND Live_Session_To_Entity_Mappings.Entity_Id is null
            AND mam.Batch_Id IS NOT NULL
            and Attendance_Status = ''present''
            group by mam.Module_Id, mam.User_Id
        ) as tmp
        group by user_id
    ');
          
insert into #tblTimeSpentQueries(header, column_name, query)
values( @virtualIltTimeSpentAlias, 'Time_Spent_ILT_Virtual', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
           select
            Module_Audiences.User_Id,
            Batch_Sessions.Module_SessionRecord_Id,
            MAX(
				CASE 
					WHEN Module_Batches.IsOld_TimeSpent_Batch = 1 THEN
						CASE 
							WHEN Attendance_Status = ''present'' THEN
								CASE 
									WHEN ((MOOC_Partners.Partner_Id = ' + CAST(@Gmeet AS NVARCHAR(10)) + ' AND ISJSON(MOOC_Partners.Meta_Data) = 1 AND CAST(JSON_VALUE(MOOC_Partners.Meta_Data, ''$.isBasicGmeet'') AS BIT) = 1)
										OR (MOOC_Partners.Partner_Id = ' + CAST(@msTeamsD AS NVARCHAR(10)) + '  AND Attendance_Sync_Type = ' + CAST(@manualAttSyncType AS NVARCHAR(10)) + ')) 
									THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS DECIMAL(18,2))
									ELSE CAST(JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata, ''$.sessionAttendedDuration'') AS DECIMAL(18,2))
								END
							ELSE 0
						END
                ELSE
                    CASE
                        WHEN Live_Session_To_Entity_Mappings.Entity_Id IS NOT NULL
                             AND ((Live_Session_Provider_Type = ' + CAST(@Gmeet AS NVARCHAR(10)) + ' AND ISJSON(MOOC_Partners.Meta_Data) = 1 AND CAST(JSON_VALUE(MOOC_Partners.Meta_Data, ''$.isBasicGmeet'') AS BIT) = 1)
                                OR (Live_Session_Provider_Type = ' + CAST(@msTeamsD AS NVARCHAR(10)) + ' AND Attendance_Sync_Type = ' + CAST(@manualAttSyncType AS NVARCHAR(10)) + '))
                        THEN
                            CASE WHEN mspl.Attendance = 0 THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS DECIMAL(18,2))
                            ELSE 0 END
                        ELSE CAST(JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata, ''$.sessionAttendedDuration'') AS DECIMAL(18,2))
                    END
            END) AS timeSpent
            FROM Module_Audiences '
        + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
        ' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
            ' INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
            INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID
                AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id
                AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id
            INNER JOIN Module_Participation_Log mpl ON mpl.Module_Id = #tblClassroomBatches.Module_Id
                AND mpl.User_Id = #tblClassroomBatches.User_Id
                AND #tblClassroomBatches.Batch_Id = mpl.batch_Id
            INNER JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID
                AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id
            INNER JOIN Module_Session_Participation_Log mspl ON mspl.Module_Id = Batch_Sessions.Module_Id
                AND mspl.Batch_Id = Batch_Sessions.Batch_Id
                AND mspl.Session_Id = Batch_sessions.Module_SessionRecord_Id
                AND mspl.User_Id = Module_Audiences.User_Id
            INNER JOIN Live_Session_To_Entity_Module_Audiences ON Live_Session_To_Entity_Module_Audiences.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
                AND Module_Audiences.User_Id = Live_Session_To_Entity_Module_Audiences.User_Id
            INNER JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Live_Session_To_Entity_Module_Audiences.Entity_Id
            INNER JOIN MOOC_Partners ON MOOC_Partners.Partner_Id = Live_Session_To_Entity_Mappings.Live_Session_Provider_Type
            WHERE Modules.Module_Type = 4 AND Batch_Status = 3
            GROUP BY
                Module_Audiences.User_Id,
                Batch_Sessions.Module_SessionRecord_Id
        ) as tmp
        group by user_id
    ');

insert into #tblTimeSpentQueries(header, column_name, query)
values( @liveTimeSpentAlias, 'Time_Spent_Live', N'
        select user_id, sum(timeSpent) timeSpent
        from
        (
            select
            Cumulative_Time_Spent timeSpent,
            Module_Audiences.User_Id as user_id
            from
            Module_Audiences '
            + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
            ' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
            ' INNER JOIN Modules ON Modules.Module_Id = Module_Audiences.Module_Id
            and Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Module_Type = 2
        ) as tmp
        group by user_id');

insert into #tblTimeSpentQueries(header, column_name, query)
values( @spTimeSpentAlias, 'Time_Spent_SP', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
                cast(
                    ' + IIF(@isNewTimeSpentReportEnabled = 0,
                     'dbo.MinOfTwo(
                    sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),
                     IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                        JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                        2 * MAX(Activities.Estimated_Duration)
                    ))',
                     ''+ @totalTimeSpent +'') +'
                 / 60.0 as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
        + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+'
        ' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Learner_Activity_Analytics.User_Id', '') +
            ' inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
            left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
            ' + IIF(@isNewTimeSpentReportEnabled = 1, 'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id', '') + '
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and (Activities.Activity_Type_ID in (11, 6, 2, 13) OR Learner_Activity_Analytics.Meta_Data <> '''')
            and Modules.Module_Type=1 -- SP
            and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
            group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
        ) as tmp
        group by user_id
    ')

    if @isGo1Available = 1
begin
insert into #tblTimeSpentQueries(header, column_name, query)
values( @go1TimeSpentAlias, 'Time_Spent_Go1', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select
                     cast(dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),
                         IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                            2 * MAX(Activities.Estimated_Duration)
                        )
                    ) / 60.0 as decimal(18,2)) timeSpent,
                    Learner_Activity_Analytics.User_Id 
                from Learner_Activity_Analytics '
        + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+'
        ' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Learner_Activity_Analytics.User_Id', '') +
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

insert into #tblTimeSpentQueries(header, column_name, query)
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
    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
    ' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
        ' inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
        where Modules.Module_Type=3 -- MOOC
        AND COALESCE(Module_Audiences.Completed_On, Module_Audiences.Updated_On) >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        AND COALESCE(Module_Audiences.Completed_On, Module_Audiences.Updated_On) <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        group by Module_Audiences.User_Id
    ');

IF @preferredExportUdfFieldsJson IS NOT NULL AND ISJSON(@preferredExportUdfFieldsJson) = 1
BEGIN
    SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
        + columnName
    FROM (SELECT o.Field_Id, case when o.Field_Type = 'String' then 'Field_Value_' + cast(o.Field_ID as varchar(10)) else 'List_Item_Value_' + cast(o.Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(o.Field_Name,' ','_'),o.Field_Name) + ']' as columnName,
            p.position AS SortOrder
        FROM Organisation_Meta_Data_Definitions o
        INNER JOIN OPENJSON(@preferredExportUdfFieldsJson)
        WITH (
            fieldId INT '$.id',
            position INT '$.pos'
        ) p ON o.Field_Id = p.fieldId
    ) AS columnNames
    ORDER BY SortOrder
END
ELSE
BEGIN
SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
    FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','')
    + columnName
    FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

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
                    Users.Display_Name ' + @userNameHeaderAlias + ',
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
                 ' + @userIdsFilterQuery +
                + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                     ' ) tmp ' +
                     iif(@isReport = 1, ' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @userStatusAlias,' [User Name] '),
                         iif(@orderBy = @totalTimeSpentHeaderAlias, '', 'order by [' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), 'user_id', @orderBy) + '] ' + ISNULL(@orderByType,'asc ') + '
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
            ' + @userIdsFilterQuery +
             + iif(@whereQuery <> '', ' where ', '') + @whereQuery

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
            ' + @userIdsFilterQuery +
            + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         'order by tmp.timeSpent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'

        exec(@query)
end

    declare @timeSpentQuery nvarchar(max)
    declare @column nvarchar(200) 
    SET @column = (select column_name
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
    + ISNULL(Time_Spent_ILT_Physical, 0)
    + ISNULL(Time_Spent_ILT_Virtual, 0)
    + ISNULL(Time_Spent_ILT_PrePostReads, 0)
    + ISNULL(Time_Spent_Live, 0)
    + ISNULL(Time_Spent_Mooc, 0)
    + ISNULL(Time_Spent_SP, 0)

    set @query = N'
        select 
            ' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
            Users.User_Name ' + @userIdHeaderAlias + ',
            Users.Display_Name ' + @userNameHeaderAlias + ',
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
            #tblSummaryReport.Time_Spent_ILT_Physical ' + @physicalIltTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_ILT_Virtual ' + @virtualIltTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_Live ' + @liveTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_SP ' + @spTimeSpentAlias + ',
             ' + iif(@isGo1Available = 1, '#tblSummaryReport.Time_Spent_Go1 ' + @go1TimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_Mooc ' + @moocTimeSpentAlias + ',
            #tblSummaryReport.Total_Time_Spent ' + @totalTimeSpentHeaderAlias + '
            ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
        from Users
        inner join #tblSummaryReport on #tblSummaryReport.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
        ' + @userIdsFilterQuery +
        + iif(@orderBy = @totalTimeSpentHeaderAlias,
              ' order by #tblSummaryReport.Total_Time_Spent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                     , iif(@isReport = 1, ' order by '+IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @spTimeSpentAlias  ,' [User Name] '), ''))

SET @query = IIF(ISNULL(@outputColumnNames, '') <> '' , ' select ' + @outputColumnNames +' from ('+ @query +') as U ', @query)

    exec(@query)
END
GO
