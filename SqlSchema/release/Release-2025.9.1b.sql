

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
declare @versionNumberAlias VARCHAR(300)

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
SET @versionNumberAlias = iif(@isReport = 1, '[Version]', 'versionNumber')


DECLARE @isArtifactAvailable bit 
SET @isArtifactAvailable  = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);  

DECLARE @isVersionEnabled BIT = (SELECT 
                                    CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.versionConfig.isVersionEnabled'),0) AS BIT) 
                                FROM Application_Settings 
                                where Setting_Id= 44)

DECLARE @versionNumberColumnClause NVARCHAR(MAX);
SET @versionNumberColumnClause = N'
									CASE 
										WHEN ISJSON(Modules.Module_Metadata) > 0 AND CAST(JSON_VALUE(Modules.Module_Metadata, ''$.versionSetting.isVersionEnabled'') AS BIT) = 1 
											THEN CONCAT(ISNULL(Modules.Version_Number, ''1''), ''.0'')
										ELSE  ''-'' 
									END
								'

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
		null ' + @moduleNameHeaderAlias 
        + IIF(@isVersionEnabled = 1,', null ' + @versionNumberAlias,'') + ',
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
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,','+ @versionNumberColumnClause + @versionNumberAlias,'') + '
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
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1 and @isNewTimeSpentReportEnabled = 0,',cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
            2 * MAX(Activities.Estimated_Duration)
        )
    ) / 60.0 as decimal(18,2)) timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1 and @isNewTimeSpentReportEnabled = 0,',IIF(cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        2 * MAX(Activities.Estimated_Duration)  
    ) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
            2 * MAX(Activities.Estimated_Duration)
        )
    ) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '  

    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1 and @isNewTimeSpentReportEnabled = 1,',cast('+ @totalTimeSpent +'/ 60.0 as decimal(18,2)) timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1 and @isNewTimeSpentReportEnabled = 1,',IIF(
        CAST((' + @totalTimeSpent + ') / 60.0 AS DECIMAL(18,2)) BETWEEN 0.01 AND 0.99,
        ''< 1 Minute'',
        CAST(CAST((' + @totalTimeSpent + ') / 60.0 AS DECIMAL(18,2)) AS NVARCHAR(150))
    ) AS [Time Spent (mins)]','') + '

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
    ' + IIF (@isNewTimeSpentReportEnabled = 1 , 'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id', '') + ' 
         
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
    ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2 and @isNewTimeSpentReportEnabled = 0,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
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
    and (Activities.Activity_Type_ID in (11, 6, 2, 13) OR Learner_Activity_Analytics.Meta_Data <> '''')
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
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number, Modules.Module_Metadata','') + '            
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
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-''  ' + @versionNumberAlias,'') + '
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
    ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '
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
		' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-''  ' + @versionNumberAlias,'') + '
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
				#tblBatchesDurationAndTimeSpent.Duration as ' + @durationHeaderAlias,'') + '  
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',
                CAST(#tblBatchesDurationAndTimeSpent.Time_Spent AS decimal(18, 2)) AS timeSpent', '') + '
        ' + IIF((@orderBy = 'timeSpent' OR @fetchType = 2) AND ISNULL(@isReport, 0) = 1, ',
                CAST(#tblBatchesDurationAndTimeSpent.Time_Spent AS NVARCHAR(150)) AS [Time Spent (mins)]','') + '
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(#tblClassroomBatches.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(#tblClassroomBatches.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '    
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    FROM   
    ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 4') + '  
          
    INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID  
    INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID   
    INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id  
	' + IIF(@fetchType = 2, 'INNER JOIN #tblBatchesDurationAndTimeSpent ON #tblBatchesDurationAndTimeSpent.Module_Id = Module_Audiences.Module_Id AND #tblBatchesDurationAndTimeSpent.User_Id = Module_Audiences.User_Id AND #tblBatchesDurationAndTimeSpent.Batch_Id = Module_Batches.Batch_Id', '') + '
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    WHERE Modules.Module_Type = 4  AND (Batch_Status = 3)
    AND Module_Audiences.Audience_Metadata IS NOT NULL and Module_Audiences.Audience_Metadata <> ''''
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
        #tblClassroomBatches.Completed_On, 
        Module_Audiences.Completed_On,
		Module_Audiences.Updated_On,
		Batch_Start_Date, Batch_End_Date
		' + IIF(@fetchType=2, ',#tblBatchesDurationAndTimeSpent.Duration, #tblBatchesDurationAndTimeSpent.Time_Spent', '') + '
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '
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
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-''  ' + @versionNumberAlias,'') + '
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
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '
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
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-'' ' + @versionNumberAlias,'') + '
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
    AND COALESCE(Module_Audiences.Completed_On, Module_Audiences.Updated_On) >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
    AND COALESCE(Module_Audiences.Completed_On, Module_Audiences.Updated_On) <= ''' + cast(@toTimePeriod as varchar(100)) + ''' 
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
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '                    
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
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-'' ' + @versionNumberAlias,'') + '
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
---- End of Script 1


/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByCards]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetFlashCardAnalyticsByCards]
GO
/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByCards]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

--Below procedure is for getting Flashcard analytics by Cards
CREATE     procedure [dbo].[GetFlashCardAnalyticsByCards]
	@activityIds NVARCHAR(MAX),
	@adminUserId int,
	@limit int,
	@offset int,

	@totalCount INT = 0 OUTPUT

AS
BEGIN

	DECLARE @Query NVARCHAR(MAX) = '';
	DECLARE @userFilterQuery NVARCHAR(MAX) = '';

	-- DROP TABLE IF EXISTS #tmpCardAnalytics
	-- DROP TABLE IF EXISTS #tblUserIds
	-- DROP TABLE IF EXISTS #tblActivityIds
	-- DROP TABLE IF EXISTS #tblFlashCardAnalytics	

	CREATE TABLE #tmpCardAnalytics 
	(
		Card_Number int,
		FlashCard_Activity_Id int,
		Card_Type NVARCHAR(max),
		Attempts int,
		questionId int
	)


	CREATE TABLE #tblUserIds
	(
		userId INT
	)

	Create table #tblFlashCardAnalytics	
	(	
		Card_Number int,	
		Time_Spent int,	
		Activity_Id int,	
		User_Id int	
	)

	CREATE TABLE #tblActivityIds
	(
		Activity_ID INT
	);

		INSERT INTO #tblUserIds
			SELECT DISTINCT(ma.USER_ID) from 
				dbo.GetAllowedUserIdsForAdminAccess(@adminUserId) aui
				JOIN Module_Audiences ma 
				ON ma.User_id = aui.user_Id
		

		INSERT INTO #tblActivityIds
	SELECT VALUE from string_split(@activityIds,',');

		IF  EXISTS (SELECT 1 FROM #tblUserIds)
		BEGIN
			SET @userFilterQuery = 'Inner Join #tblUserIds tui on la.user_id = tui.userId'
		END

	SET @Query = N'
		Insert Into #tblFlashCardAnalytics	
		SELECT	[KEY] + 1 Card_Number, 	
		SUM(CAST(ISNULL(Value, 0) AS bigint)) Time_Spent,	
		la.Activity_Id,	
		la.User_Id	
		FROM Learner_Activity_Analytics la		
		INNER JOIN #tblActivityIds on la.Activity_Id = #tblActivityIds.Activity_ID	
		'+ @userFilterQuery+ '
		CROSS APPLY	
		OPENJSON(Meta_Data, ''$'')	
		WHERE ISJSON(Meta_Data) = 1	
		GROUP BY [KEY], la.Activity_Id, la.User_Id'


	EXEC(@Query)

	INSERT into #tmpCardAnalytics
	SELECT  (ROW_NUMBER() OVER (PARTITION BY FlashCard_Activity_Id ORDER BY Page_Sequence)) Card_Number,
			FlashCard_Activity_Id,
			CASE
			WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, '$.isQuizTemplate') = 'true' THEN
				'Question Card'
			ELSE 
				'Flash Card'
			END as Card_Type,
			CASE
			WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, '$.isQuizTemplate') = 'true' THEN
				ISNULL(JSON_VALUE(Page_MetaData, '$.questionConfig.reattemptCount'), 0) + 1
			ELSE
				null
			END as Attempts,
			JSON_VALUE(IIF(fp.Page_MetaData <> '', fp.Page_MetaData, null), '$.questionId')
		FROM FlashCard_Activity_Pages fp
		join #tblActivityIds ai
		on fp.FlashCard_Activity_Id = ai.Activity_ID


	SET @Query =N'
	SELECT  fp.Card_Number cardNumber,
			fp.Card_Type cardType,
			SUM(IIF(ISNULL(la.Time_Spent, 0) = 0, 0, 1)) viewedByCount,
			SUM(ISNULL(la.Time_Spent, 0)) / IIF(SUM(IIF(la.Time_Spent = 0, 0, 1)) = 0, 1, SUM(IIF(la.Time_Spent = 0, 0, 1))) avgTimeSpent,
			CASE 
			WHEN fp.Card_Type = ''Question Card'' THEN
				SUM(IIF(JSON_VALUE(qr.User_Response_MetaData, ''$.isCorrect'') = ''true'', 1, 0))
			ELSE 
				null
			END as correctAnsCount,
			fp.FlashCard_Activity_Id activityId,
			fp.attempts,
			JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as language
	FROM 
	#tmpCardAnalytics fp
	LEFT JOIN #tblFlashCardAnalytics la on la.Card_Number = fp.Card_Number and la.Activity_ID = fp.FlashCard_Activity_Id 
	LEFT JOIN Question_Collection qc 
		on	qc.Question_Context_Id = la.Activity_ID 
		and qc.Question_Context_Type = 3
		and fp.questionId = qc.Question_Id
	LEFT JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id and qr.User_Id = la.User_Id
	INNER JOIN Module_Activities_Mapping mam on fp.FlashCard_Activity_Id = mam.Activity_Id
	INNER JOIN #tblActivityIds on fp.FlashCard_Activity_Id = #tblActivityIds.Activity_ID
	GROUP BY fp.FlashCard_Activity_Id, fp.Card_Number, fp.Card_Type, fp.Attempts,mam.Mapping_Meta_Data
	ORDER BY fp.Card_Number '
	+ IIF(@limit = -1, '' ,'OFFSET '+cast(ISNULL(@offset,0) as nvarchar(max)) +' ROWS FETCH NEXT '+cast(ISNULL(@limit,2000000000)as nvarchar(max))+'  ROWS ONLY')

	EXEC (@Query)

	SET @totalCount  =  (select count(1) from #tmpCardAnalytics)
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
	@userNameForEncryption NVARCHAR(150)=null,
    @emailForEncryption NVARCHAR(150)=null,
	@searchStringForEncryption NVARCHAR(150)=null,
    @outputColumnNames NVARCHAR(MAX) = '',
    @userIds NVARCHAR(MAX) = NULL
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
AND Module_Batches.Batch_Start_Date <=  ''' + cast(@toTimePeriod as varchar(100)) + '''
'
EXEC(@query)

INSERT INTO #tblClassroomBatches
select ma.Module_Id, 
ma.User_Id, 
mb.Batch_Id, 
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
ma.Published_On as EnrolledOn
from   
( 
	select  
	Module_ID, 
	User_Id,
	Published_On,
	( 
		select attendance,comments,sessionParticipationLog,participation.batchId  for json path,WITHOUT_ARRAY_WRAPPER 
	) as Participation_Log, 
	( 
		select audMeta.batchId  for json path,WITHOUT_ARRAY_WRAPPER 
	) as Audience_Metadata
	from module_audiences 
	cross apply 
	( 
		select JSON_VALUE(Participation_Log,'$.attendance') as attendance,JSON_VALUE(Participation_Log,'$.comments') as 		comments,JSON_Query(Participation_Log,'$.sessionParticipationLog') as sessionParticipationLog,JSON_VALUE(Participation_Log,'$.batchId') as batchId 
		union  
		select  
		attendance,comments,sessionParticipationLog,batchId 
		from OPENJSON(Participation_Log,'$.additionalParticipationLogs') 
		with 
		( 
			attendance int '$.attendance', 
			comments NVARCHAR(MAX) '$.comments', 
			sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,  
			batchId int '$.batchId' 
		) 
	)as participation 
	cross apply
	(
		select JSON_MODIFY(Audience_Metadata,'$.webhookResponse',SUBSTRING(JSON_VALUE(Audience_Metadata,'$.webhookResponse'),1,3))  as audienceMetaData
	) audienceMeta
	cross apply 
	( 
		select 
		JSON_VALUE(audienceMetaData,'$.enrollmentType') as enrollmentType,
		JSON_VALUE(audienceMetaData,'$.participantMode') as participantMode,
		JSON_VALUE(audienceMetaData,'$.batchId') as batchId,
		(
			select value from openjson(audienceMetaData) where [key] = 'webhookResponse'
		)  as webhookResponse 
		union  
		select  
		enrollmentType,participantMode,batchId,SUBSTRING(webhookResponse,1,3)
		from OPENJSON(audienceMetaData,'$.additionalBatches') 
		with 
		( 
			enrollmentType int '$.enrollmentType', 
			participantMode int '$.participantMode', 
			batchId int '$.batchId', 
			webhookResponse NVARCHAR(MAX) '$.webhookResponse' 
		) 
	)as audMeta 
	where module_id in (select Module_ID from modules where Module_Type = 4) and audMeta.batchId = participation.batchId 
) as ma  
INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = ma.User_Id
left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.batchId') as int) = mb.batch_id
INNER JOIN #tblRevelantBatches on #tblRevelantBatches.Module_Id = ma.Module_Id and #tblRevelantBatches.Batch_Id = mb.Batch_Id
inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID

SET @query = N'INSERT INTO #tblBatchSessions
Select
#tblClassroomBatches.Module_Id,
Batch_Sessions.Batch_Id,
Live_Session_To_Entity_Mappings.Entity_Id,
Session_Start_Date,
Session_End_Date
FROM
#tblClassroomBatches
LEFT JOIN Batch_Sessions ON Batch_Sessions.Module_Id = #tblClassroomBatches.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id	
LEFT JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
'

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
                Module_Audiences.Module_Id,
                Module_Audiences.User_Id
            FROM Module_Audiences '
            + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
            ' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
            ' INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
            INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id  
            LEFT JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id	
            LEFT JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
            WHERE Modules.Module_Type = 4 AND Live_Session_To_Entity_Mappings.Entity_Id is null
            AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
            and Attendance_Status = ''present''
            group by Module_Audiences.Module_Id, Module_Audiences.User_Id
        ) as tmp
        group by user_id
    ');              


