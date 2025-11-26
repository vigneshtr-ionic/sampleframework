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
    @includeTotalCount BIT,
    @userNameForEncryption NVARCHAR(150)=null,
    @emailForEncryption NVARCHAR(150)=null,
	@searchStringForEncryption NVARCHAR(150)=null,
	@userIds NVARCHAR(MAX) = NULL,
    @preferredExportUdfFieldsJson NVARCHAR(MAX) = NULL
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

SET @searchText =  REPLACE(@searchText,'''','''''')
SET @firstName =  REPLACE(@firstName,'''','''''')
SET @lastName =  REPLACE(@lastName,'''','''''')
SET @userName =  REPLACE(@userName,'''','''''')
SET @email =  REPLACE(@email,'''','''''')



set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

declare @subAdminFilter nvarchar(max)
declare @whereQuery nvarchar(max) 
declare @query nvarchar(max)

DECLARE @Gmeet INT = 50005
DECLARE @msTeamsD INT = 50004
DECLARE @manualAttSyncType INT = 1

SET @subAdminFilter = '';
SET @whereQuery = '';
SET @query = '';

declare @managerColumnName AS nvarchar(max);
declare @managerColumnUserName AS nvarchar(max);
declare @managerTableColumns AS nvarchar(max);
DECLARE @userIdsFilter nvarchar(max) 
SET @userIdsFilter  = '';
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)


SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1


drop table if exists #tblFilterUserIds

CREATE TABLE #tblFilterUserIds
(
    User_Id int
)
-- default order by field

SET  @orderBy = ISNULL(@orderBy,'userName')

IF(1 = ISNULL(@ColumnEncrytpionEnabled,0))
BEGIN
    IF(@orderBy IN ('userId','userName','email','firstname','lastname'))
    BEGIN
      SET @orderBy = 'enrolledon'
    END
END

DECLARE @includeUDFFilter INT
DECLARE @hasUserFilter INT 

SET @includeUDFFilter  = 0
SET @hasUserFilter  = 0

-- Sub Admin Filter
set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
(select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ') 
        from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
           from Admin_User_Data_Access_Restrictions 
           where Admin_user_id = @adminUserId
           group by admin_user_id, field_id
        ) as tmp)
, '');

--userId filter       
IF (@userIds is not null and ISJSON(@userIds) = 1)
begin
    set @userIds = REPLACE(REPLACE(@userIds,']',')'),'[','(')
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Id in ' + @userIds + ''
end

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

IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
    IF @userNameForEncryption IS NOT NULL OR @emailForEncryption IS NOT NULL OR @searchStringForEncryption IS NOT NULL
    BEGIN
        SET @hasUserFilter =  1
        insert into #tblFilterUserIds
            exec FilterUserIdsForEncryptedDB null,null,null,null,null,null,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,@userIds
        SELECT @userIdsFilter = STRING_AGG(User_Id,',') FROM #tblFilterUserIds
        SET @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Id IN ('+@userIdsFilter+')'
    END
END
ELSE
BEGIN
    -- first name filter
    if ISNULL(@firstName, '') <> ''
    BEGIN
        SET @hasUserFilter =  1
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''
    END

    -- last name filter
    if ISNULL(@lastName, '') <> ''
    BEGIN
        SET @hasUserFilter =  1 
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''
    END
    -- user name filter
    if ISNULL(@userName, '') <> ''
    BEGIN
        SET @hasUserFilter =  1   
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''
    END
    -- email filter
    if ISNULL(@email, '') <> ''
    BEGIN
        SET @hasUserFilter =  1   
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''
    END
    if ISNULL(@searchText, '') <> ''
    BEGIN
        SET @hasUserFilter =  1
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
            (
                Users.First_Name like ''%' + @searchText + '%''
                or Users.Last_Name like ''%' + @searchText + '%''
                or Users.User_Name like ''%' + @searchText + '%''
                or Users.Email like ''%' + @searchText + '%''
            )
            '
    END
END 

-- user status filter
if ISNULL(@userStatus, '') <> ''
BEGIN
    SET @hasUserFilter =  1
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
END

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
        User_Managers.Manager_Id as Manager_Id
        from Users
        left join User_Managers on Users.User_Id = User_Managers.User_Id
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
        Users.User_Id,
        case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
        User_Managers.Manager_Id as Manager_User_Id
        from Users
        left join User_Managers on Users.User_Id = User_Managers.User_Id
        left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
    ) as sourcetable
    PIVOT 
    (
        MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
    ) as PivotTable) as p2
    ON p1.User_Id = p2.User_Id'
EXEC(@Query)
END

DROP TABLE IF EXISTS #tblEntities
DROP TABLE IF EXISTS #tblBatchesDurationAndTimeSpent
DROP TABLE IF EXISTS #tblClassroomBatches
DROP TABLE IF EXISTS #tblRevelantBatches

CREATE TABLE #tblEntities(
    TotalCount INT,
    User_Id INT,
    Entity_Id  NVARCHAR(MAX),
    Entity_Type INT
)

CREATE TABLE #tblBatchesDurationAndTimeSpent(
    Module_Id NVARCHAR(MAX),
    Batch_Id INT,
    User_Id INT,
    Duration INT,
    Time_Spent  NVARCHAR(150)
)

CREATE TABLE #tblClassroomBatches(
    Module_ID INT,
    User_Id INT,
    Batch_Id INT,
    Attendance_Status NVARCHAR(MAX),
    Enrolled_On DATETIME,
    Completed_On DATETIME
)

CREATE TABLE #tblRevelantBatches(
    Module_ID INT,
    Batch_Id INT
)

IF ISNULL(@moduleType,4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
BEGIN
SET @Query = N'INSERT INTO #tblRevelantBatches
    Select
    Module_Id,
    Batch_Id
    FROM Module_Batches
    WHERE Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
    AND Module_Batches.Batch_Start_Date <=  ''' + cast(@toTimePeriod as varchar(100)) + ''''
EXEC(@Query)


INSERT INTO #tblClassroomBatches
SELECT 
    ma.Module_Id,
    ma.User_Id,
    COALESCE(mpl.Batch_Id, mam.Batch_Id) AS Batch_Id,
    CASE  
        -- Case 1: No session participation log exists and main attendance is 0 (present)
        WHEN mpl.Attendance = 0 
        AND NOT EXISTS (
            SELECT 1 FROM Module_Session_Participation_Log mspl 
            WHERE mspl.Module_Id = ma.Module_Id 
            AND mspl.User_Id = ma.User_Id 
            AND mspl.Batch_Id = COALESCE(mpl.Batch_Id, mam.Batch_Id)
        ) THEN 'present'
        
        -- Case 2: considerAllSessionAttendanceForBatchCompletion = false and at least one session has attendance = 0
        WHEN (SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) 
              FROM Application_Settings WHERE Setting_Id = 44) = 0
        AND EXISTS (
            SELECT 1 FROM Module_Session_Participation_Log mspl 
            WHERE mspl.Module_Id = ma.Module_Id 
            AND mspl.User_Id = ma.User_Id 
            AND mspl.Batch_Id = COALESCE(mpl.Batch_Id, mam.Batch_Id)
            AND mspl.Attendance = 0
        ) THEN 'present'
        
        -- Case 3: considerAllSessionAttendanceForBatchCompletion = true and ALL sessions have attendance = 0
        WHEN (SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) 
              FROM Application_Settings WHERE Setting_Id = 44) = 1  
        AND EXISTS (
            SELECT 1 FROM Module_Session_Participation_Log mspl 
            WHERE mspl.Module_Id = ma.Module_Id 
            AND mspl.User_Id = ma.User_Id 
            AND mspl.Batch_Id = COALESCE(mpl.Batch_Id, mam.Batch_Id)
        )
        AND NOT EXISTS (
            SELECT 1 FROM Module_Session_Participation_Log mspl 
            WHERE mspl.Module_Id = ma.Module_Id 
            AND mspl.User_Id = ma.User_Id 
            AND mspl.Batch_Id = COALESCE(mpl.Batch_Id, mam.Batch_Id)
            AND mspl.Attendance <> 0
        ) THEN 'present'
        
        -- Default case: absent
        ELSE 'absent' 
    END AS Attendance_status,
    mb.Batch_Start_Date AS EnrolledOn,
    mb.Batch_End_Date AS CompletedOn
FROM module_audiences ma
INNER JOIN Module_Batches mb ON ma.Module_Id = mb.Module_Id 
LEFT JOIN Module_Participation_Log mpl ON ma.Module_Id = mpl.Module_Id 
    AND ma.User_Id = mpl.User_Id
	AND mb.Batch_Id = mpl.Batch_Id
LEFT JOIN Module_Audience_Metadata mam ON ma.Module_Id = mam.Module_Id 
    AND ma.User_Id = mam.User_Id
	AND mb.Batch_Id = mam.Batch_Id
INNER JOIN #tblRevelantBatches rb ON mb.Module_Id = rb.Module_ID AND mb.Batch_Id = rb.Batch_Id
INNER JOIN Modules MODULE ON MODULE.Module_ID = ma.Module_ID
WHERE ma.module_id IN (
    SELECT modules.Module_ID 
    FROM modules
    INNER JOIN #tblRevelantBatches ON modules.Module_Id = #tblRevelantBatches.Module_Id
    WHERE Module_Type = 4
)
AND (mam.Batch_Id IS NOT NULL OR mpl.Batch_Id IS NOT NULL)

END

DECLARE @inputJson NVARCHAR(MAX)
SET @inputJson = (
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
    @includeUDFFilter as isudfFilter,
    @hasUserFilter as hasUserFilter,
    @preferredExportUdfFieldsJson as preferredExportUdfFieldsJson
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
)

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)

SET @inputJson = JSON_MODIFY(@inputJson, '$.fetchType', 2)

IF isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null
BEGIN
    
INSERT INTO #tblBatchesDurationAndTimeSpent
SELECT 
    Module_Id,
    Batch_Id,
    User_Id,
    SUM(Duration) AS Duration,
    SUM(TimeSpent) AS TimeSpent
FROM
(
    SELECT 
        e.User_Id,
        e.Entity_Id AS Module_Id,
        mb.Batch_Id,
        CASE 
            WHEN lsem.Entity_Id IS NULL AND Session_Start_Date IS NULL
                THEN CAST(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) AS DECIMAL(18, 2))
            WHEN lsem.Entity_Id IS NULL AND Session_Start_Date IS NOT NULL
                THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS DECIMAL(18, 2))
            WHEN lsem.Entity_Id IS NOT NULL
                THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS DECIMAL(18, 2))
            ELSE 0
        END AS Duration,
        CASE 
            WHEN ISNULL(mb.IsOld_TimeSpent_Batch, 1) = 1 THEN
                CAST(
                    CASE 
                        WHEN lsem.Entity_Id IS NULL AND Session_Start_Date IS NULL
                            THEN DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)
                        WHEN lsem.Entity_Id IS NULL AND Session_Start_Date IS NOT NULL
                            THEN DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)
                        WHEN lsem.Entity_Id IS NOT NULL
                             AND Session_Start_Date IS NOT NULL
                             AND (
                                (Live_Session_Provider_Type = 50005
                                     AND ISJSON(mp.Meta_Data) = 1
                                     AND CAST(JSON_VALUE(mp.Meta_Data, '$.isBasicGmeet') AS BIT) = 1)
                                OR 
                                (Live_Session_Provider_Type = @msTeamsD
                                     AND Attendance_Sync_Type = @manualAttSyncType)
                            )
                            THEN DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)
                        WHEN lsem.Entity_Id IS NOT NULL
                            THEN TRY_CAST(JSON_VALUE(lsaud.Audience_Metadata, '$.sessionAttendedDuration') AS DECIMAL(18,2))
                        ELSE 0
                    END AS DECIMAL(18, 2)
                )
            ELSE
                CASE 
                    WHEN lsem.Entity_Id IS NOT NULL
                        AND (
                            (Live_Session_Provider_Type = @Gmeet
                                AND ISJSON(mp.Meta_Data) = 1
                                AND CAST(JSON_VALUE(mp.Meta_Data, '$.isBasicGmeet') AS BIT) = 1)
                            OR 
                            (Live_Session_Provider_Type = @msTeamsD
                                AND Attendance_Sync_Type = @manualAttSyncType)
                        )    
                    THEN
                            CASE 
							   WHEN mspl.Attendance = 0  
							     THEN CAST((DATEDIFF(SECOND, Session_Start_Date, Session_End_Date)) / 60.0 AS DECIMAL(18,2))
                               ELSE 0 
							END
                    WHEN lsem.Entity_Id IS NOT NULL
                        AND JSON_VALUE(lsaud.Audience_Metadata, '$.sessionAttendedDuration') IS NOT NULL
                        AND TRY_CAST(JSON_VALUE(lsaud.Audience_Metadata, '$.sessionAttendedDuration') AS DECIMAL(18,2)) > 0
                    THEN CAST(JSON_VALUE(lsaud.Audience_Metadata, '$.sessionAttendedDuration') AS DECIMAL(18,2))
                    
                    WHEN ISNULL(mspl.Attendance, mpl.Attendance) = 0 THEN
                        CASE
                            WHEN bs.Module_SessionRecord_Id IS NOT NULL
                            THEN CAST((DATEDIFF(SECOND, Session_Start_Date, Session_End_Date)) / 60.0 AS DECIMAL(18,2))
                            ELSE CAST((DATEDIFF(SECOND, Batch_Start_Date, Batch_End_Date)) / 60.0 AS DECIMAL(18,2))
                        END
                    ELSE 0
                END
        END AS TimeSpent
    FROM #tblEntities e
    INNER JOIN Modules m ON m.Module_ID = e.Entity_Id AND Entity_Type = 4
    INNER JOIN Module_Audiences ma ON ma.Module_ID = e.Entity_Id AND ma.User_Id = e.User_Id
    INNER JOIN Module_Batches mb ON mb.Module_Id = e.Entity_Id
    INNER JOIN #tblClassroomBatches cb ON cb.Module_Id = e.Entity_Id 
        AND cb.Batch_Id = mb.Batch_Id 
        AND cb.User_Id = e.User_Id
    LEFT JOIN Batch_Sessions bs ON bs.Module_Id = m.Module_ID AND bs.Batch_Id = cb.Batch_Id
    LEFT JOIN Live_Session_To_Entity_Mappings lsem ON lsem.Entity_Id = bs.Module_SessionRecord_Id
    LEFT JOIN MOOC_Partners mp ON mp.Partner_Id = lsem.Live_Session_Provider_Type
    LEFT JOIN Live_Session_To_Entity_Module_Audiences lsaud 
        ON lsaud.Entity_Id = bs.Module_SessionRecord_Id 
        AND e.User_Id = lsaud.User_Id 
    LEFT JOIN Module_Session_Participation_Log mspl 
        ON mspl.Module_Id = m.Module_ID 
        AND mspl.User_Id = e.User_Id 
        AND mspl.Batch_Id = cb.Batch_Id
        AND mspl.Session_Id = bs.Module_SessionRecord_Id
    LEFT JOIN Module_Participation_Log mpl 
        ON mpl.Module_Id = m.Module_ID 
        AND mpl.User_Id = e.User_Id 
        AND mpl.Batch_Id = cb.Batch_Id
    WHERE (Batch_Status = 3 OR lsem.Entity_Id IS NULL)
      AND Attendance_Status = 'present'
) a
GROUP BY User_Id, Module_Id, Batch_Id;

END

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query) 

END
GO


