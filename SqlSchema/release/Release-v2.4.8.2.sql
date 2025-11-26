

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
    @outputColumnNames NVARCHAR(MAX) = '',
    @userIds NVARCHAR(MAX) = NULL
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
    declare @userIdsFilterQuery nvarchar(max) = '';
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

CREATE TABLE #tblFilterUserIds
(
    User_Id int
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
    
    -- Set userIds filter
    IF (@userIds is not null and ISJSON(@userIds) = 1)
        begin
            Insert into #tblFilterUserIds(User_Id)
            select value as UserId from OPENJSON(@userIds);
            
            set @userIdsFilterQuery = ' INNER JOIN #tblFilterUserIds AS fui ON fui.User_Id = Users.User_Id ';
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
            ' + @userIdsFilterQuery
            + iif(@whereQuery <> '', ' where ', '') + @whereQuery;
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
                ' + @userIdsFilterQuery +
                + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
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
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
        ' + @userIdsFilterQuery +
        + iif(@orderBy = @totalTimeSpentHeaderAlias,
              ' order by #tblSummaryReport.Total_Time_Spent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                     , iif(@isReport = 1, ' order by [User Name] ', ''))

SET @query = IIF(ISNULL(@outputColumnNames, '') <> '' , ' select ' + @outputColumnNames +' from ('+ @query +') as U ', @query)
    exec(@query)
END
GO

---- End of Script 1


IF COL_LENGTH('Contests', 'Is_Published') IS NULL
    BEGIN
        ALTER TABLE Contests
            ADD Is_Published BIT NOT NULL DEFAULT 0;
    END
GO

UPDATE Contests
SET Is_Published = 1
WHERE Start_Date < GETUTCDATE()
GO

IF COL_LENGTH('Contests', 'Published_Date') IS NULL
    BEGIN
        ALTER TABLE Contests
            ADD Published_Date DATETIME NULL;
    END
GO

UPDATE C
SET Published_Date = c.Updated_On
FROM Contests C
WHERE Is_Published = 1
  AND Published_Date IS NULL
  AND Start_Date < GETUTCDATE()
GO

ALTER TABLE Contest_Badge_Mapping
    ALTER COLUMN Job_Id UNIQUEIDENTIFIER NULL
GO
---- End of Script 2



IF OBJECT_ID(N'dbo.Chat_Attachment_Pages', N'U') IS NOT NULL  
   DROP TABLE [dbo].[Chat_Attachment_Pages]; 

IF OBJECT_ID(N'dbo.Chat_Attachments', N'U') IS NOT NULL  
   DROP TABLE [dbo].[Chat_Attachments]; 
---- End of Script 3


DECLARE @tableName NVARCHAR(100) = 'Module_Audiences'
DECLARE @columnNames NVARCHAR(MAX) 
DECLARE @Indexedcolumns NVARCHAR(MAX) 
DECLARE @objectId BIGINT
DECLARE @indexPresent BIT

SELECT @objectId =  Object_Id from sys.Tables where name=@tableName

SET @columnNames ='Is_Complete,Published_On'
SET @Indexedcolumns = ''

Select @Indexedcolumns = @Indexedcolumns +CONCAT((Select column_id from sys.columns where name=Item and object_id=@objectId),':',row_number() OVER (ORDER BY @columnNames),':','0')+'' from UTIL_SplitString(@columnNames,',')
--select  @Indexedcolumns

;WITH CTE_Index (IndexId, IndexData)
AS
(
	Select index_id as IndexId, STRING_AGG(CONCAT(column_id,':',key_ordinal,':',is_descending_key),'') as IndexData from Sys.index_columns
		where object_id = @objectId and is_included_column = 0
	group by index_id
)

SELECT @indexPresent = 1 WHERE EXISTS (Select 1 from CTE_Index WHERE IndexData = @Indexedcolumns)

IF ISNULL(@indexPresent,0) = 0
BEGIN
	IF NOT  EXISTS (SELECT * FROM sys.indexes 
				WHERE name='NclIndx_Module_Audiences_Is_Complete_Published_On' AND object_id = OBJECT_ID('Module_Audiences'))
	BEGIN
		Create NonClustered Index NclIndx_Module_Audiences_Is_Complete_Published_On On Module_Audiences
			(Is_Complete , Published_On)
	END
END
GO
---- End of Script 4


/****** Object:  StoredProcedure [dbo].[GetDetailsOnTeamMemberEventsForLearner]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetDetailsOnTeamMemberEventsForLearner]
GO
/****** Object:  StoredProcedure [dbo].[GetDetailsOnTeamMemberEventsForLearner]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO







  
  

CREATE  or ALTER  PROCEDURE [dbo].[GetDetailsOnTeamMemberEventsForLearner]    
 @userId int    
AS    
BEGIN    
    
    
 --IF OBJECT_ID('tempdb..#MyTeamMembers') IS NOT NULL    
 --    DROP TABLE #MyTeamMembers    
    
 --IF OBJECT_ID('tempdb..#MemberEvents') IS NOT NULL    
 --    DROP TABLE #MemberEvents    
    
 --IF OBJECT_ID('tempdb..#MyTeamIds') IS NOT NULL    
 --    DROP TABLE #MyTeamIds    
    
 
    
 CREATE TABLE #MyTeamMembers (    
  userId INT    
 )    
    
 CREATE TABLE #MemberEvents (    
 eventId INT NULL,     
 eventType INT NULL, -- 1 - Module Completion, 2 - Module enrollment, 3 - Quiz 100%, 4 - Buzz posted, 5 - Buzz commented  
 eventName NVARCHAR(200) NULL,    
 eventDate DATETIME NULL,    
 memberId INT NULL    
 )    
      
 CREATE TABLE #MyTeamIds (     
 teamId INT NULL
 )    
    
INSERT INTO #MyTeamIds    
	SELECT DISTINCT Team_Id as  teamId    
	FROM   Teams     
	WHERE  (Created_By = @userID OR     
		   Team_Id IN (SELECT Team_Id FROM Team_Members where Member_Id = @userID and Member_Status = 2))
		   AND Is_Disabled!=1;       
    
 INSERT INTO #MyTeamMembers    
 SELECT DISTINCT Member_Id 
 FROM   Team_Members   
 Join Users on Users.User_Id = Team_Members.Member_Id and Users.User_Status = 1
 Join #MyTeamIds on #MyTeamIds.teamId = Team_Members.Team_Id
 WHERE 
 Member_Id != @userId 
 AND    Member_Status = 2  
     
    
  -- Insert Module Completions of Team members into #MemberEvents  
  INSERT INTO #MemberEvents    
  select    top 10
  ma.Module_ID  AS eventId,     
  1 as eventType,    
  Modules.module_name  AS eventName,    
  Completed_On as eventDate,    
  a.userId as memberId    
  from     
  Module_Audiences ma
    join #MyTeamMembers  a on a.userId =ma.User_Id
	Join Modules on Modules.Module_ID = ma.Module_ID
	where     
  Is_Complete = 1        
  AND DATEDIFF(day, Completed_On, GETUTCDATE()) <= 7  
  order by Completed_On  DESC;  
    
  -- Insert Module Enrollments of Team members into #MemberEvents  
  INSERT INTO #MemberEvents    
  SELECT top 10 
  ma.Module_ID  AS eventId,     
  2 AS eventType,    
   Modules.module_name AS eventName,    
  Published_On AS eventDate,    
 a.userId AS memberId    
  FROM     
  Module_Audiences ma 
  join #MyTeamMembers  a on a.userId =ma.User_Id
  	Join Modules on Modules.Module_ID = ma.Module_ID

  WHERE     
  Is_Complete = 0      
  AND DATEDIFF(day, Published_On, GETUTCDATE()) <= 7   
  order by Published_On  DESC;  
    
  -- Insert Quiz 100% scored by Team members   
  INSERT INTO #MemberEvents    
  SELECT TOP 1     
  lac.Activity_Id AS eventId,  
  3 AS eventType,    
  m.module_name as eventName,    
  lac.Completed_On as eventDate,    
  a.userId AS memberId    
  FROM     
  Learner_Activity_Completion AS lac    
  INNER JOIN Module_Activities_Mapping MAP ON MAP.Activity_ID = lac.Activity_Id  
  INNER JOIN Modules M ON M.Module_ID = MAP.Module_ID  
  join #MyTeamMembers  a on a.userId =lac.User_Id
  WHERE  lac.Is_Complete = 1  and lac.Activity_Score = 100 
  AND DATEDIFF(day, lac.Completed_On, GETUTCDATE()) <= 7   
  order by lac.Completed_On  DESC;    
    
  -- Insert Buzz posts by Team members  
  INSERT INTO #MemberEvents    
  SELECT TOP 1     
  buzzPosts.BuzzPost_Id AS eventId,    
  4 AS eventType,    
 Teams.team_name  AS eventName,    
  buzzPosts.Created_On as eventDate,    
  a.userId AS memberId    
  FROM BuzzPosts  
  join #MyTeamMembers  a on a.userId = BuzzPosts.Created_By
  join  Teams on Teams.Team_Id =  buzzPosts.Buzz_Context_Id
  Join #MyTeamIds on #MyTeamIds.teamId =  BuzzPosts.Buzz_Context_Id
  WHERE     
  Buzz_Context_Type = 4  AND DATEDIFF(day, BuzzPosts.Created_On, GETUTCDATE()) <= 7     
  ORDER BY BuzzPosts.Created_On DESC    
    
  -- Insert Buzz comments by Team members  
  INSERT INTO #MemberEvents    
  SELECT   TOP 1  
  bp.BuzzPost_Id AS eventId,    
  5 AS eventType,    
  Teams.team_name  AS eventName,    
  bc.Commented_On as eventDate,    
  a.userId AS memberId    
  FROM BuzzPost_Comments AS bc    
  INNER JOIN BuzzPost_Views bv on bv.View_Id = bc.View_Id and bv.BuzzPost_Id = bc.BuzzPost_Id  
  INNER JOIN BuzzPosts AS bp ON bp.BuzzPost_Id = bv.BuzzPost_Id 
  join #MyTeamMembers  a on a.userId = bv.User_Id
   join  Teams on Teams.Team_Id =  bp.Buzz_Context_Id
  Join #MyTeamIds on #MyTeamIds.teamId =  bp.Buzz_Context_Id
  where bp.Buzz_Context_Type = 4    
  AND DATEDIFF(day, bc.Commented_On, GETUTCDATE()) <= 7   
  ORDER BY Commented_On DESC  
 
   
 SELECT     
 us.User_Id AS userId,    
 us.First_Name AS firstName,    
 us.Last_Name AS lastName,    
 us.Profile_Pic AS profilePic,    
 (Select me.*  ORDER BY eventDate DESC  FOR JSON PATH  ) AS userEventData 
 FROM #MyTeamMembers tm  
 INNER JOIN #MemberEvents me on me.memberId = tm.userId  and me.eventId is not null
 INNER JOIN Users us ON us.User_Id = tm.userId;
END    
    
GO
---- End of Script 5


IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'bg' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('bg', N'Bulgarian (български)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'el' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('el', N'Greek (Ελληνικά)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'hu' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('hu', N'Hungarian (Magyar)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'lt' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('lt', N'Lithuanian (lietuvių)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'pl' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('pl', N'Polish (Polski)')
END

IF(SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'ro' ) IS NULL
BEGIN
	INSERT INTO Constants_Language values ('ro', N'Romanian (Română)')
END

GO
---- End of Script 6


CREATE OR ALTER   PROCEDURE [dbo].[GetJourneyUsers]
	@udfFilterJson NVARCHAR(MAX),
	@journeyId INT = null,
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@searchText NVARCHAR(150),
	@includeInActiveUsers BIT,
	@journeyLaunchDateFilter NVARCHAR(MAX)

AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,@journeyId,@includeInActiveUsers,@searchText,null,null,null,@journeyLaunchDateFilter

DECLARE @totalCount INT;

SET @totalCount = (Select count(1) from #tblFilteredUserIds);

select
users.User_id as dbId,
users.User_Name as userId,
users.User_Status as userStatus,
@totalCount as totalCount,
CONCAT(users.First_Name,' ',users.Last_Name) as userName
from users inner join #tblFilteredUserIds on users.User_Id = #tblFilteredUserIds.User_Id
ORDER BY userName ASC
OFFSET ISNULL(@offset,0) ROWS
FETCH NEXT ISNULL(@fetchCount,2000000000) ROWS ONLY





END
GO
---- End of Script 7


CREATE OR ALTER     PROCEDURE [dbo].[FilterUserIds]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@journeyId INT,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null,
	@additionalFilterQuery NVARCHAR(MAX) = null,
	@userIds NVARCHAR(MAX) = null,
	@journeyLaunchDateFilter NVARCHAR(Max) = null
AS
BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblJourneyLaunchDateFilter

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @UdfFilterQuery AS NVARCHAR(MAX)
DECLARE @isLaunchedDateFilterAvailable AS INT = 0

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

CREATE TABLE #tblJourneyLaunchDateFilter
(
	learnerLaunchedDate DATE,
)

IF @journeyLaunchDateFilter is not null and ISJSON(@journeyLaunchDateFilter) > 0
BEGIN
	INSERT INTO #tblJourneyLaunchDateFilter
		select value as learnerLaunchedDate from OPENJSON(@journeyLaunchDateFilter) 
	SET @isLaunchedDateFilterAvailable = (select count(1) from #tblJourneyLaunchDateFilter)
END

SET @Query = ''
DECLARE @managerUserStatus INT
IF @managerId is not null and @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) 
		+ ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' + cast(@managerTypeId as varchar(10))  + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END



IF @udfFilterJson is NOT NULL
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SELECT @UdfFilterQuery= ISNULL(@UdfFilterQuery + ' UNION ALL ','') 
			+ filterQuery
	FROM (
		select 
		'select 
		distinct User_Id 
		from UDF_Summary 
		where '
		+
		case when fieldValue is null
		then
			'Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
		else
			'Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')' 
		end
		as filterQuery from OPENJSON(@udfFilterJson)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(300)  '$.fieldValue'
		)as udfFilter
		inner join Organisation_Meta_Data_Definitions on udfFilter.fieldId = Organisation_Meta_Data_Definitions.Field_ID
	) AS filters

	IF ISNULL(@UdfFilterQuery,'') <> ''
	BEGIN
		DECLARE @udfFilterCount INT = (select count(1) from OPENJSON(@udfFilterJson))
		SET @UdfFilterQuery = 'select User_Id from
								(
								' + @UdfFilterQuery + '
								)a group by User_Id having count(1) = ' + cast(@udfFilterCount as varchar(5)) 
		SET @Query = @Query + @UdfFilterQuery
	END
END

IF @userId is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'select ' + cast(@userId as varchar(10)) + ' as User_Id'
END

IF @adminUserId is not null and (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0 
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@adminUserId as varchar(10)) + ')'
END

IF @firstName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where First_Name like ''%' + @firstName + '%'''
END

IF @lastName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Last_Name like ''%' + @lastName + '%'''
END

IF @userName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Name like ''%' + @userName + '%'''
END

IF (@userIds <> '' AND @userIds IS NOT NULL)
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT value as User_Id from string_split('''+@userIds+''','','')'
END

IF @searchText is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where ( first_name like ''%' + @searchText + '%'' 
			or last_name like ''%' + @searchText + '%'' 
			or user_name like ''%' + @searchText + '%'' 
			or email like ''%' + @searchText + '%'' ) '
END

IF @email is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Email like ''%' + @email + '%'''
END

IF @userContexts is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + 
	N'SELECT User_Id from Users where ISJSON(User_Contexts) = 1 
	and  
	exists
	(
		select
		1
		from
		OPENJSON(User_Contexts,''$'') as userContext INNER JOIN OPENJSON(''' + @userContexts + ''',''$'') as filterUserContext  on userContext.value = filterUserContext.value
	)
	'
END


IF @userStatus is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Status = ' + cast(@userStatus as varchar(1))
END

IF @additionalFilterQuery is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + @additionalFilterQuery
END


IF @Query <> ''
BEGIN
	SET @Query = REPLACE(@Query, '{insertQuery}', 'insert into #tblFilteredUserIds ');
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	select User_Id from Users
END

IF @journeyId IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id = @journeyId
	left join #tblJourneyLaunchDateFilter on  #tblJourneyLaunchDateFilter.learnerLaunchedDate = cast(journey_users.Launched_Date as Date) and journey_id = @journeyId
	WHERE  journey_users.User_Id is null or (@isLaunchedDateFilterAvailable <> 0 and learnerLaunchedDate is null)
END

IF @journeyIds IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
	WHERE  journey_users.User_Id is null
END

select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where (User_Status != 2 or ISNULL(@includeInActiveUsers,0) = 1) and (Users.Is_Archived is null or Users.Is_Archived <> 1)

END

GO

---- End of Script 8


WITH wdgt as
(
 SELECT * FROM Application_Settings
 CROSS APPLY openJSON(Setting_Value,'$.learnerLandingPage.default.widgets') w
 WHERE Setting_Id = 34
 AND JSON_VALUE(w.value, '$.componentId') = 'personalizedSkillsView'
)

 Update wdgt SET 
 Setting_Value = JSON_MODIFY(Setting_Value , '$.learnerLandingPage.default.widgets[' + wdgt.[key] + '].disableSkillAssessments', CAST(0 AS BIT)) where Setting_Id= 34

 GO

---- End of Script 9


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[SelfPacedAudienceBulkReset]
	-- Add the parameters for the stored procedure here
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@isAutoReset BIT = 0,
	@isUnenrollment BIT = 0
AS
BEGIN
	DECLARE @now datetime = GETUTCDATE();
	DECLARE @error nvarchar(max) = NULL;
	DECLARE @resetDelayInDays int;
	
	SET @resetDelayInDays = (SELECT JSON_VALUE(Module_Metadata, '$.resetDelayInDays') FROM Modules WHERE Module_Id = @moduleId);
	
	CREATE TABLE #tblInputUserIds
	(
	  User_Id INT
	);

	CREATE TABLE #tblModuleActivities
	(
		Activity_Id int,
		Activity_Type_Id int
	);

	CREATE TABLE #blobAssetsToDelete
	(
		Blob_Url nvarchar(1000)
	);

	CREATE TABLE #assignmentIdsToRemoveNotifications
	(
		Assignment_Id int
	);

	CREATE TABLE #surveyResponseTokens
	(
		Token nvarchar(500)
	);

	IF EXISTS(SELECT 1 FROM Modules WHERE Module_ID = @moduleId)
	BEGIN TRY
 
      BEGIN TRANSACTION

			-- users to reset module who exists in module_audience table
			INSERT INTO #tblInputUserIds 
			SELECT DISTINCT value 
			FROM OPENJSON(@userIdsJson,'$')
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = value
			WHERE Module_Audiences.Module_ID = @moduleId;

			--Activities of the module
			INSERT INTO #tblModuleActivities
				 ( Activity_Id, Activity_Type_Id )
			SELECT distinct Activities.Activity_Id, Activities.Activity_Type_ID FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID 
			WHERE Module_ID = @moduleId;

			INSERT INTO #assignmentIdsToRemoveNotifications
				( Assignment_Id )
			SELECT distinct #tblModuleActivities.Activity_Id
			FROM #tblModuleActivities
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--Archive Module_Audiences record
			IF @isAutoReset = 1
			BEGIN
				INSERT INTO Module_Audiences_Archive
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score,Archival_Type )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score, 1 -- Auto-Reset
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END

			--removing module usage entries for users
			--tables to remove records
	
			--1. Participant_Activity_Engagement_Analytics
			INSERT INTO Participant_Activity_Engagement_Analytics_DELETED
				 ( Participant_Id, Participant_Session_Id, Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, Updated_On )
			SELECT Participant_Id, Participant_Session_Id, Participant_Activity_Engagement_Analytics.Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, @now
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			DELETE Participant_Activity_Engagement_Analytics
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			--2. Learner_Activity_Completion
			INSERT INTO Learner_Activity_Completion_DELETED
				 ( Activity_Id, User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent, Updated_On )
			SELECT Learner_Activity_Completion.Activity_Id, Learner_Activity_Completion.User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent,  @now
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Completion
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			--3. Learner_Activity_Analytics
			INSERT INTO Learner_Activity_Analytics_DELETED
				 ( Analytics_Id, User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Updated_On )
			SELECT Analytics_Id, Learner_Activity_Analytics.User_Id, Learner_Activity_Analytics.Activity_Id, Start_Time, End_Time, Meta_Data,  @now	
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Analytics
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			--4. Learner_Module_Summary
			INSERT INTO Learner_Module_Summary_DELETED
				 ( Module_Id, User_Id, Completed_Activities, Updated_On )
			SELECT Module_Id, Learner_Module_Summary.User_Id, Completed_Activities, @now
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			DELETE Learner_Module_Summary
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			--5. Quiz_Participants
			INSERT INTO Quiz_Participants_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent, Meta_Data )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent, Meta_Data
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--6 Quiz_Participant_Answers
			INSERT INTO Quiz_Participant_Answers_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Participant_Answer_Data
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--7. Quiz_Participants_Past_Attempts 
			INSERT INTO Quiz_Participants_Past_Attempts_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent, Attempt_Number
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants_Past_Attempts
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ
	
			--8. Quiz_Participant_Answers_Past_Attempts
			INSERT INTO Quiz_Participant_Answers_Past_Attempts_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Attempt_Number, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Attempt_Number, Participant_Answer_Data
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers_Past_Attempts
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--9. Question_User_Responses --FLAHSCARD
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			--10. File_Attachment_Pages - ASSIGNMENT
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachment_Pages.Page_Url 
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			INSERT INTO File_Attachment_Pages_DELETED 
				 ( Attachment_Id, Page_Sequence, Page_Url, Page_Size, Updated_On )
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size, @now
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			DELETE File_Attachment_Pages
			FROM  File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			--11. File_Attachments
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachments.Orginal_File_Url
			FROM File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			INSERT INTO File_Attachments_DELETED 
				 ( Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, Updated_On, Uploaded_By, Uploaded_For )
			SELECT Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, @now, Uploaded_By, Uploaded_For
			FROM File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			DELETE File_Attachments
			FROM  File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			--12. Question_User_Responses - ASSIGNMENT
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--13. Assignment_Participants
			INSERT INTO Assignment_Participants_DELETED
				 ( Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On )
			SELECT Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Assignment_Participants
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--14. Question_User_Responses - INTERACTIVE_VIDEO
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO

			DELETE Question_User_Responses
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO
			
			--15. User_Preference			
			INSERT INTO User_Preference
				 ( User_Id, User_Preference, Updated_On )
			SELECT #tblInputUserIds.User_Id, CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + CAST(IsNull(Module_Audiences.Cumulative_Time_Spent, 0) as nvarchar(100)) + ' }' as nvarchar(max)), @now
			FROM #tblInputUserIds
			INNER JOIN Module_Audiences 
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId
			LEFT JOIN User_Preference 
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			WHERE User_Preference.User_Id is null


			UPDATE User_Preference
				SET User_Preference.User_Preference = IIF(
					ISNULL(ISJSON(User_Preference.User_Preference), 0) = 0,
					CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + IsNull(Module_Audiences.Cumulative_Time_Spent, 0) + ' }' as nvarchar(max)),
					CAST(JSON_MODIFY(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent', CAST(ISNULL(JSON_VALUE(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent'), 0) AS int) + IsNull(Module_Audiences.Cumulative_Time_Spent, 0)) as nvarchar(max))
				)
			FROM User_Preference
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId


			--16. User_Certificates
			INSERT INTO User_Certificates_DELETED
				 ( User_Certificate_Id, User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, Updated_On, MetaData, Certificate_PDF_Url )
			SELECT User_Certificate_Id, User_Certificates.User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, @now, MetaData, Certificate_PDF_Url
			FROM User_Certificates
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Certificates.User_Id
			WHERE User_Certificates.Certificate_Entity_Id = @moduleId
			AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE

			DELETE User_Certificates
			FROM User_Certificates
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Certificates.User_Id
			WHERE User_Certificates.Certificate_Entity_Id = @moduleId
			AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE

			--17. Mark Quizzes draft if there are no submissions post delete
			UPDATE Quizzes
			SET Quizzes.Quiz_Status = 1, -- DRAFT
				Quizzes.Is_Published = 0
			FROM Quizzes
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Quizzes.Quiz_ID
				and #tblModuleActivities.Activity_Type_Id = 3 -- Activity Id 3 is for QUIZ
			WHERE (
				SELECT COUNT(1) 
				FROM Quiz_Participants
				WHERE Quiz_Participants.Quiz_ID = Quizzes.Quiz_ID
				AND Quiz_Participants.Participant_Status = 2 -- Participant_Status 2 is for SUBMITTED
			) = 0

			--18. Mark Assignment draft if there are no submissions post delete
			UPDATE Assignments
			SET Assignments.Assignment_Status = 1 -- DRAFT
			FROM Assignments
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignments.Assignment_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Id 2 is for ASSIGNMENT
			WHERE (
				SELECT COUNT(1) 
				FROM Assignment_Participants
				WHERE Assignment_Participants.Assignment_Id = Assignments.Assignment_Id
				AND Assignment_Participants.Participant_Status = 2 -- Participant_Status 2 is for SUBMITTED
			) = 0


			--capture response tokens
			INSERT INTO #surveyResponseTokens
			SELECT distinct JSON_VALUE(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response.token')
			FROM Module_Audiences
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Module_Audiences.User_Id
			WHERE Module_Audiences.Module_ID = @moduleId
			AND ISJSON(Audience_Metadata) = 1 
			AND JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null
			AND ISJSON(JSON_VALUE(Audience_Metadata, '$.webhookResponse')) = 1
			AND JSON_QUERY(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response') is not null

			IF @isUnenrollment <> 1
			BEGIN
			--Update the module_audience table with changed due date
				UPDATE Module_Audiences
				SET Module_Audiences.Is_Complete = 0,
					Module_Audiences.Completed_On = null,
					Module_Audiences.Started_On = null,
					Module_Audiences.Completion_Percentage = 0,
					Module_Audiences.Updated_On = @now,
					Module_Audiences.Cumulative_Time_Spent = 0,
					Module_Audiences.Completion_Due_Date = IIF(@isAutoReset = 1 and @resetDelayInDays is not null, DATEADD(DAY, @resetDelayInDays, @now), Module_Audiences.Completion_Due_Date),
					Audience_Metadata = IIF(ISJSON(Audience_Metadata) = 1 and JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null, JSON_MODIFY(Audience_Metadata, '$.webhookResponse', ''), Audience_Metadata)
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END

			IF @isUnenrollment = 1
			BEGIN

				INSERT INTO Module_Audiences_DELETED
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId

				DELETE ma from Module_Audiences ma
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = ma.User_Id
				WHERE ma.Module_Id = @moduleId
			END

		IF @@TRANCOUNT > 0
         COMMIT
		
   END TRY

   BEGIN CATCH 

      IF @@TRANCOUNT > 0
         ROLLBACK
	 SELECT @error = ERROR_MESSAGE()

   END CATCH
   SELECT @error
	SELECT distinct Assignment_Id FROM #assignmentIdsToRemoveNotifications
	SELECT distinct Blob_Url FROM #blobAssetsToDelete
	SELECT distinct Token FROM #surveyResponseTokens
END
GO
---- End of Script 10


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
@timeZoneOffset INT = 0,
@adminUserId INT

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
	CASE WHEN uc.Certificate_Type=1 THEN 'Internal' WHEN uc.Certificate_Type=3 THEN 'Journey' ELSE 'External' END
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
		SET @whereClause=@whereClause + ' AND ((uc.Certificate_Type = 1 AND CONCAT_WS(''-'' ,uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+') OR (uc.Certificate_Type = 3 AND CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(uc.Issued_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+'))';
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
	CREATE TABLE #tblFilteredCertificates
	(
		Certificate_Id NVARCHAR(MAX)
	)
	IF(@certCount>1)
	BEGIN
		INSERT INTO #tblFilteredCertificates
		select CAST( User_Certificate_Id AS VARCHAR) from @uniqueCertificates;
	END
	ELSE IF(@certCount=1)
	BEGIN
		INSERT INTO #tblFilteredCertificates
		SELECT CAST(User_Certificate_Id AS VARCHAR) from @uniqueCertificates;
	END
	
	IF((@validUntil IS NOT NULL AND LEN(@validUntil)> 0) OR (@issuedOn IS NOT NULL AND LEN(@issuedOn) > 0))
	BEGIN
		IF((Select COUNT(*) FROM #tblFilteredCertificates)>0)
			SET @whereClause=@whereClause;
		ELSE
			SET @whereClause = ' where 1 > 1' -- No certificates exists in the given validity or issued within the days
	END

	

	DECLARE @QueryWithoutLimit NVARCHAR(MAX);
	DECLARE @CountQuery NVARCHAR(MAX);
	DECLARE @orderbyClause NVARCHAR(MAX);
	SET @orderbyClause=N' order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) ';

	DECLARE @allowedUserIdsForAdminAccessCount INT 
	DECLARE @restrictedAdminQuery VARCHAR(MAX)
	SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

	IF(@allowedUserIdsForAdminAccessCount > 0)
	BEGIN 
	SET @whereClause = @whereClause + N' AND Users.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess('+ cast(@adminUserId as varchar(10)) +'))'
	END


	SET @QueryWithoutLimit=N'
	SELECT
	Users.User_Id as [userId],
	(ISNULL(Users.First_Name,'''') + '' '' + ISNULL(Users.Last_Name,'''')) as [userFullName],
	Users.User_Name as [userName],
	Users.User_Status as [userStatus],
	Users.Email as [email],
	CASE WHEN uc.Certificate_Type=1 THEN m.Module_Name
	WHEN uc.Certificate_Type = 3 THEN lj.Journey_Name
	ELSE uc.Course_Accreditation_Name END as [courseAccreditationName],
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
	WHEN uc.Certificate_Type = 3
	THEN
	CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(uc.Issued_On,''yyyy-MM-dd''))
	ELSE
	NULL
	END as uniqueId,
	uc.Certificate_PDF_URL as [certificatePdfUrl],
	' + @ColumnName + '
	from Users
	left outer join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	inner join User_Certificates as uc on Users.User_Id = uc.User_Id
	' + IIF((Select COUNT(*) FROM #tblFilteredCertificates) > 0, 'inner join #tblFilteredCertificates ON #tblFilteredCertificates.Certificate_Id = uc.User_Certificate_ID', '') + '
	LEFT OUTER join Module_Audiences as mad on uc.Certificate_Entity_Id = mad.Module_id  AND uc.User_Id = mad.User_Id
	left outer join Modules as m on m.Module_Id=uc.Certificate_Entity_Id 
	left outer join Learner_Journeys as lj on lj.Journey_Id=uc.Certificate_Entity_Id
	' + @whereClause + ' ';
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


GO
---- End of Script 11

IF NOT EXISTS (Select Email_Type_Id From constants_Email_Types where Email_Type_Id = 91)
BEGIN
    Insert Into constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
    Values(91,
    '{term_selfpaced_module_1} completion',
    'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/ModuleCompletionCertificate.html',
    'moduleName,moduleTerminology,moduleCompletionDate,userFullName',
    'Completion Certificate for {{moduleName}}',
    'Dear {{userFullName}},<br/><br/>',
    '<br/><br/><b>All the best,</b><br/> Administrator<br/><br/>',
    'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
    '{"category":"Issue Certificates as attachments", "categoryOrder": 51}',
    NULL
    )
END
GO
---- End of Script 12