insert into #tblTimeSpentQueries
(header, column_name, query)
values( @virtualIltTimeSpentAlias, 'Time_Spent_ILT_Virtual', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
           select
			CASE WHEN ((MOOC_Partners.Partner_Id = 50005 AND ISJSON(MOOC_Partners.Meta_Data) = 1 AND CAST(JSON_VALUE(MOOC_Partners.Meta_Data,''$.isBasicGmeet'') as bit) = 1)
			    OR (MOOC_Partners.Partner_Id = ' + CAST(@msTeamsD AS NVARCHAR(10)) + ' AND Attendance_Sync_Type = ' + CAST(@manualAttSyncType AS NVARCHAR(10)) + '))
					THEN cast(SUM(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)) as decimal(18,2))
				ELSE
				CAST(JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'') AS DECIMAL(18,2))
				END AS timeSpent,
                Module_Audiences.User_Id
            FROM Module_Audiences '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
		' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
            ' INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
            INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id  
			INNER JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id	
			INNER JOIN Live_Session_To_Entity_Module_Audiences ON Live_Session_To_Entity_Module_Audiences.Entity_Id = Batch_Sessions.Module_SessionRecord_Id AND Module_Audiences.User_Id = Live_Session_To_Entity_Module_Audiences.User_Id
            INNER JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Live_Session_To_Entity_Module_Audiences.Entity_Id
			INNER JOIN MOOC_Partners ON MOOC_Partners.Partner_Id = Live_Session_To_Entity_Mappings.Live_Session_Provider_Type
			WHERE Modules.Module_Type = 4 AND Batch_Status = 3
            AND Module_Audiences.Audience_Metadata IS NOT NULL and Module_Audiences.Audience_Metadata <> ''''
            and Attendance_Status = ''present''
			GROUP BY MOOC_Partners.Meta_Data , MOOC_Partners.Partner_Id,Live_Session_To_Entity_Module_Audiences.Audience_Metadata,Module_Audiences.User_Id, Batch_Sessions.Attendance_Sync_Type

        ) as tmp
        group by user_id
    ');

insert into #tblTimeSpentQueries
(header, column_name, query)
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
		group by user_id
');

insert into #tblTimeSpentQueries
(header, column_name, query)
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
insert into #tblTimeSpentQueries
(header, column_name, query)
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
	+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+'
	' + IIF(isnull(@isReport, 0) = 0, 'INNER JOIN #tblPaginatedList ON #tblPaginatedList.User_Id = Module_Audiences.User_Id', '') +
        ' inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
        where Modules.Module_Type=3 -- MOOC
        AND COALESCE(Module_Audiences.Completed_On, Module_Audiences.Updated_On) >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        AND COALESCE(Module_Audiences.Completed_On, Module_Audiences.Updated_On) <= ''' + cast(@toTimePeriod as varchar(100)) + '''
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

---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetModuleActivityAnalytics]
(
    @moduleId INT
)
AS

BEGIN

    -- DROP TABLE IF EXISTS #tblActivityScore
    -- DROP TABLE IF EXISTS #tblActityGroup
    -- DROP TABLE IF EXISTS #tblFilterActivityGroup
	DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

    DECLARE @Query AS NVARCHAR(MAX)
    DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
    DECLARE @includeScoreColumn AS BIT
	DECLARE @includeResultColumn AS BIT

    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
    + columnName
    FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    CREATE TABLE #tblActivityScore
	(
		User_Id INT,
		Activity_Id INT,
		Activity_Score NVARCHAR(50),
		Activity_Result NVARCHAR(50)
	)

    CREATE TABLE #tblActityGroup
	(
		User_Id int,
		Activity_Id INT,
		groupId nvarchar(50),
		languageCode nvarchar(50),
		status nvarchar(50),
		priority int,
		completedOn datetime
	)

	CREATE TABLE #tblFilterActivityGroup
	(
		User_Id int,
		groupId nvarchar(50),
		activityStatus nvarchar(50),
		Activity_Id INT,
		languageCode nvarchar(50)

	)

    INSERT INTO #tblActivityScore
		SELECT Module_Audiences.User_Id,
		Module_Activities_Mapping.Activity_Id,
		CASE WHEN Activity_Score > 0 THEN Activity_Score ELSE 0 END,
		IIF(Activity_Type_ID = 2,null,Activity_Result) from Module_Audiences join Module_Activities_Mapping 
		on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
		join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
		join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and Module_Audiences.User_Id = Learner_Activity_Completion.User_Id
		where (Activity_Score is not null or Activity_Result is not null) and Module_Audiences.Module_ID = @moduleId

    IF(select count(Activity_Result) from #tblActivityScore) > 0
	BEGIN
		set @includeResultColumn = 1
	END

	IF(select count(Activity_Score) from #tblActivityScore) > 0
	BEGIN
		set @includeScoreColumn = 1
	END

	DECLARE @totalTimeSpent As nvarchar(max) 
	DECLARE @isNewTimeSpentReportEnabled BIT
	SET @isNewTimeSpentReportEnabled = (SELECT 
										CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'),0) AS BIT) 
									FROM Application_Settings 
									where Setting_Id= 44)
	
	IF @isNewTimeSpentReportEnabled = 1
	BEGIN
		SET @totalTimeSpent = '
			SUM(
				CASE 
					WHEN lac.Is_Complete = 1 AND Learner_Activity_Analytics.start_time > lac.Completed_On THEN 0
					ELSE ISNULL(Learner_Activity_Analytics.Time_Spent, 0) * 60.0
        		END
			)';
	END
	ELSE
	BEGIN
		SET @totalTimeSpent = 'sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time))'
	END
    
    INSERT INTO #tblActityGroup
		SELECT ma.User_Id, mam.Activity_Id,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId') as groupId,
		CASE 
			WHEN lac.User_Id IS NOT NULL THEN JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage')
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage')
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN NULL 
		end as languageCode,
		CASE 
			WHEN lac.User_Id IS NOT NULL THEN 'Completed'
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 'In-Progress'
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN 'Not Started' 
		end as status,
		CASE
			WHEN lac.User_Id IS NOT NULL THEN 1
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 2
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN 3 
		end as priority,
		lac.Completed_On as completedOn
		from Module_Audiences ma
		JOIN Module_Activities_Mapping mam on ma.Module_ID = mam.Module_ID
		LEFT JOIN Learner_Activity_Completion lac on mam.Activity_ID = lac.Activity_Id and ma.User_Id = lac.User_Id
		LEFT JOIN Learner_Activity_Analytics laa on mam.Activity_ID = laa.Activity_Id and ma.User_Id = laa.User_Id
		AND lac.User_Id IS NULL
		WHERE ma.Module_ID = @moduleId
		order by ma.User_Id

	INSERT INTO #tblFilterActivityGroup
		SELECT User_Id,groupId,
	    (
		select top 1 status from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		) 
		as activityStatus,
		(
		select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority,completedOn
		)
		AS Activity_Id,
		(
		select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority,completedOn
		)AS languageCode
		FROM #tblActityGroup ta
		GROUP BY User_Id, groupId

    SET @Query = N'
        WITH cteAllowedDurationForActivity AS(
            SELECT Activity_Id,allowedDuration
            FROM Activities
            CROSS APPLY OPENJSON(Activity_Meta_Information, '+ '''$''' +') 
            WITH (allowedDuration int ' + '''$.allowedDuration'''+')
            WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''''
		)
        select 
        Display_Name as [userFullName],
        User_Name as [userName],
        Users.User_Id as [userId],
        Activity_Name as [activityName],
		(CASE WHEN Users.User_Status = 1 THEN ''Active'' WHEN Users.User_Status = 2 THEN ''Inactive'' when Users.User_Status = 3 THEN ''Locked'' ELSE ''Active'' END) as [userStatus],
        Activity_Type_ID as [activityType],
        activityStatus as [quizCompletionStatus],
        Module_Activities_Mapping.Activity_Id,
         (
            select MIN(Start_Time)
            from Learner_Activity_Analytics 
            where Learner_Activity_Analytics.Activity_Id = Learner_Activity_Completion.Activity_Id and Learner_Activity_Analytics.User_Id = Learner_Activity_Completion.User_Id 
        ) as [startedon],
        Learner_Activity_Completion.Completed_On as [completedon],
        Learner_Activity_Completion.Is_Complete as [iscomplete],
        cast(Estimated_Duration / 60.0 as decimal(18,2)) as [activityDuration],
        (select cast(
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' > 0 and ' + CAST(@isNewTimeSpentReportEnabled AS NVARCHAR) + ' = 0 and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration * 60.0 from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        )
                    ) / 60.0
            when ' + @totalTimeSpent + ' > 0 and ' + CAST(@isNewTimeSpentReportEnabled AS NVARCHAR) + ' = 0
                then dbo.MinOfTwo(
                    ' + @totalTimeSpent + ', 
                    (2 * Estimated_Duration)
                ) / 60.0
			when ' + @totalTimeSpent + ' > 0 and ' + CAST(@isNewTimeSpentReportEnabled AS NVARCHAR) + ' = 1
				then ' + @totalTimeSpent + ' / 60.0 
            else
                null
            end
            as decimal(18,2)) from Learner_Activity_Analytics
			' + IIF(@isNewTimeSpentReportEnabled = 1, 'left join Learner_Activity_Completion lac on lac.Activity_Id =  Module_Activities_Mapping.Activity_Id and lac.User_Id = Module_Audiences.User_Id', '') + '
			WHERE Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
            AND  Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id)  
        as timeSpent,
        #tblFilterActivityGroup.languageCode as languageCode,
        ' + IIF(@includeScoreColumn = 1 ,'#tblActivityScore.Activity_Score as score,','') + '
        ' + IIF(@includeResultColumn = 1,'#tblActivityScore.Activity_Result as result,','') + '
        ' + @UdfSummaryColumnName + '
        from Module_Audiences 
        join Users on Module_Audiences.User_Id = Users.User_Id
        join Module_Activities_Mapping on Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
        join #tblFilterActivityGroup on #tblFilterActivityGroup.User_Id = Module_Audiences.User_Id and #tblFilterActivityGroup.Activity_Id = Module_Activities_Mapping.Activity_Id
        join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
        left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and  Learner_Activity_Completion.User_Id = Users.User_Id
        left join #tblActivityScore on #tblActivityScore.Activity_ID = Module_Activities_Mapping.Activity_ID and #tblActivityScore.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max)) + ' order by '+IIF('true'=@ColumnEncrytpionEnabled,'',' [UserFullName], ')+' [activityName]'

    EXEC(@Query)

END

GO
---- End of Script 4


CREATE OR ALTER PROCEDURE [dbo].[GetVideoAnalyticsDetails]
	@activityId INT,
	@offset INT,
	@fetchCount INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@activityStatus NVARCHAR(300),
	@timezoneOffsetInMins INT,
	@isReport BIT
AS

BEGIN

--drop table if exists #tblQuestionUserResponses        
--drop table if exists #tblResponseDetails                
--drop table if exists #tblBaseQuestionIds 
--drop table if exists #tblQuestionIds        
--drop table if exists #tblQuestionResponseUserIds        
--drop table if exists #tblInterActiveQuestionDetails
--drop table if exists #tblUserQuestionAnalytics
--drop table if exists #tblActivities
--drop table if exists #tblModuleUsers
--drop table if exists #tblActivityViewDetail
--drop table if exists #tblActivityCompletionDetail
--drop table if exists #tblUserQuestionAttemptAnalytics

DECLARE @interActiveQuestionsAvailable BIT
DECLARE @QuestionColumnHeaders NVARCHAR(MAX)
DECLARE @QuestionTableColumns NVARCHAR(MAX)
DECLARE @Query NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

CREATE TABLE #tblActivities
(
    Activity_Id INT,
    language varchar(10)
)

CREATE TABLE #tblModuleUsers
(
    User_Id INT
)

CREATE TABLE #tblActivityViewDetail
(
    Activity_Id INT,
    User_Id INT,
    No_Of_Views INT,
    Last_Viewed_Date DATETIME,
    Duration DECIMAL(18,2),
	Completed_On DATETIME
)

CREATE TABLE #tblActivityCompletionDetail
(
    Activity_Id INT,
    User_Id INT,
    Completed_On DATETIME
)

declare @groupId varchar(max) = (select JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping where Activity_Id = @activityId and Mapping_Meta_Data is not null and Mapping_Meta_Data <> '' and ISJSON(Mapping_Meta_Data) > 0)
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

DECLARE @columnEncryptionEnabled BIT = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') from Application_Settings WHERE Setting_Id = 41);

DECLARE @Activity_Est_Time INT
SELECT @Activity_Est_Time = MAX(Estimated_Duration) FROM Activities WHERE Activity_Id = @activityId

DECLARE @isNewTimeSpentReportEnabled BIT
SET @isNewTimeSpentReportEnabled = (SELECT 
										CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'),0) AS BIT) 
									FROM Application_Settings 
									where Setting_Id= 44)

insert into #tblActivities(Activity_Id,language)
select 
Activity_Id as activityId,
JSON_VALUE(Mapping_Meta_Data,'$.contentLanguage') as contentLanguage 
from Module_Activities_Mapping 
where 
JSON_VALUE(Mapping_Meta_Data,'$.groupId') = @groupId 
or Activity_Id = @activityId

select Question_Id, 
dbo.StripHTML(JSON_VALUE(REPLACE(REPLACE(REPLACE(Question_Definition,'\',''),'"{','{'),'}"','}'),'$.questionObject.question.itemText')) as Question_Text,
ROW_NUMBER() OVER(PARTITION BY Question_Context_Id ORDER BY QUESTION_ID,Question_Context_Id) Sl_No 
into #tblBaseQuestionIds 
from Question_Collection 
where 
Question_Context_Id = @activityId
and Question_Context_Type = 1 
and Question_Definition is not null and Question_Definition <> '' and ISJSON(Question_Definition) > 0


select Question_Id, 
Activity_Id,
dbo.StripHTML(JSON_VALUE(REPLACE(REPLACE(REPLACE(Question_Definition,'\',''),'"{','{'),'}"','}'),'$.questionObject.question.itemText')) as Question_Text,
ROW_NUMBER() OVER(PARTITION BY Question_Context_Id ORDER BY QUESTION_ID,Question_Context_Id) Sl_No 
into #tblQuestionIds 
from Question_Collection 
inner join #tblActivities on #tblActivities.Activity_Id = Question_Collection.Question_Context_Id
where 
Question_Context_Type = 1 
and Question_Definition is not null 
and Question_Definition <> '' and ISJSON(Question_Definition) > 0

UPDATE 
    #tblQuestionIds
SET 
    #tblQuestionIds.Question_Text = #tblBaseQuestionIds.Question_Text
FROM 
    #tblBaseQuestionIds
    INNER JOIN #tblQuestionIds ON #tblBaseQuestionIds.Sl_No = #tblQuestionIds.Sl_No


IF EXISTS (select 1 from #tblQuestionIds)
BEGIN
		SET @interActiveQuestionsAvailable = 1

		SELECT @QuestionColumnHeaders= ISNULL(@QuestionColumnHeaders + ',','') 
			   + questionText
		FROM (SELECT QUOTENAME(CONCAT(SL_No,'. ',SUBSTRING(Question_Text,1,118),' ...')) as questionText FROM #tblBaseQuestionIds) AS columnNames

		SELECT @QuestionTableColumns= ISNULL(@QuestionTableColumns + ', ','') 
			+ columnName 
		FROM (SELECT QUOTENAME(CONCAT(SL_No,'. ',SUBSTRING(Question_Text,1,118),' ...')) + ' INT' as columnName FROM #tblBaseQuestionIds) AS columnNames

		CREATE TABLE #tblUserQuestionAttemptAnalytics
		(
			Activity_Id INT,
			User_Id INT
		)

		SET @Query = 'ALTER TABLE #tblUserQuestionAttemptAnalytics ADD ' + @QuestionTableColumns

		EXEC(@Query)

		SELECT 
		QUESTION_ID,
		USER_ID,
		USER_RESPONSE,
		UPDATED_ON,
		B.answer,
		B.isCorrect,
		B.isRewatched,
		ROW_NUMBER() OVER(PARTITION BY QUESTION_ID,USER_ID ORDER BY QUESTION_ID,USER_ID) ROW_NUM 
		INTO #tblQuestionUserResponses
		FROM Question_User_Responses A 
		OUTER APPLY OPENJSON(A.USER_RESPONSE_METADATA)
		with
		(
   			answer nvarchar(max) '$.answer',
   			isCorrect BIT '$.isCorrect',
   			isRewatched BIT '$.isRewatched'
		) B
		where User_Response_MetaData is not null and User_Response_MetaData != '' and ISJSON(User_Response_MetaData) > 0
 		and Question_Id IN
		(
   			select Question_Id from #tblQuestionIds --Question_Collection where Question_Context_Id = @activityId
		)
		OPTION (MAXDOP 1)

		select distinct USER_ID into #tblQuestionResponseUserIds from #tblQuestionUserResponses

		select * into #tblResponseDetails from #tblQuestionResponseUserIds 
		cross apply(select * from #tblQuestionIds) AQ

		select 
		#tblResponseDetails.Question_Id,
		CONCAT(SL_No,'. ',SUBSTRING(#tblResponseDetails.Question_Text,1,118),' ...') as Question_Text,
		#tblResponseDetails.Activity_Id,
		#tblResponseDetails.User_Id,
		USER_RESPONSE,
		UPDATED_ON,
		case when #tblQuestionUserResponses.Question_Id is null then 0 else COUNT(*) end as NoOfAttempts,
		min(CASE WHEN isCorrect=1 and ROW_NUM = 1 THEN 1 ELSE 0 END) IsCorrectedInFirstAttempts,
		case when #tblQuestionUserResponses.Question_Id is null then 0 else min(CASE WHEN isCorrect=1 and ROW_NUM = 1 THEN 0 ELSE 1 END) end as CorrectedInRepeatedAttempts,
		MAX(CASE WHEN isCorrect=1 THEN ROW_NUM ELSE 0 END) CorrectAttempts,
		case when #tblQuestionUserResponses.Question_Id is null then 1 else 0 end as NotAttempted 
		into #tblInterActiveQuestionDetails
		from #tblResponseDetails 
		left outer join #tblQuestionUserResponses on #tblQuestionUserResponses.Question_Id = #tblResponseDetails.Question_Id and #tblQuestionUserResponses.User_Id = #tblResponseDetails.User_Id
		GROUP BY #tblResponseDetails.QUESTION_ID,#tblResponseDetails.Question_Text,#tblResponseDetails.Activity_Id,
		#tblResponseDetails.User_Id,USER_RESPONSE,#tblQuestionUserResponses.UPDATED_ON,
		#tblQuestionUserResponses.Question_Id,SL_No
		order by #tblResponseDetails.User_Id

		select 
		User_Id,
		Activity_Id,
		sum(IsCorrectedInFirstAttempts) as CorrectInFirstAttempt,
		sum(CorrectedInRepeatedAttempts) as CorrectInRepeatedAttempt,
		sum(NotAttempted) as NotAttempted
		into #tblUserQuestionAnalytics
		from #tblInterActiveQuestionDetails group by User_Id,Activity_Id

		SET @Query = N'
		SELECT Activity_Id,User_Id, ' + @QuestionColumnHeaders + '
		FROM  
		(
		  SELECT Activity_Id,User_Id,NoOfAttempts,Question_Text
		  FROM #tblInterActiveQuestionDetails
		) AS SourceTable  
		PIVOT  
		(  
		  MAX(NoOfAttempts)  
		  FOR Question_Text IN (' + @QuestionColumnHeaders + ')  
		) AS PivotTable;
		'

		insert into #tblUserQuestionAttemptAnalytics EXEC(@Query)

END

insert into #tblModuleUsers
select
User_Id
from
Module_Activities_Mapping
inner join Module_Audiences on Module_Activities_Mapping.Module_Id =  Module_Audiences.Module_Id
where
Activity_Id = @activityId

insert into #tblActivityViewDetail
	select 
		laa.Activity_Id,
		laa.User_Id,
		COUNT(1),
		MAX(Start_Time),
		CAST(
           CASE 
		   		WHEN @isNewTimeSpentReportEnabled = 1 THEN 
					SUM(
						CASE 
							WHEN lac.Is_Complete = 1 AND laa.start_time > lac.Completed_On THEN 0
							ELSE ISNULL(laa.Time_Spent, 0) * 60.0
						END
                	)
				ELSE 
					dbo.MinOfTwo((2 * @Activity_Est_Time), SUM(DATEDIFF(second,Start_Time,End_Time))) 
				END
			   / 60.0 AS DECIMAL(18,2)
        ),
		null
	from Learner_Activity_Analytics laa
		left join Learner_Activity_Completion lac on lac.Activity_Id = laa.Activity_Id and lac.User_Id = laa.User_Id
		inner join #tblActivities on laa.Activity_Id = #tblActivities.Activity_Id
	where laa.meta_data <> '' AND ISJSON(laa.Meta_Data) > 0
	group by laa.Activity_Id,laa.User_Id

insert into #tblActivityCompletionDetail
select
Learner_Activity_Completion.Activity_Id,
User_Id,
MAX(Completed_On)
from
Learner_Activity_Completion
inner join #tblActivities on Learner_Activity_Completion.Activity_Id = #tblActivities.Activity_Id
group by
Learner_Activity_Completion.Activity_Id,User_Id


UPDATE 
    #tblActivityViewDetail
SET 
    #tblActivityViewDetail.Completed_On = #tblActivityCompletionDetail.Completed_On
FROM 
    #tblActivityViewDetail
    INNER JOIN #tblActivityCompletionDetail ON #tblActivityViewDetail.Activity_Id = #tblActivityCompletionDetail.Activity_Id and #tblActivityViewDetail.User_Id = #tblActivityCompletionDetail.User_Id

set @activityStatus =  case 
when @activityStatus = 'completed' then 'Completed'
when @activityStatus = 'started' then 'In Progress'
when @activityStatus = 'notStarted' then 'Not Started'
end

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @Query = N'select 
' + IIF(@isReport = 0,'#tblModuleUsers.User_Id as Id,','') + '
' + IIF(@isReport = 0,'COUNT(1) OVER() as TotalCount,','') + '
Users.User_Name as UserId,
Users.Display_Name as UserName,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as UserStatus,
Users.Email as Email,
Language_Name as Language,
case 
when #tblActivityViewDetail.Activity_Id is not null and #tblActivityViewDetail.Completed_On is not null then ''Completed''
when #tblActivityViewDetail.Activity_Id is not null then ''In Progress''
else ''Not Started''
end as ActivityStatus,
' + IIF(@isReport = 0,'#tblActivities.Activity_Id as ActivityId,','') + '
CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as CompletedOn,
No_Of_Views as NoOfViews,
CAST(SWITCHOFFSET(Last_Viewed_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as LastViewedDate,
' + IIF(@isReport = 0,'Duration as Duration,','Duration as DurationInSeconds,') + '
' + + IIF(@interActiveQuestionsAvailable = 1 ,'CorrectInFirstAttempt,CorrectInRepeatedAttempt,NotAttempted,' + @QuestionColumnHeaders + ',','') + '
' + @ColumnName +'
from 
#tblModuleUsers
left join #tblActivityViewDetail on #tblModuleUsers.User_Id = #tblActivityViewDetail.User_Id
' + + IIF(@interActiveQuestionsAvailable = 1 ,'left join #tblUserQuestionAnalytics on #tblActivityViewDetail.User_Id = #tblUserQuestionAnalytics.User_Id and #tblActivityViewDetail.Activity_Id = #tblUserQuestionAnalytics.Activity_Id','') + '
' + + IIF(@interActiveQuestionsAvailable = 1 ,'left join #tblUserQuestionAttemptAnalytics on #tblActivityViewDetail.User_Id = #tblUserQuestionAttemptAnalytics.User_Id and #tblActivityViewDetail.Activity_Id = #tblUserQuestionAttemptAnalytics.Activity_Id','') + '
left join #tblActivities on #tblActivityViewDetail.Activity_Id = #tblActivities.Activity_Id 
left join Constants_Language on #tblActivities.language = Constants_Language.Disprz_Language_Code
left join Users on #tblModuleUsers.User_Id = Users.User_Id
left join UDF_Summary on #tblModuleUsers.User_Id = UDF_Summary.User_Id
' + + IIF(@activityStatus = 'Completed' ,'where #tblActivityViewDetail.Activity_Id is not null and #tblActivityViewDetail.Completed_On is not null','') + '
' + + IIF(@activityStatus = 'In Progress' ,'where #tblActivityViewDetail.Activity_Id is not null and #tblActivityViewDetail.Completed_On is null','') + '
' + + IIF(@activityStatus = 'Not Started' ,'where #tblActivityViewDetail.Activity_Id is null ','') + '
' + +IIF(ISNULL(@columnEncryptionEnabled,0) = 1,'order by #tblActivityViewDetail.Completed_On' + ' ','order by [' + ISNULL(NULLIF (@orderBy, ''), 'UserName') + '] ' ) + 
+ ISNULL(@orderByType, 'Asc') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'

EXEC (@Query)

END

GO
---- End of Script 5


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]
 @ModuleId INT,
 @UserId INT = NULL
AS  
BEGIN

	/**
	this procedure recomputes:
	- Learner_Module_Summary table - Completed_Activities count
	- Module_Audiences table - Percentage_Completion column using activity counts - completed / total
	- Module_Audiences table - Is_Complete column using mandatory activity counts - mandatory-completed / mandatory-total
	- Module_Audiences table - Cumulative_Time_Spent column using individual activity-level times spent
	- Module_Audiences table - Completed_on column using the info on recent activity completion date
	- E-Signature - Update the learner timestamp and check for it to complete the module if mapped
	For all users in a module
	*/
	
  DECLARE @Module_Type INT;
  SELECT  @Module_Type = Module_Type FROM Modules WHERE Module_ID = @ModuleId;

  DECLARE @Module_Status INT;
  SELECT  @Module_Status = Module_State FROM Modules WHERE Module_ID = @ModuleId;

  DECLARE @totalTimeSpent As nvarchar(max) 
  DECLARE @isNewTimeSpentReportEnabled BIT
  SET @isNewTimeSpentReportEnabled = (SELECT 
                                    CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'),0) AS BIT) 
                                FROM Application_Settings 
                                where Setting_Id= 44)

  IF(@Module_Type = 4)
  BEGIN
		UPDATE Module_Audiences SET Last_Accessed_On = GETUTCDATE() 
		WHERE Module_ID = @ModuleId AND User_Id = @UserId;
		RETURN;
  END

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT 
  SET @TotalActivitiesCount = 0;
  SELECT @TotalActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds

  DECLARE @MandatoryActivitiesCount INT;
  SELECT  @MandatoryActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds WHERE Is_Mandatory = 1 

  IF(@TotalActivitiesCount > 0)
  BEGIN
	  
	-- Prepare this data set for user completion on activities in the module 
	-- for updating analytics tables
	DECLARE @UserActivitiesCompletionMetrics TABLE (
		User_ID INT,
		Accessed_Activities_Count INT,
		Accessed_Mandatory_Activities_Count INT,
		Activities_Total_Time_Spent_Mins INT,
		Recent_Activity_Completed_On DATETIME NULL,
		Completed_Activities_Count INT,
		Completed_Mandatory_Activities_Count INT,
		Started_On DATETIME,
		Last_Accessed_On DATETIME,
		ESignatureRequired Bit,
		AuditLogId Uniqueidentifier,
		ESignedOn DATETIME
	)
	INSERT INTO @UserActivitiesCompletionMetrics
	SELECT DISTINCT MA.User_ID,
		   ISNULL(ACT_ACCESS_DATA.Accessed_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_MANDANT_DATA.Accessed_Mandatory_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_DATA.Activities_Total_Time_Spent_Mins, 0),
		   ACT_COMP_MANDANT_DATA.Recent_Activity_Completed_On,
		   ISNULL(ACT_COMP_DATA.Completed_Activities_Count, 0),
		   ISNULL(ACT_COMP_MANDANT_DATA.Completed_Mandatory_Activities_Count, 0),
		   ACT_ACCESS_DATA.Started_On,
		   ACT_ACCESS_DATA.Last_Accessed_On,
		   ACT_E_SIGNATURE.ESignatureRequired,
		   ACT_E_SIGNATURE.AuditLogId,
		   ACT_E_SIGNATURE.SignedOn
	FROM   Module_Audiences MA
	LEFT OUTER JOIN (
		  SELECT COMP.User_Id, 
					COUNT(DISTINCT IDS.groupId) AS Completed_Activities_Count
	 	  FROM Learner_Activity_Completion COMP
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	 	  WHERE COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	 	  GROUP BY COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	 	  SELECT COMP.User_Id, 
		  		 MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				 COUNT(Distinct IDS.groupId) AS Completed_Mandatory_Activities_Count				 	  
	 	  FROM Learner_Activity_Completion COMP
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	 	  WHERE COMP.Is_Complete = 1 AND IDS.Is_Mandatory = 1
		  AND (@UserId IS NULL OR COMP.User_Id = @UserId)
	 	  GROUP BY COMP.User_Id
	) ACT_COMP_MANDANT_DATA ON MA.User_Id = ACT_COMP_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
	 	  SELECT ANALS.User_Id, 
				 COUNT(Distinct IDS.groupId) AS Accessed_Mandatory_Activities_Count				 	  
	 	  FROM Learner_Activity_Analytics ANALS
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = ANALS.Activity_Id
	 	  WHERE IDS.Is_Mandatory = 1
		  AND (@UserId IS NULL OR ANALS.User_Id = @UserId)
	 	  GROUP BY ANALS.User_Id
	) ACT_ACCESS_MANDANT_DATA ON MA.User_Id = ACT_ACCESS_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
			SELECT 
				ANALS.User_Id,
				COUNT(DISTINCT IDS.groupId) AS Accessed_Activities_Count,
				CASE 
					WHEN @isNewTimeSpentReportEnabled = 1 THEN 
						CAST(
							CASE
								WHEN ROUND(SUM(ANALS.timeDiff), 0) = 0 THEN 1
								ELSE SUM(ANALS.timeDiff)
							END 
							AS decimal(18,2)
						) / 60.0
					ELSE 
						CASE 
							WHEN SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60 = 0 THEN 1
							ELSE SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60
						END
				END AS Activities_Total_Time_Spent_Mins,
				MIN(ANALS.Started_On) AS Started_On,
				MAX(ANALS.Last_Accessed_On) AS Last_Accessed_On
			FROM @tblModuleActivityIds IDS  
			JOIN (
				SELECT 
					ANALS.User_Id,
					ANALS.Activity_Id,
					CASE 
						WHEN @isNewTimeSpentReportEnabled = 1 THEN 
								SUM( 
										CASE 
											WHEN COMP.Is_Complete = 1 AND ANALS.start_time > COMP.Completed_On THEN 0
											ELSE ISNULL(ANALS.Time_Spent, 0) * 60.0
										END
									)
						ELSE
							SUM(
								CASE 
									WHEN COMP.Is_Complete = 1 AND ANALS.Start_Time > COMP.Completed_On THEN 0
									ELSE DATEDIFF(SECOND, ANALS.Start_Time, ANALS.End_Time)
								END
								) 
						END AS timeDiff,
					MIN(Start_Time) as Started_On,
					MAX(Start_Time) as Last_Accessed_On
				FROM Learner_Activity_Analytics ANALS
				INNER JOIN Activities A on A.Activity_ID = ANALS.Activity_Id
				LEFT JOIN Learner_Activity_Completion COMP ON 
					COMP.Activity_Id = ANALS.Activity_Id AND 
					COMP.User_Id = ANALS.User_Id
				WHERE (@UserId IS NULL OR ANALS.User_Id = @UserId)
				GROUP BY ANALS.User_Id, ANALS.Activity_Id
			) ANALS ON IDS.Activity_Id = ANALS.Activity_Id
			LEFT JOIN Quiz_Participants QP ON QP.Quiz_ID = ANALS.Activity_Id AND QP.Participant_User_Id = ANALS.User_Id
			GROUP BY ANALS.User_Id
	) ACT_ACCESS_DATA ON MA.User_Id = ACT_ACCESS_DATA.User_Id
	LEFT OUTER JOIN (
	 	  SELECT
			EL.Learner_Id AS UserId,
			CASE WHEN EL.Learner_TimeStamp is  null
			THEN CAST(1 AS BIT) 
			ELSE CAST(0 AS BIT) 
			END AS 
			ESignatureRequired,
			EL.ID AS AuditLogId ,
			EL.Learner_TimeStamp as SignedOn
			FROM 
			   E_Signature_Entity_Mappings EM
			  JOIN E_Signature_Audit_Logs EL on EL.E_Signature_Mapping_Id = EM.ID AND El.Signature_Id = EM.Signature_Id
			  JOIN Modules M on EM.Entity_Id = M.Module_ID AND EM.Entity_Type = @Module_Type AND M.Module_Type = @Module_Type
			  WHERE EM.Entity_Id = @ModuleId  AND @Module_Type = 1  
	) ACT_E_SIGNATURE ON MA.User_Id = ACT_E_SIGNATURE.UserId
	WHERE  MA.Module_ID = @ModuleId
	AND    (@UserId IS NULL OR MA.User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary
	SET    Learner_Module_Summary.Completed_Activities = ACT.Completed_Activities_Count,
           Updated_On = GETUTCDATE()
	FROM   Learner_Module_Summary
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Learner_Module_Summary.User_Id
	WHERE Learner_Module_Summary.Module_Id = @ModuleId
	AND   (@UserId IS NULL OR Learner_Module_Summary.User_Id = @UserId);


	-- IF ANY reopend occurs in any activity(quiz) we are clearing the e-signature 
	UPDATE  EA SET Learner_TimeStamp = NUll
	FROM E_Signature_Audit_Logs EA 
	JOIN @UserActivitiesCompletionMetrics ACT on ACT.User_ID = EA.Learner_Id AND EA.ID = ACT.AuditLogId
	WHERE NOT (@MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count)
	AND (@Module_Status = 2 OR @Module_Status = 4) -- 2 is Published and 4 is Re-Published 

	-- Update all MOdule_Audience Records
	-- Use @UserActivitiesCompletionMetrics to update Module_Audiences records
	UPDATE Module_Audiences
	SET Module_Audiences.Completion_Percentage = (
				CASE WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count
						THEN 100
					WHEN ACT.Completed_Mandatory_Activities_Count > 0 
						THEN 100 * (CAST (ACT.Completed_Mandatory_Activities_Count AS decimal(18,2)) / @MandatoryActivitiesCount)
					WHEN ACT.Accessed_Mandatory_Activities_Count > 0 
						THEN -- Each accessed activity gets 50% completion
							50 * (CAST (ACT.Accessed_Mandatory_Activities_Count AS decimal(18,2)) / @MandatoryActivitiesCount)
					ELSE 0
				END
	  	   ),
       	   Module_Audiences.Is_Complete = (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count 
							AND ISNULL(ACT.ESignatureRequired , 0) != 1
							THEN 1 ELSE 0
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN 1 ELSE 0
						END
				END
	  	   ),
		   Module_Audiences.Cumulative_Time_Spent = ACT.Activities_Total_Time_Spent_Mins,
		   Module_Audiences.Started_On = ACT.Started_On,
		   Module_Audiences.Last_Accessed_On =  ACT.Last_Accessed_On,
		   Module_Audiences.Completed_On = 
		   (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count 
							AND ISNULL(ACT.ESignatureRequired , 0) != 1
							THEN	 
								COALESCE(ACT.ESignedOn , ACT.Recent_Activity_Completed_On) 
							ELSE NULL
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
				END
	  	   ),
		  Module_Audiences.Audience_Metadata = (  
		  		CASE 
					WHEN (@MandatoryActivitiesCount > 0 AND @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count) 
							OR @TotalActivitiesCount <= ACT.Completed_Activities_Count
					THEN 
						CASE 
							WHEN Audience_Metadata IS NOT NULL AND CAST(JSON_VALUE(Audience_metadata, '$.isTrainerCompletion') AS BIT) = 1
								THEN Audience_Metadata
							ELSE 
								JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
						END
					ELSE 
						CASE 
							WHEN (@MandatoryActivitiesCount > ACT.Completed_Mandatory_Activities_Count 
									OR @TotalActivitiesCount > ACT.Completed_Activities_Count) 
								THEN 
									JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
							ELSE
								Audience_Metadata
						END
				END
		  ),
		  Module_Audiences.Average_Score = tbl.Score,
		  Module_Audiences.Pass_Percentage = tbl.PassPercentage,
	  	  Updated_On = GETUTCDATE()
	FROM   Module_Audiences
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Module_Audiences.User_Id
	LEFT JOIN 
	        (
		        SELECT
		        @ModuleId as moduleId,
		        lac.User_Id as userId,
		        AVG(Activity_Score) as Score,
		        CASE WHEN COUNT(Activity_Result) > 0 
			        THEN CAST(COUNT(case when Activity_Result = 'Pass' then 1 else null end) / CAST(COUNT(Activity_Result) as decimal(18,2)) * 100 as INT)
			        ELSE NULL
		        END as PassPercentage 
		        FROM Learner_Activity_Completion lac
		        JOIN Module_Activities_Mapping mam on lac.Activity_Id = mam.Activity_ID
		        WHERE mam.Module_ID = @ModuleId
		        GROUP BY lac.User_Id,mam.Module_ID
	        ) as tbl on tbl.moduleId = Module_Audiences.Module_ID AND Module_Audiences.User_Id = tbl.userId
	WHERE  Module_Audiences.Module_Id = @ModuleId
	AND    (@UserId IS NULL OR Module_Audiences.User_Id = @UserId);

  END

  ELSE
  BEGIN

	-- Update all MOdule_Audience Records
	UPDATE Module_Audiences
	SET    Completion_Percentage = 0,
		   Is_Complete = 0,
		   Started_On = null,
		   Last_Accessed_On = null,
		   Completed_On = NULL,
		   Cumulative_Time_Spent = 0,
		   Updated_On = GETUTCDATE(),
		   Audience_Metadata = JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)),
		   Average_Score = NULL,
		   Pass_Percentage = NULL
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary 
	SET    Completed_Activities = 0
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

  END  

END  

GO
---- End of Script 6


/****** Object:  View [dbo].[FlashCard_Analytics_By_Card_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[FlashCard_Analytics_By_Card_View]
GO
/****** Object:  View [dbo].[FlashCard_Analytics_By_Card_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE VIEW [dbo].[FlashCard_Analytics_By_Card_View] AS      

SELECT  fp.Card_Number,
		fp.Card_Type,
		SUM(IIF(ISNULL(la.Time_Spent, 0) = 0, 0, 1)) Viewed_By_Count,
		SUM(ISNULL(la.Time_Spent, 0)) / IIF(SUM(IIF(la.Time_Spent = 0, 0, 1)) = 0, 1, SUM(IIF(la.Time_Spent = 0, 0, 1))) Avg_Time_Spent,
		CASE 
		WHEN fp.Card_Type = 'Question Card' THEN
			SUM(IIF(JSON_VALUE(qr.User_Response_MetaData, '$.isCorrect') = 'true', 1, 0))
		ELSE 
			null
		END as Correct_Answer_Count,
		fp.FlashCard_Activity_Id Activity_Id,
		fp.Attempts
FROM 
(
	SELECT  (ROW_NUMBER() OVER (PARTITION BY FlashCard_Activity_Id ORDER BY Page_Sequence)) Card_Number,
		FlashCard_Activity_Id,
		CASE
		WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, '$.isQuizTemplate') = 'true' THEN
			'Question Card'
		ELSE 
			'Flash Card'
		END as Card_Type,
		CASE
		WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, '$.isQuizTemplate') = 'true' THEN
			ISNULL(JSON_VALUE(Page_MetaData, '$.questionConfig.reattemptCount'), 0) + 1
		ELSE
			null
		END as Attempts,
		Page_MetaData
	FROM FlashCard_Activity_Pages
) fp
LEFT JOIN (
	SELECT	[KEY] + 1 Card_Number, 
			SUM( 
				CASE 
					WHEN 
					 CAST(ISNULL(JSON_VALUE(s.Setting_value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'), 0) AS BIT) = 1
					 AND lac.Is_Complete = 1 AND la.start_time > lac.Completed_On THEN 0
					ELSE CAST(ISNULL(Value, 0) AS bigint)
				END
        	) as  Time_Spent,
			a.Activity_Id,
			la.User_Id
	FROM Learner_Activity_Analytics la
	INNER JOIN Activities a on a.Activity_Id = la.Activity_Id
	LEFT JOIN Learner_Activity_Completion lac on lac.Activity_Id = la.Activity_Id and lac.User_Id = la.User_Id
	CROSS APPLY
	OPENJSON(Meta_Data, '$')
	CROSS APPLY (
				SELECT TOP 1 Setting_value 
				FROM Application_Settings 
				WHERE Setting_Id = 44
			) AS s
	WHERE ISJSON(Meta_Data) = 1
	and a.Activity_Type_Id = 12
	GROUP BY [KEY], a.Activity_Id, la.User_Id
) la on la.Card_Number = fp.Card_Number and la.Activity_ID = fp.FlashCard_Activity_Id 
LEFT JOIN Question_Collection qc 
	on	qc.Question_Context_Id = la.Activity_ID 
	and qc.Question_Context_Type = 3
	and JSON_VALUE(IIF(fp.Page_MetaData <> '', fp.Page_MetaData, null), '$.questionId') = qc.Question_Id
LEFT JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id and qr.User_Id = la.User_Id
GROUP BY fp.FlashCard_Activity_Id, fp.Card_Number, fp.Card_Type, fp.Attempts


GO
---- End of Script 7


/****** Object:  View [dbo].[FlashCard_Analytics_By_User_Card_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[FlashCard_Analytics_By_User_Card_View]
GO
/****** Object:  View [dbo].[FlashCard_Analytics_By_User_Card_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE VIEW [dbo].[FlashCard_Analytics_By_User_Card_View] AS    

SELECT	la.S_No + 1 Card_Number,
		Display_Name User_Full_Name,
		la.Time_Spent,
		u.User_Id,
		la.Activity_Id,
		JSON_VALUE(qr.User_Response_MetaData, '$.score') Score,
		ISNULL(JSON_VALUE(qr.User_Response_MetaData, '$.pastAttemptsCount'), 0) + 1 Attempts,
		CASE
		WHEN ISJSON(fp.Page_MetaData) = 1  AND JSON_VALUE(fp.Page_MetaData, '$.isQuizTemplate') = 'true' THEN
			'Question Card'
		ELSE 
			'Flash Card'
		END Card_Type
FROM (
	SELECT (ROW_NUMBER() OVER (PARTITION BY FlashCard_Activity_Id ORDER BY Page_Sequence)) - 1 S_No, *
	FROM FlashCard_Activity_Pages
) fp
INNER JOIN (
	SELECT	[KEY] S_No, 
		SUM( 
				CASE 
					WHEN
					 CAST(ISNULL(JSON_VALUE(s.Setting_value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'), 0) AS BIT) = 1 
					 AND lac.Is_Complete = 1 AND la.start_time > lac.Completed_On THEN 0
					ELSE CAST(ISNULL(Value, 0) AS DECIMAL)
				END
        	) as  Time_Spent,
		a.Activity_Id,
		la.User_Id
	FROM Learner_Activity_Analytics la
	INNER JOIN Activities a on a.Activity_Id = la.Activity_Id
	LEFT JOIN Learner_Activity_Completion lac on lac.Activity_Id = la.Activity_Id and lac.User_Id = la.User_Id
	CROSS APPLY
	OPENJSON(Meta_Data, '$')
	CROSS APPLY (
				SELECT TOP 1 Setting_value 
				FROM Application_Settings 
				WHERE Setting_Id = 44
			) AS s
	WHERE ISJSON(Meta_Data) = 1
	and a.Activity_Type_Id = 12
	GROUP BY [KEY], a.Activity_Id, la.User_Id
) la on fp.FlashCard_Activity_Id = la.Activity_Id and fp.S_No = la.S_No
INNER JOIN Users u on u.User_Id = la.User_Id
LEFT JOIN Question_Collection qc 
	on	qc.Question_Context_Id = la.Activity_ID 
	and qc.Question_Context_Type = 3
	and JSON_VALUE(IIF(fp.Page_MetaData <> '', fp.Page_MetaData, null), '$.questionId') = qc.Question_Id
LEFT JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id and qr.User_Id = u.User_Id


GO
---- End of Script 8


CREATE OR ALTER VIEW [dbo].[FlashCard_Analytics_By_User_View] AS   

SELECT	Display_Name User_Full_Name,
		ts.Started_On,
		lc.completed_on Completed_On,
		CASE WHEN Total_Time_Spent IS NOT NULL AND Total_Time_Spent != '' 
			THEN CAST(Total_Time_Spent as bigint) ELSE CAST(0 AS bigint) END as Total_Time_Spent,
		CASE WHEN q.Score IS NOT NULL AND q.Score != '' 
			THEN CAST(q.Score as bigint) ELSE CAST(0 AS bigint) END as Score,
		a.Activity_Id,
		u.User_Id
FROM users u
INNER JOIN (
	SELECT	
		SUM( 
				CASE 
					WHEN 
					 CAST(ISNULL(JSON_VALUE(s.Setting_value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'), 0) AS BIT) = 1
					 AND lac.Is_Complete = 1 AND la.start_time > lac.Completed_On THEN 0
					ELSE TRY_CAST(ISNULL(la.Time_Spent, '0') AS FLOAT) * 60.0 * 1000.0
				END
        	) as  Total_Time_Spent,
			MIN(Start_Time) Started_On,
			la.Activity_Id,
			la.User_id
			FROM Learner_Activity_analytics la
			LEFT JOIN Learner_Activity_Completion lac on lac.Activity_Id = la.Activity_Id and lac.User_Id = la.User_Id
			CROSS APPLY (
				SELECT TOP 1 Setting_value 
				FROM Application_Settings 
				WHERE Setting_Id = 44
			) AS s
			GROUP BY la.Activity_ID, la.User_Id
) ts on ts.user_id = u.user_id
INNER JOIN activities a on a.activity_id = ts.activity_id
LEFT JOIN Learner_Activity_Completion lc on ts.Activity_Id = lc.Activity_Id AND ts.User_Id = lc.User_Id
LEFT JOIN (
	SELECT	SUM(CONVERT(INT, ISNULL(JSON_VALUE(qr.user_response_metadata, '$.score'), 0))) score,
			qr.user_id,
			qc.question_context_type, 
			qc.question_context_id activity_id
	FROM question_collection qc
	INNER JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id
	WHERE qc.question_context_type = 3
	GROUP BY qr.user_id, qc.question_context_type, qc.question_context_id
) q on q.user_id = u.user_id AND ts.activity_id = q.activity_id

GO


---- End of Script 9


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
	@teamFilterIds NVARCHAR(MAX) = NULL,
	@userStatus INT = 0
)
AS
BEGIN
   DECLARE @ColumnEncrytpionEnabled BIT
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @userStatusInfo  INT
SET @userStatusInfo = IIF(@userStatus <> 0, @userStatus, null)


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

IF(@udfFilterJson IS NOT NULL OR @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userNameForEncryption IS NOT NULL  OR @emailForEncryption IS NOT NULL OR @searchStringEncrypted IS NOT NULL OR @teamFilterIds IS NOT NULL OR @userStatusInfo IS NOT NULL)
BEGIN
	SET @isUserFilterAvailable = 1;
END

DECLARE @includeInActiveUsers BIT = 1;
DECLARE @userStatus_Active INT = 1,
		@userStatus_InActive INT = 2,
		@userStatus_Locked INT = 3,
		@userStaus_Guest INT = 4 ;
IF @userStatusInfo IS NOT NULL AND @userStatusInfo <> @userStatus_InActive
BEGIN
	SET @includeInActiveUsers = 0;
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
		SELECT mam.User_Id
		FROM Module_Audience_Metadata mam
		WHERE mam.Module_Id = @moduleId AND mam.Batch_Id = @batchId;
END

IF(@isUserFilterAvailable = 1)
BEGIN
	IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIdsForEncryptedDB @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,NULL,@userStatusInfo,NULL,@includeInActiveUsers,@searchStringEncrypted,NULL,null,NULL,NULL,NULL,NULL,@teamFilterIds
		END
	ELSE
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIds @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userName,@email,NULL,@userStatusInfo,NULL,@includeInActiveUsers,@searchString,NULL,null,NULL,NULL,NULL,NULL,@teamFilterIds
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
		SET @totalUserCount = (SELECT COUNT(mam.User_Id)
		FROM Module_Audience_Metadata mam
		JOIN #tblFilteredUserIds ON mam.User_Id = #tblFilteredUserIds.User_Id
		WHERE mam.Module_Id = @moduleId AND mam.Batch_Id = @batchId
		AND (mam.Participant_Mode = @participantMode OR @participantMode IS NULL));
	END
END

DECLARE @Query NVARCHAR(MAX) = '';
DECLARE @dateType NVARCHAR(30)
IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'

IF(@fetchAllUsers = 1)
BEGIN
	IF(@isInstructorList =1)
	BEGIN
		SELECT Instructor_User_Id FROM Module_Batch_Instructors MBI
		JOIN #tblFilteredUserIds on MBI.Instructor_User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId
	END
	ELSE IF(@inviteList = 1)
	BEGIN
		SELECT MNI.User_Id as userId FROM Module_Nomination_Invitees MNI
		JOIN #tblFilteredUserIds on MNI.User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId AND User_Status = @participantMode
	END
	ELSE
	BEGIN
		SELECT mam.User_Id as userId
		FROM Module_Audience_Metadata mam
		JOIN #tblFilteredUserIds ON mam.User_Id = #tblFilteredUserIds.User_Id
		WHERE mam.Module_Id = @moduleId AND mam.Batch_Id = @batchId;
	END
	RETURN
END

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
			SELECT 
				mam.Module_Id as moduleId,
				mam.User_Id as participantId,
				mam.User_Id as UserId,
				mam.Participant_Mode as participantMode,
				mam.Batch_Id as batchId,
				mpl.Comments as participationLog,
				CAST(SWITCHOFFSET(ma.Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as enrolledDate,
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
			FROM Module_Audience_Metadata mam
			JOIN Module_Audiences ma ON mam.Module_Id = ma.Module_Id AND mam.User_Id = ma.User_Id
			LEFT JOIN Module_Participation_Log mpl ON mam.Module_Id = mpl.Module_Id AND mam.User_Id = mpl.User_Id AND mam.Batch_Id = mpl.Batch_Id
			JOIN #tblFilteredUserIds ON mam.User_Id = #tblFilteredUserIds.User_Id
			JOIN Users U ON mam.User_Id = U.User_Id
			LEFT JOIN UDF_Summary ON #tblFilteredUserIds.User_Id = UDF_Summary.User_Id
			WHERE mam.Module_Id = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND mam.Batch_Id = '+CAST(@batchId AS NVARCHAR(10)) + ' AND mam.Participant_Mode = '+ CAST(@participantMode AS NVARCHAR(10)) +'
			ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
			+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
	END
END

EXEC(@Query)
END
GO
---- End of Script 10


CREATE OR ALTER PROCEDURE [GetInviteTabInfoForExport]
    @moduleId INT,
    @userId INT,
    @skillMasterUserContextsId INT,
    @deliverClassroomModulesSkillLevelPermission INT,
    @addClassroomModulesSkillLevelPermission INT,
    @viewClassroomModulesSkillLevelPermission INT,
    @addClassroomBatchesSkillLevelPermission INT,
    @searchText NVARCHAR(100),
    @offset INT,
    @fetchFutureBatches BIT,
    @limit INT,
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(4),
    @batchesToExclude NVARCHAR(MAX),
    @batchName NVARCHAR(MAX) = NULL,
    @userName NVARCHAR(MAX) = NULL,
    @email NVARCHAR(150) = NULL,
    @authorName NVARCHAR(MAX) = NULL,
    @userNameEncrypted NVARCHAR(150) = NULL,
    @emailEncrypted NVARCHAR(150) = NULL,
    @authorNameEncrypted NVARCHAR(150) = NULL,
    @status NVARCHAR(10) = NULL,
    @startDate DATETIME = NULL,
    @endDate DATETIME = NULL,
    @sessionName NVARCHAR(1000) = NULL,
    @timezoneOffsetInMins INT = NULL,
    @ignoreFetchCount BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @isReport BIT = 1;
    
    -- Create temp table for batch IDs
    DROP TABLE IF EXISTS #tblBatchIds;
    CREATE TABLE #tblBatchIds (
        batchId INT PRIMARY KEY
    );
    
    -- Get batch list with counts
    INSERT INTO #tblBatchIds
    EXEC GetBatchListWithCounts
        @moduleId, @userId, @skillMasterUserContextsId, @deliverClassroomModulesSkillLevelPermission, @addClassroomModulesSkillLevelPermission,
        @viewClassroomModulesSkillLevelPermission, @addClassroomBatchesSkillLevelPermission, @searchText, @offset, @fetchFutureBatches, @limit,
        @orderBy, @orderByType, @batchesToExclude, @batchName, @userName, @email, @authorName, @userNameEncrypted, @emailEncrypted, @authorNameEncrypted,
        @status, @startDate, @endDate, @sessionName, @timezoneOffsetInMins, @isReport, @ignoreFetchCount;
    
    -- Declare constants
    DECLARE @noAction INT = 0, @nominated INT = 1, @declined INT = 2, @confirmed INT = 1, @waiting INT = 2;
    
    -- Drop existing temp tables
    DROP TABLE IF EXISTS #RawParticipationLogDetail;
    DROP TABLE IF EXISTS #NominatedUserDetails;
    DROP TABLE IF EXISTS #ModuleAudiencesParticipationLogDetail;
    
    -- Create optimized temp table for participation log details
    CREATE TABLE #RawParticipationLogDetail (
        ModuleId INT,
        batchId INT,
        User_Id INT,
        participantMode INT,
        INDEX IX_RawParticipationLogDetail_Batch_User (batchId, User_Id)
    );
    
    -- Insert participation log details using the new normalized table
    INSERT INTO #RawParticipationLogDetail (ModuleId, batchId, User_Id, participantMode)
    SELECT DISTINCT
        mam.Module_Id AS ModuleId,
        mam.Batch_Id AS batchId,
        mam.User_Id,
        mam.Participant_Mode AS participantMode
    FROM Module_Audience_Metadata mam
    INNER JOIN #tblBatchIds tbi ON tbi.batchId = mam.Batch_Id
    INNER JOIN Module_Batches mb ON mb.Module_Id = mam.Module_Id AND mb.Batch_Id = mam.Batch_Id
    WHERE mam.Module_Id = @moduleId
        AND mam.Batch_Id IS NOT NULL
        AND mam.Participant_Mode IS NOT NULL
        AND ISNULL(CAST(JSON_VALUE(mb.Batch_MetaData, '$.isNominationBatch') AS BIT), 0) = 0;
    
    -- Create temp table for nominated user details
    CREATE TABLE #NominatedUserDetails (
        moduleId INT,
        batchId INT,
        noActionUsers INT,
        nominatedUsers INT,
        declinedUsers INT,
        INDEX IX_NominatedUserDetails_Module_Batch (moduleId, batchId)
    );
    
    -- Insert nominated user details with optimized logic
    INSERT INTO #NominatedUserDetails (moduleId, batchId, noActionUsers, nominatedUsers, declinedUsers)
    SELECT
        mn.Module_Id AS moduleId,
        mn.Batch_Id AS batchId,
        SUM(CASE 
            WHEN mn.User_Status = @noAction AND rpd.User_Id IS NULL 
            THEN 1 
            ELSE 0 
        END) AS noActionUsers,
        SUM(CASE 
            WHEN mn.User_Status = @nominated 
            THEN 1 
            ELSE 0 
        END) AS nominatedUsers,
        SUM(CASE 
            WHEN mn.User_Status = @declined 
            THEN 1 
            ELSE 0 
        END) AS declinedUsers
    FROM Module_Nomination_Invitees mn
    INNER JOIN #tblBatchIds tbi ON tbi.batchId = mn.Batch_Id
    LEFT JOIN #RawParticipationLogDetail rpd ON rpd.batchId = mn.Batch_Id AND rpd.User_Id = mn.User_Id
    WHERE mn.Module_Id = @moduleId
    GROUP BY mn.Module_Id, mn.Batch_Id;
    
    -- Create temp table for module audiences participation log details
    CREATE TABLE #ModuleAudiencesParticipationLogDetail (
        ModuleId INT,
        batchId INT,
        confirmedUsers INT,
        waitListUsers INT,
        INDEX IX_ModuleAudiencesParticipationLogDetail_Module_Batch (ModuleId, batchId)
    );
    
    -- Insert module audiences participation log details
    INSERT INTO #ModuleAudiencesParticipationLogDetail (ModuleId, batchId, confirmedUsers, waitListUsers)
    SELECT
        rpd.ModuleId,
        rpd.batchId,
        SUM(CASE 
            WHEN rpd.participantMode = @confirmed 
            THEN 1 
            ELSE 0 
        END) AS confirmedUsers,
        SUM(CASE 
            WHEN rpd.participantMode = @waiting 
            THEN 1 
            ELSE 0 
        END) AS waitListUsers
    FROM #RawParticipationLogDetail rpd
    GROUP BY rpd.ModuleId, rpd.batchId;
    
    -- Build dynamic query with proper parameterization for timezone
    DECLARE @timezoneOffset NVARCHAR(10) = CASE 
        WHEN @timezoneOffsetInMins >= 0 
        THEN '+' + FORMAT(@timezoneOffsetInMins / 60, '00') + ':' + FORMAT(@timezoneOffsetInMins % 60, '00')
        ELSE FORMAT(@timezoneOffsetInMins / 60, '00') + ':' + FORMAT(ABS(@timezoneOffsetInMins % 60), '00')
    END;
    
    DECLARE @orderByClause NVARCHAR(100) = ISNULL(@orderBy, 'mb.Batch_Id');
    DECLARE @orderByDirection NVARCHAR(10) = ISNULL(@orderByType, 'desc');
    
    DECLARE @query NVARCHAR(MAX) = N'
    SELECT
        mb.Batch_Name AS [BatchName],
        CASE mb.Batch_Status
            WHEN 1 THEN ''Draft''
            WHEN 2 THEN ''Published''
            WHEN 3 THEN ''Attendance Marked''
        END AS [Status],
        ISNULL(
            CAST(FORMAT(SWITCHOFFSET(mb.Batch_Start_Date, ''' + @timezoneOffset + '''), ''dd/MM/yyyy h:mm tt'') AS NVARCHAR(1000)),
            ''NA''
        ) AS [StartDate],
        ISNULL(
            CAST(FORMAT(SWITCHOFFSET(mb.Batch_End_Date, ''' + @timezoneOffset + '''), ''dd/MM/yyyy h:mm tt'') AS NVARCHAR(1000)),
            ''NA''
        ) AS [EndDate],
        JSON_VALUE(mb.Batch_MetaData, ''$.venue'') AS [Venue],
        CASE
            WHEN ISNULL(CAST(JSON_VALUE(mb.Batch_MetaData, ''$.isNominationBatch'') AS BIT), 0) = 1
            THEN ISNULL(nud.nominatedUsers, 0)
            ELSE ISNULL(mapd.confirmedUsers, 0)
        END AS [Confirmed],
        CASE
            WHEN ISNULL(CAST(JSON_VALUE(mb.Batch_MetaData, ''$.isNominationBatch'') AS BIT), 0) = 1
            THEN 0
            ELSE ISNULL(mapd.waitListUsers, 0)
        END AS [Waitlisted],
        ISNULL(nud.noActionUsers, 0) AS [Notresponded],
        ISNULL(nud.declinedUsers, 0) AS [Declined],
        bs.Session_Name AS [SessionName],
        ISNULL(
            CAST(FORMAT(SWITCHOFFSET(bs.Session_Start_Date, ''' + @timezoneOffset + '''), ''dd/MM/yyyy h:mm tt'') AS NVARCHAR(1000)),
            ''NA''
        ) AS [SessionStartDate],
        ISNULL(
            CAST(FORMAT(SWITCHOFFSET(bs.Session_End_Date, ''' + @timezoneOffset + '''), ''dd/MM/yyyy h:mm tt'') AS NVARCHAR(1000)),
            ''NA''
        ) AS [SessionEndDate],
        JSON_VALUE(bs.Session_metadata, ''$.additionalNote'') AS [AdditionalNote],
        ISNULL(CAST(JSON_VALUE(mb.Batch_MetaData, ''$.isNominationBatch'') AS BIT), 0) AS [NominationAvailable],
        U.Display_Name AS [BatchAuthor]
    FROM Module_Batches mb
    INNER JOIN #tblBatchIds tbi ON tbi.batchId = mb.Batch_Id
    INNER JOIN Users U ON U.User_Id = mb.Created_By
    LEFT JOIN #NominatedUserDetails nud ON nud.moduleId = mb.Module_Id AND nud.batchId = mb.Batch_Id
    LEFT JOIN #ModuleAudiencesParticipationLogDetail mapd ON mapd.batchId = mb.Batch_Id AND mapd.ModuleId = mb.Module_Id
    LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id AND bs.Module_Id = mb.Module_Id
    ORDER BY ' + @orderByClause + ' ' + @orderByDirection + ';';
    
    EXEC(@query);
    
    -- Clean up temp tables
    DROP TABLE IF EXISTS #tblBatchIds;
    DROP TABLE IF EXISTS #RawParticipationLogDetail;
    DROP TABLE IF EXISTS #NominatedUserDetails;
    DROP TABLE IF EXISTS #ModuleAudiencesParticipationLogDetail;
END
GO
---- End of Script 11


/****** Object:  StoredProcedure [dbo].[GetUserDetailsForImport]    Script Date: 28-07-2025 02:48:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForImport](
    @userIds NVARCHAR(MAX),
    @adminUserId INT,
    @moduleId INT = 0,
    @filterModuleUsers BIT,
    @forAllUsers BIT = 0,
    @batchId INT = 0,
    @excludeAdminUsers BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Create temp table for user IDs
    CREATE TABLE #tblUserDetails (
        userId INT PRIMARY KEY,
        moduleId INT,
        batchId INT
    );
    
    -- Insert user IDs from parameter
    INSERT INTO #tblUserDetails (userId, moduleId, batchId) 
    SELECT CAST(value AS INT), @moduleId, @batchId 
    FROM STRING_SPLIT(@userIds, ',') 
    WHERE value != '';
    
    -- Get allowed user IDs count once
    DECLARE @allowedUserIdsForAdminAccessCount INT;
    SET @allowedUserIdsForAdminAccessCount = (
        SELECT COUNT(User_Id) 
        FROM GetAllowedUserIdsForAdminAccess(@adminUserId)
    );
    
    -- Create temp table for allowed users if needed (for performance)
    DECLARE @useAdminFilter BIT = CASE WHEN @allowedUserIdsForAdminAccessCount = 0 THEN 0 ELSE 1 END;
    
    CREATE TABLE #allowedUsers (
        User_Id INT PRIMARY KEY
    );
    
    IF @useAdminFilter = 1
    BEGIN
        INSERT INTO #allowedUsers (User_Id)
        SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId);
    END
    
    -- Main query logic
    IF (@filterModuleUsers = 1 AND @moduleId != 0)
    BEGIN
        -- Filter users who are NOT in the module audience
        SELECT DISTINCT 
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        LEFT JOIN Module_Audiences ma ON u.User_Id = ma.User_Id AND @moduleId = ma.Module_ID
        WHERE User_Status != 2 
            AND CHARINDEX('2', User_Contexts) > 0
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id))
            AND ma.User_Id IS NULL;
    END
    ELSE IF (@batchId != 0 AND @filterModuleUsers = 0 AND @moduleId != 0)
    BEGIN
        -- Filter users who are NOT in the specific batch
        SELECT DISTINCT
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        WHERE User_Status != 2 
            AND CHARINDEX('2', User_Contexts) > 0
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id))
            AND NOT EXISTS (
                SELECT 1 
                FROM Module_Audience_Metadata mam 
                WHERE mam.User_Id = u.User_Id 
                    AND mam.Module_Id = @moduleId 
                    AND mam.Batch_Id = @batchId
            );
    END
    ELSE IF (@forAllUsers = 1)
    BEGIN 
        SELECT DISTINCT 
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        WHERE User_Status != 2
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id));
    END
    ELSE IF (@excludeAdminUsers = 1)
    BEGIN
        SELECT DISTINCT 
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        WHERE User_Status != 2 
            AND (CHARINDEX('2', User_Contexts) > 0 OR CHARINDEX('1', User_Contexts) > 0)
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id));
    END
    ELSE
    BEGIN
        SELECT DISTINCT 
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        WHERE User_Status != 2 
            AND CHARINDEX('2', User_Contexts) > 0
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id));
    END
    
    -- Clean up temp tables
    DROP TABLE #tblUserDetails;
    DROP TABLE #allowedUsers;
END
---- End of Script 12


CREATE OR ALTER VIEW [dbo].[Classroom_Module_Session_Users]
AS

select ma.Module_Id,
ma.User_Id,
mb.Batch_Id,
CASE When ISJSON (ma.Audience_metadata) > 0
THEN CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.participantMode') as int) ELSE 0 END as Batch_user_status,
attendance as Attendance_status,
comments as Comments,
SessionId,
bs.Session_Name,
bs.Session_Start_Date,
bs.Session_End_Date,
ma.Published_On as EnrolledOn,
CASE WHEN
EXISTS(SELECT TOP 1 * FROM Evaluations WHERE Evaluation_Entity_Id = ma.Module_Id) 
THEN
1 ELSE 0 END AS isSurveyAvailable,

CASE WHEN exists 
( 
	SELECT TOP 1 * FROM Evaluation_Audiences 
	JOIN Evaluation_Runs ON Evaluation_Audiences.Evaluation_Id = Evaluation_Runs.Evaluation_Id
	AND Evaluation_Audiences.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id WHERE 
	Evaluation_Audiences.Evaluation_Id = (SELECT TOP 1 Evaluation_Id FROM Evaluations WHERE Evaluation_Entity_Id = ma.Module_Id)
	AND Evaluation_Runs.Evaluation_Run_Entity_Id = mb.Batch_Id AND Evaluator_User_Id = ma.User_Id AND Evaluation_Status = 1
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
attendance,comments,sessionId,participation.batchId,
(
select enrollmentType,participantMode,audMeta.batchId,webhookResponse  for json path,WITHOUT_ARRAY_WRAPPER
) as Audience_Metadata,
Completion_Percentage,
Cumulative_Time_Spent,
Enrollment_Type
from module_audiences
cross apply
(
select
JSON_VALUE(Participation_Log,'$.attendance') as attendance,
JSON_VALUE(Participation_Log,'$.comments') as comments,
null as sessionId,
JSON_VALUE(Participation_Log,'$.batchId') as batchId
where JSON_Query(Participation_Log,'$.sessionParticipationLog') = '[]' or JSON_Query(Participation_Log,'$.sessionParticipationLog') is null
union
select
attendance,
comments,
sessionId,
JSON_VALUE(Participation_Log,'$.batchId') as batchId
from
OPENJSON(JSON_Query(Participation_Log,'$.sessionParticipationLog'))
WITH
(
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionId NVARCHAR(MAX) '$.sessionId'
)
where JSON_Query(Participation_Log,'$.sessionParticipationLog') is not null and JSON_Query(Participation_Log,'$.sessionParticipationLog') <> '' and JSON_Query(Participation_Log,'$.sessionParticipationLog') <> '[]'
union
select
attendance,comments,null as sessionId,batchId
from OPENJSON(Participation_Log,'$.additionalParticipationLogs')
with (
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,
batchId int '$.batchId'
)
where sessionParticipationLog is null or sessionParticipationLog = '[]'
union
select
attendance,comments,sessionId,batchId
from OPENJSON(Participation_Log,'$.additionalParticipationLogs')
with (
sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,
batchId int '$.batchId'
)
OUTER APPLY
(
select
attendance,
comments,
sessionId
from
OPENJSON(sessionParticipationLog)
WITH
(
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionId NVARCHAR(MAX) '$.sessionId'
)
) spl
where sessionParticipationLog is not null and sessionParticipationLog <> '' and  sessionParticipationLog <> '[]'
)as participation
cross apply
(
select JSON_VALUE(Audience_Metadata,'$.enrollmentType') as enrollmentType,JSON_VALUE(Audience_Metadata,'$.participantMode') as participantMode,JSON_VALUE(Audience_Metadata,'$.batchId') as batchId,JSON_VALUE(Audience_metadata,'$.webhookResponse') as webhookResponse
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

left join Module_Batches mb on ma.batchId = mb.batch_id

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID

left join Batch_Sessions as bs on SessionId = bs.Module_SessionRecord_Id

GO


---- End of Script 13


CREATE OR ALTER VIEW [dbo].[ClassRoom_Module_Users] AS
WITH SettingValue AS (
    SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) as ConsiderAllSessions
    FROM Application_Settings 
    WHERE Setting_Id = 44
),
SessionStats AS (
    SELECT 
        mspl.Module_Id,
        mspl.User_Id,
        mspl.Batch_Id,
        COUNT(1) as TotalParticipationRecords,
        COUNT(CASE WHEN mspl.Attendance = 0 THEN 1 END) as SessionsAttended,
        COUNT(CASE WHEN mspl.Attendance != 0 THEN 1 END) as SessionsNotAttended,
        STRING_AGG(NULLIF(Comments,''),',') as AggregatedComments,
        '[' + STRING_AGG(
            '{"attendance":' + CAST(ISNULL(Attendance, 0) AS NVARCHAR) + 
            ',"comments":"' + ISNULL(Comments, '') + 
            '","sessionId":' + CAST(ISNULL(Session_Id, 0) AS NVARCHAR) + 
            ',"scannedOn":"' + ISNULL(Scanned_On, '') + 
            '","isByQrCode":' + CAST(ISNULL(Is_By_QR_Code, 0) AS NVARCHAR) + 
            ',"joinUrl":"' + ISNULL(Join_Url, '') + '"}', ','
        ) + ']' as SessionLogJson
    FROM Module_Session_Participation_Log mspl
    GROUP BY mspl.Module_Id, mspl.User_Id, mspl.Batch_Id
),
BatchSessionCounts AS (
    SELECT 
        bs.Module_Id,
        bs.Batch_Id,
        COUNT(1) as TotalSessions
    FROM Batch_Sessions bs
    GROUP BY bs.Module_Id, bs.Batch_Id
),
EvaluationInfo AS (
    SELECT DISTINCT
        e.Evaluation_Entity_Id as Module_Id,
        e.Evaluation_Id,
        1 as HasSurvey
    FROM Evaluations e
),
SurveyAttendance AS (
    SELECT DISTINCT
        ea.Evaluator_User_Id as User_Id,
        e.Evaluation_Entity_Id as Module_Id,
        er.Evaluation_Run_Entity_Id as Batch_Id,
        1 as SurveyAttended
    FROM Evaluation_Audiences ea
    JOIN Evaluation_Runs er ON ea.Evaluation_Id = er.Evaluation_Id 
        AND ea.Evaluation_Run_Id = er.Evaluation_Run_Id
    JOIN Evaluations e ON ea.Evaluation_Id = e.Evaluation_Id
    WHERE ea.Evaluation_Status = 1
)

SELECT 
    ma.Module_Id,
    ma.User_Id,
    mb.Batch_Id,
    mb.Batch_Start_Date as batchStartDate,
    mb.Batch_End_Date as batchEndDate,
    ISNULL(mam.Participant_Mode, 0) as Batch_user_status,
    
    CASE 
        WHEN mpl.Attendance = 0 THEN 'present'
        WHEN ss.Module_Id IS NULL THEN 'absent'  -- No session participation records
        WHEN sv.ConsiderAllSessions = 0 AND ss.SessionsAttended > 0 THEN 'present'
        WHEN sv.ConsiderAllSessions = 1 AND ss.SessionsNotAttended = 0 THEN 'present'
        ELSE 'absent'
    END as Attendance_status,
    
    CASE 
        WHEN ss.Module_Id IS NULL THEN mpl.Comments
        ELSE ss.AggregatedComments
    END as Comments,
    
    -- Pre-calculated counts
    ISNULL(bsc.TotalSessions, 0) as TotalSessions,
    ISNULL(ss.SessionsAttended, 0) as SessionsAttended,
    
    ss.SessionLogJson as SessionParticipationLog,
    
    ma.Published_On as EnrolledOn,
    ISNULL(ei.HasSurvey, 0) AS isSurveyAvailable,
    ISNULL(sa.SurveyAttended, 0) AS isSurveyAttended,
    mb.Batch_Status as batchStatus

FROM module_audiences ma
INNER JOIN Modules MODULE ON MODULE.Module_ID = ma.Module_ID AND Module_Type = 4
LEFT JOIN Module_Audience_Metadata mam ON ma.Module_ID = mam.Module_Id AND ma.User_Id = mam.User_Id
LEFT JOIN Module_Participation_Log mpl ON ma.Module_ID = mpl.Module_Id AND ma.User_Id = mpl.User_Id AND mam.Batch_Id = mpl.Batch_Id
LEFT JOIN Module_Batches mb ON mam.Batch_Id = mb.Batch_Id
CROSS JOIN SettingValue sv
LEFT JOIN SessionStats ss ON ma.Module_Id = ss.Module_Id AND ma.User_Id = ss.User_Id AND mb.Batch_Id = ss.Batch_Id
LEFT JOIN BatchSessionCounts bsc ON ma.Module_Id = bsc.Module_Id AND mb.Batch_Id = bsc.Batch_Id
LEFT JOIN EvaluationInfo ei ON ma.Module_Id = ei.Module_Id
LEFT JOIN SurveyAttendance sa ON ma.Module_Id = sa.Module_Id AND ma.User_Id = sa.User_Id AND mb.Batch_Id = sa.Batch_Id;
---- End of Script 14



UPDATE Modules
SET Module_metaData = JSON_MODIFY(
    Module_metaData, 
    '$.isSurveyEnabled', 
    CASE 
        WHEN JSON_VALUE(Module_metaData, '$.surveyId') IS NOT NULL 
             AND LTRIM(RTRIM(JSON_VALUE(Module_metaData, '$.surveyId'))) <> '' 
        THEN CAST(1 AS bit)
        ELSE CAST(0 AS bit)
    END
)
WHERE Module_type = 2
  AND ISJSON(Module_metaData) > 0
  AND JSON_VALUE(Module_metaData, '$.isSurveyEnabled') IS NULL;

GO;
---- End of Script 15


UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.userCertificateConfiguration.enableCertificateBuilder',CAST(0 AS BIT)) 
WHERE Setting_Id = 42
GO
---- End of Script 16



IF EXISTS (SELECT 1 FROM Application_Settings where Setting_Id = 42 AND JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.isAssessmentsEnabled') IS NOT NULL)
BEGIN
	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.lxpConfigurations.defaults.isAssessmentsEnabled', NULL)
	where Setting_Id = 42
	AND JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.isAssessmentsEnabled') IS NOT NULL;
END
ELSE 
	PRINT 'Already Removed --- "lxpConfigurations.defaults.isAssessmentsEnabled" property';
	
GO

---- End of Script 17


CREATE TABLE #tblUserWithContextAsTrainer (
    User_Id INT PRIMARY KEY
)

INSERT INTO #tblUserWithContextAsTrainer (User_Id)
SELECT User_Id
FROM Users
WHERE User_Contexts LIKE '%1%' and User_Status = 1

-- Check if content authoring is enabled
IF EXISTS (
    SELECT 1
    FROM Application_Settings
    WHERE Setting_Id = 44
      AND JSON_VALUE(Setting_Value, '$.selfpacedModuleConfig.allowContentAuthoring') = 'true'
)
BEGIN
    -- Insert for each user if permission is not already assigned
    INSERT INTO User_Product_Permissions (
        User_Id,
        User_Role_Permission_Id,
        Updated_On
    )
    SELECT
        u.User_Id,
        153, -- permissionId to create AI Content to our existing customer
        GETUTCDATE()
    FROM #tblUserWithContextAsTrainer u
    WHERE NOT EXISTS (
        SELECT 1
        FROM User_Product_Permissions up
        WHERE up.User_Id = u.User_Id
          AND up.User_Role_Permission_Id = 153
    )
END

--  Drop the temp table
DROP TABLE #tblUserWithContextAsTrainer

GO
---- End of Script 18


BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                    WHERE User_Role_Permission_Id=153)
    BEGIN
		
    SET IDENTITY_INSERT Constants_Role_Permissions ON
        
        Insert into Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            153,
            'Create content using AI content Builder',
            'Corporate',
            'Product',
            1
        )
    
    SET IDENTITY_INSERT Constants_Role_Permissions OFF
    
    END

END
GO




---- End of Script 19


BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                    WHERE User_Role_Permission_Id=154)
    BEGIN
		
    SET IDENTITY_INSERT Constants_Role_Permissions ON
        
        Insert into Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            154,
            'View and Edit content created by others',
            'Corporate',
            'Product',
            1
        )
    
    SET IDENTITY_INSERT Constants_Role_Permissions OFF
    
    END

END
GO




---- End of Script 20


IF(SELECT JSON_Value(setting_value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled') FROM application_settings WHERE setting_id = 44) IS NULL
BEGIN
	UPDATE application_settings 
		SET setting_value = JSON_MODIFY(setting_Value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled', cast(0 as bit))
		WHERE setting_id = 44
END
GO
---- End of Script 21


ALTER TABLE Client_Email_Settings
ADD Language_Code NVARCHAR(10) NOT NULL DEFAULT 'en';

ALTER TABLE Client_Email_Settings_DELETED
ADD Language_Code NVARCHAR(10) NOT NULL DEFAULT 'en';

ALTER TABLE Client_Email_Settings
ADD CONSTRAINT UQ_Client_Email_Type_Language
UNIQUE (Email_Type_Id, Language_Code);


ALTER TABLE Client_Email_Settings_DELETED
ADD CONSTRAINT UQ_Client_Email_Type_Language_Deleted
UNIQUE (Email_Type_Id, Language_Code);

GO
---- End of Script 22


CREATE OR ALTER FUNCTION [dbo].[GetActualEstimationTimeForClassroom]    
(      
    @moduleId INT,       
    @userId INT     
)    
RETURNS decimal(18,2)    
AS    
BEGIN            
    --This Function will calculate the Estimated duration of ILT module.
    --if user is associated with the batch in a module and if the batch is completed then it will be calculated
    DECLARE @TotalEstimation DECIMAL(18,2);         
    DECLARE @BatchStatus INT = 3; -- Only Batch which are marked as completed 
    
    -- Maintain the same CTE structure as original, just replace JSON parsing with table lookup
    WITH cteUserAttendance AS (
        SELECT DISTINCT mam.Module_Id, mam.Batch_Id
        FROM Modules MM 
        INNER JOIN Module_Audience_Metadata mam ON MM.Module_ID = mam.Module_Id 
                                                AND mam.User_Id = @userId
        WHERE mam.Module_Id = @moduleId 
          AND mam.Batch_Id IS NOT NULL
    )          
    
    SELECT @TotalEstimation = ISNULL(
        SUM(
            CASE
                WHEN bs.Module_SessionRecord_Id IS NOT NULL THEN CAST((DATEDIFF(SECOND, Session_Start_Date, Session_End_Date)) as decimal(18,2)) / 60
                ELSE CAST((DATEDIFF(SECOND, Batch_Start_Date, Batch_End_Date))as decimal(18,2)) / 60                 
            END
        ),
        0
    )
    FROM
        Module_Batches mb
    JOIN cteUserAttendance ON cteUserAttendance.Batch_Id = mb.Batch_Id AND cteUserAttendance.Module_ID = mb.Module_Id
    LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id AND mb.Module_Id = bs.Module_Id AND cteUserAttendance.Batch_Id = bs.Batch_id
    WHERE
        mb.Module_Id = @moduleId
        AND mb.Batch_Status = @BatchStatus;

    RETURN @TotalEstimation
END;
GO
---- End of Script 23
