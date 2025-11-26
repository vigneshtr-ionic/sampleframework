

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
DECLARE @preferredExportUdfFieldsJson NVARCHAR(MAX)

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
SET @preferredExportUdfFieldsJson = JSON_VALUE(@inputJson,'$.preferredExportUdfFieldsJson')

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

IF @preferredExportUdfFieldsJson IS NOT NULL AND ISJSON(@preferredExportUdfFieldsJson) = 1
BEGIN
    SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','')   
        + columnName
    FROM (SELECT o.Field_Id, case when o.Field_Type = 'String' then 'MAX(Field_Value_' + cast(o.Field_ID as varchar(10)) else 'MAX(List_Item_Value_' + cast(o.Field_ID as varchar(10)) end + ') as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(o.Field_Name,' ','_'),o.Field_Name
    ) + ']' as columnName,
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
SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','')   
    + columnName  
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'MAX(Field_Value_' + cast(Field_ID as varchar(10)) else 'MAX(List_Item_Value_' + cast(Field_ID as varchar(10)) end + ') as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name
) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END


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
        and RIGHT(Original_File_Url, 4) = ''.zip''','') + '  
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
		' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,
		       ',cast(sum(Learner_Artifact_Analytics.Time_Spent) / 60.0 as decimal(18,2)) as timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,
               ',IIF(cast(sum(Learner_Artifact_Analytics.Time_Spent)/ 60.0 as decimal(18,2)) 
                 between 0.01 and 0.99,''< 1 Minute'',
                 cast(cast(sum(Learner_Artifact_Analytics.Time_Spent)/ 60.0	as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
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
                    cast(sum(Learner_Artifact_Analytics.Time_Spent) / 60.0 AS DECIMAL(18,2)) as timeSpent,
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
        select JSON_VALUE(Participation_Log,'$.attendance') as attendance,JSON_VALUE(Participation_Log,'$.comments') as         comments,JSON_Query(Participation_Log,'$.sessionParticipationLog') as sessionParticipationLog,JSON_VALUE(Participation_Log,'$.batchId') as batchId 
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

---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetModuleActivityAnalytics]
(
    @moduleId INT,
	@userId INT
)
AS

BEGIN

    -- DROP TABLE IF EXISTS #tblActivityScore
    -- DROP TABLE IF EXISTS #tblActityGroup
    -- DROP TABLE IF EXISTS #tblFilterActivityGroup
	-- DROP TABLE IF EXISTS #FilteredModuleAudiences
	DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

    DECLARE @Query AS NVARCHAR(MAX)
    DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
    DECLARE @includeScoreColumn AS BIT
	DECLARE @includeResultColumn AS BIT

    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
    + columnName
    FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
	
	CREATE TABLE #FilteredModuleAudiences
	(
		User_Id INT,
		Module_Id INT
	)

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

	IF EXISTS(SELECT 1 FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id  = @userId)
	BEGIN
		INSERT INTO #FilteredModuleAudiences
		SELECT ma.User_Id, ma.Module_Id
		FROM Module_Audiences ma
		JOIN GetAllowedUserIdsForAdminAccess(@userId) tua ON ma.User_Id = tua.User_Id
		WHERE ma.Module_Id = @moduleId
	END
	ELSE
	BEGIN
		INSERT INTO #FilteredModuleAudiences
		SELECT User_Id, Module_Id FROM Module_Audiences WHERE Module_Id = @moduleId
	END

    INSERT INTO #tblActivityScore
		SELECT Module_Audiences.User_Id,
		Module_Activities_Mapping.Activity_Id,
		CASE WHEN Activity_Score > 0 THEN Activity_Score ELSE 0 END,
		IIF(Activity_Type_ID = 2,null,Activity_Result) from #FilteredModuleAudiences as Module_Audiences join Module_Activities_Mapping 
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
		from #FilteredModuleAudiences ma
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
        from #FilteredModuleAudiences as Module_Audiences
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


/****** Object:  StoredProcedure [dbo].[CreateUsers]    Script Date: 20-02-2025 00:27:21 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[CreateUsers]
    @usersJson NVARCHAR(MAX),
    @dbPointer NVARCHAR(255),
    @isPermissionsUpdate BIT,
	@canMapSkillsToUsers BIT,
    @canUpdateSkillMapping BIT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
	    DECLARE @currentTime DATETIME = GETUTCDATE();
        DECLARE @invalidPasswordCount INT = 0;
        DECLARE @roleName NVARCHAR(5) = '';
        DECLARE @userProfileLink NVARCHAR(5) = '';
        DECLARE @tags NVARCHAR(5) = '';
        DECLARE @activeUserStatus INT = 1;
		DECLARE @permissionIdToDeleteJourney INT = 37;
		DECLARE @permissionIdToConfigAndSequenceJourney INT = 34;
		DECLARE @SYSTEM_CONFIGURATION INT = 42;
		DECLARE @userLicenseConfig NVARCHAR(500) = (
        SELECT JSON_QUERY(Setting_Value, '$.clientDefaults.userLicenseConfig')
        FROM Application_Settings
        WHERE Setting_Id = @SYSTEM_CONFIGURATION
		);
		DECLARE @lmsUdfValue NVARCHAR(10),@lxpUdfValue NVARCHAR(10),@trialUdfValue NVARCHAR(10),@nolicenseUdfValue NVARCHAR(10);
        DECLARE @remainingLMSLicense INT = 0, @remainingLXPLicense INT = 0, @remainingTrialLicense INT = 0;

		SELECT @lmsUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
		WHERE LOWER([key]) LIKE 'lms%';
		SELECT @lxpUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
		WHERE LOWER([key]) LIKE 'lxp%';
		SELECT @trialUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
		WHERE LOWER([key]) = 'trial';
		SELECT @nolicenseUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
		WHERE LOWER([key]) = 'no_license_assigned';

        SELECT
        @remainingLMSLicense    = MAX(CASE WHEN License_Type = 'LMS' THEN [License_Procured] - [License_Consumed] END),
        @remainingLXPLicense   = MAX(CASE WHEN License_Type = 'LXP' THEN [License_Procured] - [License_Consumed] END),
        @remainingTrialLicense = MAX(CASE WHEN License_Type = 'Trial' THEN [License_Procured] - [License_Consumed] END)
        FROM Customer_License_Details;

        -- Create a table variable to hold JSON data
        DECLARE @UserTemp TABLE (
			UserId INT,
            UserName NVARCHAR(300),
            FirstName NVARCHAR(255),
            LastName NVARCHAR(255),
            CreatedBy INT,
            CreationSource NVARCHAR(255),
            ProfileHeadline NVARCHAR(255),
            ProfileDescription NVARCHAR(MAX),
            Password NVARCHAR(1000),
            SaltString NVARCHAR(500),
            MobileNumber NVARCHAR(300),
            UserContexts NVARCHAR(100),
            Email NVARCHAR(300),
            OrganizationalMetaDataFields NVARCHAR(MAX),
            ProductPermissions NVARCHAR(MAX)
        );
		-- Temp table to capture OUTPUT values
        DECLARE @InsertedUsers TABLE (
            User_Id INT,
            UserName NVARCHAR(300)
        );


        -- Insert JSON data into the table variable
        INSERT INTO @UserTemp (UserName, FirstName, LastName, CreatedBy, CreationSource, 
                               ProfileHeadline, ProfileDescription, Password, SaltString, 
                               MobileNumber, UserContexts, Email, 
                               OrganizationalMetaDataFields, ProductPermissions)
        SELECT 
            UserName, FirstName, LastName, CreatedBy, CreationSource, 
            ProfileHeadline, ProfileDescription, Password, SaltString, 
            MobileNumber, UserContexts, Email, 
            OrganizationalMetaDataFields, ProductPermissions
        FROM OPENJSON(@usersJson)
        WITH (
            UserName NVARCHAR(300) '$.UserName',
            FirstName NVARCHAR(255) '$.FirstName',
            LastName NVARCHAR(255) '$.LastName',
            CreatedBy INT '$.Created_By',
            CreationSource NVARCHAR(255) '$.Creation_Source',
            ProfileHeadline NVARCHAR(255) '$.ProfileHeadline',
            ProfileDescription NVARCHAR(MAX) '$.ProfileDescription',
            Password NVARCHAR(1000) '$.Password',
            SaltString NVARCHAR(500) '$.SaltString',
            MobileNumber NVARCHAR(300) '$.mobileNumber',
            UserContexts NVARCHAR(100) '$.contexts',
            Email NVARCHAR(300) '$.Email',
            OrganizationalMetaDataFields NVARCHAR(MAX) '$.organizationalMetaDataFields' AS JSON,
            ProductPermissions NVARCHAR(MAX) '$.productPermissions' AS JSON
        );

        -- Insert into Users using the table variable
        INSERT INTO Users (User_Name, Display_Name, First_Name, Last_Name, User_Status, Organization_Identifier, 
                           Created_On, Updated_On, Created_By, Creation_Source, 
                           Profile_Headline, Profile_Description, Password, Salt_String, Mobile_Number, Email, User_Contexts, 
                           Invalid_Password_Count, Role_Name, User_Profile_Links, Tags)
		OUTPUT INSERTED.User_Id, INSERTED.User_Name INTO @InsertedUsers(User_Id, UserName)
        SELECT 
            LTRIM(RTRIM(UserName)),
            FirstName + ' ' + LastName,
            FirstName,
            LastName,
            @activeUserStatus,
            @dbPointer,
            @currentTime,
            @currentTime,
            CreatedBy,
            CreationSource,
            ISNULL(ProfileHeadline, ''),
            ISNULL(ProfileDescription, ''),
            ISNULL(Password, ''), 
            ISNULL(SaltString, ''),
            ISNULL(MobileNumber, ''),
            ISNULL(Email, ''),
            ISNULL(UserContexts, ''),
            @invalidPasswordCount,
            @roleName,
            @userProfileLink,
        	@tags
        FROM @UserTemp;

		UPDATE ut
        SET ut.UserId = iu.User_Id
        FROM @UserTemp ut
        JOIN @InsertedUsers iu ON LTRIM(RTRIM(ut.UserName)) = iu.UserName;

        INSERT INTO User_Password_History (User_Id, Attribute_Updated, Updated_On)
        SELECT 
            UserId, 
            'Password', 
            @currentTime
        FROM @UserTemp
        WHERE Password IS NOT NULL 
          AND Password <> '';


        DROP TABLE IF EXISTS #userAttributeChangesForCache;
        CREATE TABLE #userAttributeChangesForCache (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            FieldType NVARCHAR(100),
            FieldText NVARCHAR(MAX),
            UpdatedOn DATETIME
        );
        
        -- Get requested license type of created user

          ;WITH LicenseRequestsRankedCTE AS (
            SELECT 
                t.UserId,
                userMeta.fieldId,
                userMeta.fieldValue,
                CASE userMeta.fieldValue
                    WHEN @lmsUdfValue THEN 'LMS'
                    WHEN @lxpUdfValue THEN 'LXP'
                    WHEN @trialUdfValue THEN 'Trial'
                END AS licenseType,
                ROW_NUMBER() OVER (
                    PARTITION BY 
                        CASE userMeta.fieldValue
                            WHEN @lmsUdfValue THEN 'LMS'
                            WHEN @lxpUdfValue THEN 'LXP'
                            WHEN @trialUdfValue THEN 'Trial'
                        END
                    ORDER BY t.UserId
                ) AS rn
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields)
            WITH (
                 fieldId INT '$.fieldId',
                 fieldValue NVARCHAR(MAX) '$.fieldValue'
            ) userMeta
            WHERE userMeta.fieldId = CAST(JSON_VALUE(@userLicenseConfig,'$.userLicenceUdfId') AS INT)
                AND userMeta.fieldValue IN (@lmsUdfValue, @lxpUdfValue, @trialUdfValue)
            ),
            -- Get users with no License
            ExcessUsersCTE AS (
                SELECT UserId, licenseType
                FROM LicenseRequestsRankedCTE
                WHERE 
                    (licenseType = 'LMS' AND rn > @remainingLMSLicense)
                    OR (licenseType = 'LXP' AND rn > @remainingLXPLicense)
                    OR (licenseType = 'Trial' AND rn > @remainingTrialLicense)
            ),
            -- Parse metadata for users with no license and update License = 'No_license_assigned'
             ParsedFieldsCTE AS (
                    SELECT 
                        t.UserId,
                        userMeta.[key] AS JsonIndex,
                        CAST(JSON_VALUE(userMeta.value, '$.fieldId') AS INT) AS fieldId,
						CASE 
							WHEN CAST(JSON_VALUE(userMeta.value, '$.fieldId') AS INT) = CAST(JSON_VALUE(@userLicenseConfig,'$.userLicenceUdfId') AS INT) 
								 AND eu.UserId IS NOT NULL
							THEN @noLicenseUdfValue
							ELSE JSON_VALUE(userMeta.value, '$.fieldValue')
						END AS fieldValue
                    FROM @UserTemp t
                    JOIN ExcessUsersCTE eu ON t.UserId = eu.UserId
					CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) AS userMeta
                )
                -- Reconstruction metadata JSON string and updating UserTemp
                UPDATE t
                SET OrganizationalMetaDataFields = (
                    SELECT fieldId, fieldValue
                    FROM ParsedFieldsCTE pf
                    WHERE pf.UserId = t.UserId
                    FOR JSON PATH
                )
                FROM @UserTemp t
                JOIN ExcessUsersCTE eu ON t.UserId = eu.UserId;

        -- Insert User UDF details into User_Meta_Data
        INSERT INTO User_Meta_Data (User_Id, Field_Id, Field_Value, Updated_On)
        SELECT 
            DISTINCT
            t.UserId, 
            userMeta.FieldId, 
            COALESCE(userMeta.FieldValue, '') AS FieldValue, 
            @currentTime AS Updated_On
        FROM @UserTemp t
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue'
            ) AS userMeta;

        -- Updating Customer_License_Details table with license count
		;WITH LicenseCountCTE AS (
		SELECT 
			CASE userMeta.fieldValue
				WHEN @lmsUdfValue THEN 'LMS'
				WHEN @lxpUdfValue THEN 'LXP'
				WHEN @trialUdfValue THEN 'Trial'
				WHEN @nolicenseUdfValue THEN 'No_License_Assigned'
			END AS licenseType,
			COUNT(DISTINCT t.UserId) AS userCount
		FROM @UserTemp t
		CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields)
		WITH (
			fieldId INT '$.fieldId',
			fieldValue NVARCHAR(MAX) '$.fieldValue'
		) userMeta
		WHERE userMeta.fieldId = CAST(JSON_VALUE(@userLicenseConfig,'$.userLicenceUdfId') AS INT)
			AND userMeta.fieldValue IN (@lmsUdfValue, @lxpUdfValue, @trialUdfValue, @nolicenseUdfValue)
		GROUP BY userMeta.fieldValue
		)
		UPDATE cld
		SET cld.License_Consumed = cld.License_Consumed + lc.UserCount
		FROM Customer_License_Details cld
		JOIN LicenseCountCTE lc ON lc.licenseType = cld.License_Type;

        -- Insert results into the temporary table for userAttributeChangesForCache when fieldText exists and differs
        INSERT INTO #userAttributeChangesForCache (
            User_Id, FieldId, InitialFieldValue, NewFieldValue, FieldType, FieldText, UpdatedOn
        )
        SELECT 
            DISTINCT
            t.UserId, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            userMeta.FieldType,
            userMeta.FieldText,
            @currentTime AS UpdatedOn
        FROM @UserTemp t
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue',
                FieldText NVARCHAR(MAX) '$.fieldText',
                FieldType NVARCHAR(100) '$.fieldType'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta 
            ON existingMeta.User_Id = t.UserId 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE existingMeta.Field_Value != userMeta.FieldValue
            AND NULLIF(userMeta.FieldText, '') IS NOT NULL;

        -- Update User Product Permissions
        IF @isPermissionsUpdate = 1
        BEGIN
            -- Insert new permissions
            INSERT INTO User_Product_Permissions (User_Id, User_Role_Permission_Id, Updated_On)
            SELECT 
                t.UserId, 
                p.PermissionId, 
                @currentTime
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.ProductPermissions) 
                WITH (PermissionId INT '$.permissionId') AS p
            WHERE NOT EXISTS (
                SELECT 1 
                FROM Admin_User_Data_Access_Restrictions a 
                WHERE a.Admin_User_Id = t.UserId
                AND (p.PermissionId = @permissionIdToDeleteJourney OR p.PermissionId = @permissionIdToConfigAndSequenceJourney)
            );
        END;

        INSERT INTO User_Preference
        (
            User_Id, 
            User_Preference, 
            Updated_On
        )
        SELECT 
            t.UserId,
            '{"lastLoggedInMode": 0, "viewPreference": 0, "unEnrolledModulesCumulativeTimeSpent": 0, "autoAssignToNewSkills": ' 
                + CASE 
                    WHEN @canMapSkillsToUsers = 1 THEN 'true' 
                    ELSE 'false' 
                  END + ' }',
            @currentTime
        FROM @UserTemp t


			SELECT 
                u.User_Id AS userId, 
                u.User_Name AS userName, 
                u.User_Contexts AS Contexts, 
                u.First_Name AS FirstName, 
                u.Last_Name AS LastName,
	            u.Salt_String AS SaltString,
                u.Password, 
                u.Display_Name AS UserFullName, 
                u.User_Status AS userStatus, 
                u.Mobile_Number AS mobileNumber,
	            u.Email AS email,
	            u.Organization_Identifier AS dbPointer,
	            u.Profile_Pic AS userImage,
	            ut.OrganizationalMetaDataFields,
                NULL AS UserAttributeChanges,
	            1 AS isUserCreationRequest,
	            1 AS notifyUser,
	            1 AS triggerWelcomeEmail,
                (
                    SELECT 
                        uac.*
                    FROM #userAttributeChangesForCache uac
                    WHERE uac.User_Id = u.User_Id
                    FOR JSON AUTO
                ) AS UserAttributeChangesForCache
            FROM Users u
            JOIN @UserTemp ut ON u.User_Name = ut.UserName
        COMMIT;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;

GO
---- End of Script 10


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER  PROCEDURE [dbo].[DeleteUsers]    
 @userIds NVARCHAR(max),    
 @isK12 INT    
AS  
      
BEGIN      
      
BEGIN TRY      
 BEGIN TRANSACTION      
  DECLARE @adminUserId INT      
  DECLARE @tblUserIds TABLE (UserId INT)      
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')      
  SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%' OR User_Contexts LIKE '%7%'))      
      
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')
  DECLARE @tblUserWithPermission TABLE (UserId INT)

  /*
  1  - add a skill permission
  18 - add a programm permission
  33 - create a journey permission
  */
  INSERT INTO @tblUserWithPermission SELECT DISTINCT user_id AS UserId FROM User_Product_Permissions 
									 WHERE User_Role_Permission_id in (1,18,33) 
									 GROUP BY user_Id  
									 HAVING count(DISTINCT User_Role_Permission_id) >= 3
  SET @adminUserId = (
					 SELECT TOP 1 Users.User_Id FROM Users 
					 JOIN @tblUserWithPermission uwp on uwp.UserId = Users.user_Id 
					 INNER JOIN User_Preference on Users.User_Id = User_Preference.User_Id
					 WHERE 
						 Users.User_Id  NOT IN (SELECT UserId FROM @tblUserIds)
						 AND User_Contexts LIKE '%1%' 
						 AND User_Contexts LIKE '%3%' 
						 AND User_status = 1
						 AND ISJSON(User_Preference.User_Preference) > 0 
						 AND JSON_VALUE(User_Preference.User_Preference,'$.autoAssignToNewSkills') = 'true'
					 ORDER BY user_contexts, Users.User_Id)

 IF @adminUserId IS NULL
 BEGIN
	SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%'))      
  END
  
  DECLARE @whereConditionForUser_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_Id = 'WHERE User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_Id = 'WHERE Participant_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_Parent_Mapping NVARCHAR(MAX)      
  SET @whereConditionForStudent_Parent_Mapping = 'WHERE Student_User_Id IN (' + @userIds + ') OR Parent_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_User_Id NVARCHAR(MAX)      
  SET @whereConditionForStudent_User_Id = 'WHERE Student_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForJourney_Id NVARCHAR(MAX)      
  SET @whereConditionForJourney_Id = 'WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForCreated_By NVARCHAR(MAX)      
  SET @whereConditionForCreated_By = 'WHERE Created_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForMember_Id NVARCHAR(MAX)      
  SET @whereConditionForMember_Id = 'WHERE Member_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForAdmin_User_Id NVARCHAR(MAX)      
  SET @whereConditionForAdmin_User_Id = 'WHERE Admin_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForUser_IdOrManager_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_IdOrManager_Id = 'WHERE User_Id IN (' + @userIds + ') OR Manager_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_User_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_User_Id = 'WHERE Participant_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForDownloaded_By NVARCHAR(MAX)      
  SET @whereConditionForDownloaded_By = 'WHERE Downloaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForView_Id NVARCHAR(MAX)      
  SET @whereConditionForView_Id = 'WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForAttachment_Id NVARCHAR(MAX)      
  SET @whereConditionForAttachment_Id = 'WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForUploaded_By NVARCHAR(MAX)      
  SET @whereConditionForUploaded_By = 'WHERE Uploaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForModuleBatchInstructor NVARCHAR(MAX)    
  SET @whereConditionForModuleBatchInstructor = 'WHERE Instructor_User_Id IN (' + @userIds + ')'    
  
  DECLARE @whereConditionForEvaluatorUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluatorUserId = 'WHERE Evaluator_User_Id IN (' + @userIds + ')'

  DECLARE @whereConditionForEvaluateeUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluateeUserId = 'WHERE Evaluatee_User_Id IN (' + @userIds + ')'  
      
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)      
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)
  UPDATE Learner_Journeys SET Created_By = @adminUserId WHERE Created_By IN  (SELECT UserId FROM @tblUserIds)
  Update Question_User_Responses SET User_Response_MetaData = JSON_MODIFY(User_Response_MetaData,'$.gradedByUserId',@adminUserId)  Where 
	User_Response_MetaData IS NOT NULL 
	AND User_Response_MetaData <> '' 
	AND ISJSON(User_Response_MetaData) = 1
	AND JSON_VALUE(User_Response_MetaData,'$.gradedByUserId') IN (SELECT UserId FROM @tblUserIds)  
      
      UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)   
	      
      Update Document_Activity_Details SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds); 
      
    DECLARE @SYSTEM_CONFIGURATION INT = 42;
    DECLARE @userLicenseConfig NVARCHAR(500) = (
    SELECT JSON_QUERY(Setting_Value, '$.clientDefaults.userLicenseConfig')
    FROM Application_Settings
    WHERE Setting_Id = @SYSTEM_CONFIGURATION
    );
    DECLARE @lmsCount INT, @lxpCount INT = 0, @trialCount INT = 0, @nolicensedCount INT = 0;
    DECLARE @lmsUdfValue NVARCHAR(10),@lxpUdfValue NVARCHAR(10),@trialUdfValue NVARCHAR(10),@nolicenseUdfValue NVARCHAR(10);

    SELECT @lmsUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
    WHERE LOWER([key]) LIKE 'lms%';
    SELECT @lxpUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
    WHERE LOWER([key]) LIKE 'lxp%';
    SELECT @trialUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
    WHERE LOWER([key]) = 'trial';
    SELECT @nolicenseUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
    WHERE LOWER([key]) = 'no_license_assigned';

    WITH licenseCount AS (
    SELECT Field_Value AS fieldValue, COUNT(1) AS userCount
    FROM User_Meta_Data
    WHERE User_Id IN (SELECT UserId FROM @tblUserIds) AND Field_Id = (SELECT JSON_VALUE(@userLicenseConfig, '$.userLicenceUdfId'))
    GROUP BY Field_Value
    )
    SELECT 
    @lmsCount = COALESCE(MAX(CASE WHEN fieldValue = @lmsUdfValue THEN userCount END), 0),
    @lxpCount = COALESCE(MAX(CASE WHEN fieldValue = @lxpUdfValue THEN userCount END), 0),
    @trialCount = COALESCE(MAX(CASE WHEN fieldValue = @trialUdfValue THEN userCount END), 0),
    @nolicensedCount = COALESCE(MAX(CASE WHEN fieldValue = @nolicenseUdfValue THEN userCount END), 0)
    FROM licenseCount;

    UPDATE Customer_License_Details
    SET License_Consumed = 
    CASE 
    WHEN License_Type = 'LMS' THEN License_Consumed - @lmsCount
    WHEN License_Type = 'LXP' THEN License_Consumed - @lxpCount
    WHEN License_Type = 'Trial' THEN License_Consumed - @trialCount
    WHEN License_Type = 'No_License_Assigned' THEN License_Consumed - @nolicensedCount
    END
    WHERE License_Type IN ('LMS','LXP','Trial','No_License_Assigned');
      
      EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForUser_Id;      
      DELETE FROM Learner_Module_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);       
      
      EXEC InsertToDeletedTable 'Learner_Skill_Analytics',@whereConditionForUser_Id;      
      DELETE FROM Learner_Skill_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

     
   EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForUser_Id;      
      DELETE FROM Module_Nomination_Invitees WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
      EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForUser_Id;      
      DELETE FROM Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
    
      EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForUser_Id;      
      DELETE FROM User_Certificates WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
      
      EXEC InsertToDeletedTable 'Module_Batch_Instructors', @whereConditionForModuleBatchInstructor;    
      DELETE FROM Module_Batch_Instructors WHERE Instructor_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Participant_Activity_Engagement_Analytics',@whereConditionForParticipant_Id;      
      DELETE FROM Participant_Activity_Engagement_Analytics WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Skill_Users_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Skill_Users_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;      
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;      
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;     
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)      
    UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)      
      
    EXEC InsertToDeletedTable 'Feedback_Responses',@whereConditionForUser_Id;      
    DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard_Log',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);          
      
    EXEC InsertToDeletedTable 'Learner_Activity_Analytics',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Learner_Activity_Completion',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Completion WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForUser_Id;      
    DELETE FROM Activity_View_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participant_Answers WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Device_Notification_Register',@whereConditionForUser_Id;      
    DELETE FROM User_Device_Notification_Register WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Content_Download_Log',@whereConditionForDownloaded_By;      
    DELETE FROM User_Content_Download_Log WHERE Downloaded_By IN (SELECT UserId FROM @tblUserIds);      
      
    
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 
	
	DELETE FROM User_Sensitive_Meta_Data WHERE User_Id in (SELECT UserId from @tblUserIds);
      
    EXEC InsertToDeletedTable 'User_Preference',@whereConditionForUser_Id;      
    DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
 EXEC InsertToDeletedTable 'User_Password_History',@whereConditionForUser_Id;      
    DELETE FROM User_Password_History WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
  
 EXEC InsertToDeletedTable 'User_Password_Log',@whereConditionForUser_Id;      
    DELETE FROM User_Password_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    EXEC InsertToDeletedTable 'User_Sessions_Archived',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions_Archived WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
    EXEC InsertToDeletedTable 'User_Product_Permissions',@whereConditionForUser_Id;      
    DELETE FROM User_Product_Permissions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Notifications',@whereConditionForUser_Id;      
    DELETE FROM Notifications WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForView_Id;      
    DELETE FROM BuzzPost_Comments WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Audience WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Assignment_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);     
    DELETE FROM Assignment_Participants_Metadata WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds); 
      
    EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForUser_Id;      
    DELETE FROM Question_User_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForAttachment_Id;      
    DELETE FROM File_Attachment_Pages WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForUploaded_By;      
    DELETE FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds);       
      
 EXEC InsertToDeletedTable 'Password_Reset_Link_Audit_Log',@whereConditionForUser_Id;   
 DELETE FROM Password_Reset_Link_Audit_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForUser_Id;      
    DELETE FROM Journey_Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 

    DELETE FROM Journey_User_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_Transactions',@whereConditionForUser_Id;      
    DELETE FROM Wallet_Transactions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_User_Allocations',@whereConditionForUser_Id;      
    DELETE FROM Wallet_User_Allocations WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'User_Restricted_Devices',@whereConditionForUser_Id;      
    DELETE FROM User_Restricted_Devices WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Learning_Context_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Learning_Context_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
     
    DELETE FROM Metrics_Value WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
   -- Will be removed once we migrated to Metrics 2.0
	IF OBJECT_ID ('Metrics_Summary', 'U') IS NOT NULL
	BEGIN
		DELETE FROM Metrics_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
	END

	DELETE FROM UDF_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

    DELETE FROM Live_Session_To_Entity_Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
     
  -- Coaching Tables --  
  CREATE TABLE #coachingSessions  
  (  
    coachingId INT  
  );  
  
  INSERT INTO #coachingSessions  
  Select Coaching_Id from Coaching_Sessions WHERE Coach_User_Id IN (Select userId from @tblUserIds) OR Coachee_User_Id IN (Select userId from @tblUserIds)  
  
  Delete Coaching_Skill_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Attachments where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Module_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Sessions where  Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  
  
  -- Coaching Tables --  
  
 -----OJT TABLES---  
DELETE FROM OJT_Attempts where Evaluatee_Id in (SELECT UserId FROM @tblUserIds);   
DELETE FROM OJT_Audience_Summary Where Audience_User_Id in (SELECT UserId FROM @tblUserIds);   
Delete from OJT_Durations where Evaluatee_Id in (SELECT UserId FROM @tblUserIds);   
  
-------------OJT Tables ends-------  
  
 --- Evaluations Delete Start    
    
 --- Deleting for Evalutaion Type 1 (Module evaluation), Type 2 (360 degree) ,Type 3 (Standalone) and Type 4 (Journey). We will delete the response since the user no longer available in the system.    
 --- We will delete the response and audience records.    
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluatorUserId;   
 DELETE Evaluation_Responses from    
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);      
    
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluateeUserId;    
 DELETE Evaluation_Responses from    
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (2,5) and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);  
    
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluatorUserId;  
 DELETE Evaluation_Audiences from    
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);      
  
 --Deleting Evaluation Type 2 (360 degree)  
 DELETE Evaluation_Audiences_Import from    
 Evaluation_Audiences_Import inner join Evaluations on Evaluation_Audiences_Import.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type = 2 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds) OR Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds)    
  
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluateeUserId;       
 DELETE Evaluation_Audiences from    
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (2,5) and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);    
  
  
 --- Evaluations Delete End    
 
    --- eSignature audit Delete

  DELETE FROM E_Signature_Audit_Logs WHERE Learner_Id IN (SELECT UserId FROM @tblUserIds);


    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    -- Proctored Tables
    DELETE FROM User_FacialImage WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

   -- Skill Assessment of users table
   DELETE FROM Skill_User_Assessments WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
	
	-- User Skill Proficiency Table
	DELETE FROM User_Skill_Progress WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	
	-- User Career Progression Table
	DELETE FROM User_career_progression WHERE User_Id IN (SELECT UserId FROM @tblUserIds);	


   -- Artifact_Audiences Table
   EXEC InsertToDeletedTable 'Artifact_Audiences',@whereConditionForUser_Id;      
	DELETE FROM Artifact_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);	
  
    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;      
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	select @adminUserId
    
 COMMIT TRANSACTION      
END TRY      
BEGIN CATCH      
 IF(@@TRANCOUNT > 0)      
  ROLLBACK TRANSACTION;      
 THROW      
END CATCH      
      
END

  
GO
---- End of Script 11


/****** Object:  StoredProcedure [dbo].[UpdateUsers]    Script Date: 29-09-2025 06:55:18 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[UpdateUsers]
    @usersJson NVARCHAR(MAX),
    @isPermissionsUpdate BIT,
    @canMapSkillsToUsers BIT,
    @canUpdateSkillMapping BIT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
	    DECLARE @currentTime DATETIME = GETUTCDATE();
		DECLARE @userLicenseUdfId INT;
        DECLARE @invalidPasswordCount INT = 0;
        DECLARE @roleName NVARCHAR(50) = '';
        DECLARE @activeUserStatus INT = 1;
        DECLARE @isCreatorEconomyEnabled BIT;
		DECLARE @permissionIdToDeleteJourney INT = 37;
		DECLARE @permissionIdToConfigAndSequenceJourney INT = 34;

		SELECT @userLicenseUdfId = 
                ISNULL(
                    JSON_VALUE(
                        JSON_QUERY(Setting_Value, '$.clientDefaults'),
                        '$.userLicenseConfig.userLicenceUdfId'
                    ), 
                    -1
                )
        FROM 
            Application_Settings
        WHERE 
            Setting_Id = 42;

	    -- Create a temporary table to track user status changes
        DECLARE @UpdatedUserStatus TABLE (User_Id INT, IsUserStatusChanged BIT);

        -- Create a temporary table to store parsed user data
        DECLARE @UserTemp TABLE (
            UserId INT,
            UserName NVARCHAR(300),
            FirstName NVARCHAR(255),
            LastName NVARCHAR(255),
            ProfileHeadline NVARCHAR(255),
            ProfileDescription NVARCHAR(MAX),
            Password NVARCHAR(1000),
            SaltString NVARCHAR(500),
            MobileNumber NVARCHAR(300),
            UserContexts NVARCHAR(100),
            Email NVARCHAR(300),
            OrganizationalMetaDataFields NVARCHAR(MAX),
            ProductPermissions NVARCHAR(MAX),
            IsPasswordUpdated BIT
        );

        INSERT INTO @UserTemp (UserId, UserName, FirstName, LastName, ProfileHeadline, ProfileDescription, Password, SaltString, MobileNumber, UserContexts, Email, OrganizationalMetaDataFields, ProductPermissions, IsPasswordUpdated)
        SELECT 
            UserId, LTRIM(RTRIM(UserName)), FirstName, LastName, ProfileHeadline, ProfileDescription, Password, SaltString, MobileNumber, UserContexts, Email, OrganizationalMetaDataFields, ProductPermissions, IsPasswordUpdated
        FROM OPENJSON(@usersJson)
        WITH (
            UserId INT '$.UserId',
            UserName NVARCHAR(300) '$.UserName',
            FirstName NVARCHAR(255) '$.FirstName',
            LastName NVARCHAR(255) '$.LastName',
            ProfileHeadline NVARCHAR(255) '$.ProfileHeadline',
            ProfileDescription NVARCHAR(MAX) '$.ProfileDescription',
            Password NVARCHAR(1000) '$.Password',
            SaltString NVARCHAR(500) '$.SaltString',
            MobileNumber NVARCHAR(300) '$.mobileNumber',
            UserContexts NVARCHAR(100) '$.contexts',
            Email NVARCHAR(300) '$.Email',
            OrganizationalMetaDataFields NVARCHAR(MAX) '$.organizationalMetaDataFields' AS JSON,
            ProductPermissions NVARCHAR(MAX) '$.productPermissions' AS JSON,
            IsPasswordUpdated BIT '$.IsPasswordUpdated'
        );

        -- Batch Update Users
        UPDATE u
        SET 
            u.Display_Name = COALESCE(NULLIF(COALESCE(t.FirstName, '') + ' ' + COALESCE(t.LastName, ''), ''), u.Display_Name),
            u.First_Name = COALESCE(NULLIF(t.FirstName, ''), u.First_Name),
            u.Last_Name = COALESCE(NULLIF(t.LastName, ''), u.Last_Name),
            u.User_Status = CASE WHEN u.User_Status = 4 THEN 1 ELSE u.User_Status END,
            u.Updated_On = @currentTime,
            u.Profile_Headline = COALESCE(NULLIF(t.ProfileHeadline, ''), u.Profile_Headline),
            u.Profile_Description = COALESCE(NULLIF(t.ProfileDescription, ''), u.Profile_Description),
            u.Password = COALESCE(NULLIF(t.Password, ''), u.Password),
            u.Salt_String = COALESCE(NULLIF(t.SaltString, ''), u.Salt_String),
            u.Email = COALESCE(NULLIF(t.Email, ''), u.Email),
            u.User_Contexts = COALESCE(NULLIF(t.UserContexts, ''), u.User_Contexts),
            u.Invalid_Password_Count = @invalidPasswordCount,
            u.Role_Name = COALESCE(NULLIF(@roleName, ''), u.Role_Name),
			u.Mobile_Number = COALESCE(NULLIF(t.MobileNumber, ''), u.Mobile_Number)
			OUTPUT inserted.User_Id, 
        CASE WHEN deleted.User_Status <> inserted.User_Status THEN 1 ELSE 0 END AS IsUserStatusChanged
        INTO @UpdatedUserStatus
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Id = t.UserId;

        -- Update password history if password is set and IsPasswordUpdated is true
        UPDATE UPH
        SET UPH.Updated_On = @currentTime
        FROM User_Password_History UPH
        INNER JOIN @UserTemp t
            ON UPH.User_Id = t.UserId
        WHERE UPH.Attribute_Updated = 'Password'
          AND t.IsPasswordUpdated = 1;

        DROP TABLE IF EXISTS #userAttributeChanges;
        DROP TABLE IF EXISTS #userAttributeChangesForCache;
        
        -- Create temporary tables to hold the results
        CREATE TABLE #userAttributeChanges (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        CREATE TABLE #userAttributeChangesForCache (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            FieldType NVARCHAR(100),
            FieldText NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        -- Insert results into the temporary table for userAttributeChanges only when the field value is different
        INSERT INTO #userAttributeChanges (User_Id, FieldId, InitialFieldValue, NewFieldValue, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE userMeta.FieldId != @userLicenseUdfId 
            AND existingMeta.Field_Value != userMeta.FieldValue;


        -- Insert results into the temporary table for userAttributeChangesForCache when fieldText exists and differs
        INSERT INTO #userAttributeChangesForCache (User_Id, FieldId, InitialFieldValue, NewFieldValue, FieldType, FieldText, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            userMeta.FieldType,
            userMeta.FieldText,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue',
                FieldText NVARCHAR(MAX) '$.fieldText',
                FieldType NVARCHAR(100) '$.fieldType'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE userMeta.FieldId != @userLicenseUdfId
            AND existingMeta.Field_Value != userMeta.FieldValue
            AND NULLIF(userMeta.FieldText, '') IS NOT NULL;

        WITH UserMetaDataCTE AS (
            SELECT 
                DISTINCT
                t.UserId,
                userMeta.FieldId, 
                COALESCE(userMeta.FieldValue, '') AS FieldValue, 
                @currentTime AS Updated_On
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
                WITH (
                    FieldId INT '$.fieldId',
                    FieldValue NVARCHAR(MAX) '$.fieldValue'
                ) AS userMeta
            WHERE userMeta.FieldId != @userLicenseUdfId
        )

        -- Update existing records
        UPDATE target
        SET 
            target.Field_Value = source.FieldValue, 
            target.Updated_On = source.Updated_On
        FROM User_Meta_Data target
        INNER JOIN UserMetaDataCTE source
            ON target.User_Id = source.UserId 
            AND target.Field_Id = source.FieldId
        WHERE target.Field_Value != source.FieldValue;


        -- Update User Product Permissions
        IF @isPermissionsUpdate = 1
        BEGIN
            DELETE FROM User_Product_Permissions 
            WHERE User_Id IN (SELECT UserId FROM @UserTemp);

            INSERT INTO User_Product_Permissions (User_Id, User_Role_Permission_Id, Updated_On)
            SELECT 
                t.UserId,
                p.PermissionId, 
                @currentTime
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.ProductPermissions) 
                WITH (PermissionId INT '$.permissionId') AS p
            WHERE NOT EXISTS (
                SELECT 1 
                FROM Admin_User_Data_Access_Restrictions a 
                WHERE a.Admin_User_Id = t.UserId
                AND (p.PermissionId = @permissionIdToDeleteJourney OR p.PermissionId = @permissionIdToConfigAndSequenceJourney)
            );
        END;

        UPDATE up
        SET 
            up.User_Preference = JSON_MODIFY(
                ISNULL(up.User_Preference, '{}'), 
                '$.autoAssignToNewSkills', 
                @canMapSkillsToUsers
            ),
            up.Updated_On = @currentTime
        FROM User_Preference up
        INNER JOIN @UserTemp t
            ON up.User_Id = t.UserId
        WHERE @canUpdateSkillMapping = 1;

    SELECT 
        u.User_Id AS userId, 
        u.User_Name AS userName, 
        u.User_Contexts AS Contexts, 
        u.First_Name AS FirstName, 
        u.Last_Name AS LastName, 
        u.Password, 
    	u.Salt_String AS SaltString,
        u.Display_Name AS UserFullName, 
        u.User_Status AS userStatus, 
        u.Mobile_Number AS mobileNumber,
    	u.Email AS email,
    	u.Organization_Identifier AS dbPointer,
    	u.Profile_Pic AS userImage,
    	ut.OrganizationalMetaDataFields,
    	1 AS notifyUser,
    	ISNULL(usrStatus.IsUserStatusChanged, 0) AS triggerWelcomeEmail,
    	    CASE 
            WHEN EXISTS (
                SELECT 1 
                FROM #userAttributeChanges uac
                WHERE uac.User_Id = u.User_Id
            ) 
            THEN 1 ELSE 0 
        END AS isUserAttributeChanged,
        (
            SELECT 
                ua.*
            FROM #userAttributeChanges ua
            WHERE ua.User_Id = u.User_Id
            FOR JSON AUTO
        ) AS UserAttributeChanges,
        (
            SELECT 
                uac.*
            FROM #userAttributeChangesForCache uac
            WHERE uac.User_Id = u.User_Id
            FOR JSON AUTO
        ) AS UserAttributeChangesForCache
    FROM Users u
    JOIN @UserTemp ut ON u.User_Id = ut.UserId
    LEFT JOIN @UpdatedUserStatus usrStatus 
        ON u.User_Id = usrStatus.User_Id


        COMMIT;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;

GO

---- End of Script 12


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
	@fetchLatestVersions bit = 0,
	@fetchModuleAttributes bit = 0,
	@excludeTimeSpentColumn BIT = 0,
	@isIltDetailedReport BIT = 0,
    @preferredExportUdfFieldsJson NVARCHAR(MAX) = NULL
	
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
--DROP TABLE IF EXISTS #tblMaxModuleVersionIds
--DROP TABLE IF EXISTS #tblModuleVersions
--DROP TABLE IF EXISTS #tblUserBatchesWithDuplicates

--NOTE: hardcoding this as 0 to disable DIS-22560 changes for 2025.1.1b release
SET @excludeTimeSpentColumn = 0

DECLARE @Query AS NVARCHAR(MAX) = null
DECLARE @iltDetailsQuery NVARCHAR(MAX) = null 
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = null 
DECLARE @batchDetailsQuery NVARCHAR(MAX)  = null
DECLARE @OrderByQuery AS NVARCHAR(MAX)  = null
DECLARE @moduleAudienceFilter NVARCHAR(MAX)  = null
DECLARE @iltFilterQuery NVARCHAR(MAX)= ''
DECLARE @timeZone VARCHAR(50)  = null
DECLARE @fullDayHours DECIMAL = null
DECLARE @dateType NVARCHAR(30) = null
DECLARE @moduleDetails NVARCHAR(MAX)  = null
DECLARE @timeSpentDetails NVARCHAR(MAX) = null

DECLARE @classroomSurveyCompletion BIT = null
SET @classroomSurveyCompletion =(SELECT 
									CAST(
											COALESCE(JSON_VALUE(Setting_Value, '$.classroomModuleConfig.completionOnlyOnSurveySubmission'), '0') 
											AS BIT
										)
									FROM Application_Settings 
									WHERE Setting_Id = 44)

DECLARE @ColumnEncrytpionEnabled BIT = null
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @isContentRetirementEnabled BIT = ISNULL((
	SELECT 
		1 
	FROM Application_Settings
	Where setting_id = 33 AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0)


DECLARE @isLXPEssentialsClient BIT = CASE 
	WHEN EXISTS (
        SELECT 1 
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42
        AND value = 'lxp'
    ) 
    THEN 1 
    ELSE 0 
END

DECLARE @isLXPClient BIT = CASE 
    WHEN EXISTS (
        SELECT 1 
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42
        AND value LIKE 'lxp%'
    ) 
    THEN 1 
    ELSE 0 
END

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

DECLARE @selfpaced_Module INT = 1,
		@Live_Module INT = 2,
		@Mooc_Module INT = 3,
		@Classroom_Module INT = 4;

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
DECLARE @selfpacedModuleTerminology_1 VARCHAR(300) = (SELECT TOP 1 SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
DECLARE @liveModuleTerminology_1 VARCHAR(300) = (SELECT TOP 1 SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_live_module' and Language = 'en')
DECLARE @moocModuleTerminology_1 VARCHAR(300) = (SELECT TOP 1 SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_mooc_module' and Language = 'en')
DECLARE @classroomModuleTerminology_1 VARCHAR(300) = (SELECT TOP 1 SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_classroom_module' and Language = 'en')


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
declare @aliasSkillType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillType', '[' + @skillTerminology + ' Type]')

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
SET @applyDateFilterOn = ''
DECLARE @applyDateFilterOnForILT NVARCHAR(max) = ''

IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On' 
	SET @applyDateFilterOnForILT = 'batchEndDate'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
	SET @applyDateFilterOnForILT = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
	SET @applyDateFilterOnForILT = 'batchStartDate'
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) = null
SET @ModuleAudiencesTable =  'Module_Audiences'

IF(@moduleId is null and @moduleIds is null) AND ISNULL(@isReport, 0) = 0
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF @fetchUdfDetails = 1
BEGIN
	IF @preferredExportUdfFieldsJson IS NOT NULL AND ISJSON(@preferredExportUdfFieldsJson) = 1
	BEGIN
		SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ', ','')   
			+ columnName
		FROM (SELECT o.Field_Id, case when o.Field_Type = 'String' then 'Field_Value_' + cast(o.Field_ID as varchar(10)) else 'List_Item_Value_' + cast(o.Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(o.Field_Name,' ','_'),o.Field_Name
		) + ']' as columnName,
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
		SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
			+ columnName
		FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
	END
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
DECLARE @WhereCondition NVARCHAR(MAX) = ''
IF @isReport = 1 OR @fetchModuleAttributes = 1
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
Module_Type INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
Batch_Id INT,
Module_Type INT,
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
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds,@moduleIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds,@moduleIds
END
insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags,@skillIds

IF @inProgress = 1
BEGIN
    SET @fetchIltDetails = 0
	SET @isIltDetailedReport = 0
    DELETE tb
    FROM #tblFilteredModuleIds tb
    JOIN Modules m ON tb.Module_Id = m.Module_Id
    WHERE m.module_Type = 4;
END

IF @moduleType IS NOT NULL AND @moduleType <> 4
BEGIN
   SET @fetchIltDetails = 0
   SET @isIltDetailedReport = 0
END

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

CREATE TABLE #tblUserBatchesWithDuplicates
(
	User_Id INT,
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT
)

DECLARE @isCompletionFilterApplied BIT = 0
IF(@isComplete is not null or @inProgress is not null or @notStarted is not null or @fromTimePeriod is not null or @toTimePeriod is not null)
BEGIN
  SET @isCompletionFilterApplied = 1
END

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

SET @iltFilterQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	Attendance_status as attendance,
	batchStatus,
	batchStartDate, 
	batchEndDate
	from
	Classroom_Module_Users where Module_Id =  Module_Audiences.Module_Id and User_Id =  Module_Audiences.User_Id ' + IIF(@isClassroomModulesExists = 1 AND ISNULL(@isReport, 0) = 0, ' and Batch_Id = mb.Batch_Id', '') + '
) iltDetails '

SET @moduleAudienceFilter =
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
        ' where '
        + IIF(@isComplete is not null OR @datePeriodType = 1, '( ' + IIF(@fetchIltDetails = 1,'(modules.module_type = 4 and (iltDetails.attendance = ''present'' AND batchStatus = 3)) OR ',' ') +'   
			  (modules.module_type <> 4 AND Is_Complete = 1 and Completion_Percentage > 0)) and','')
        + IIF(@inProgress is not null, '(Is_Complete = 0 and ((Completion_Percentage > 0 and  Completion_Percentage < 100) or started_on is not null)) and','')
        + IIF(@notStarted is not null, '( ' + IIF(@fetchIltDetails = 1,'(modules.module_type = 4 and (iltDetails.attendance = ''absent'')) OR ','') + ' (modules.module_type <> 4 and Is_Complete = 0 and Completion_Percentage = 0 and started_on is null)) and','')
        + IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
        + IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
		+ IIF(@fromTimePeriod IS NOT NULL AND @toTimePeriod IS NOT NULL AND ISNULL(@datePeriodType, 0) = 0, '
			(
				' + IIF(@fetchIltDetails = 1, 
					'(modules.module_Type = 4 AND (
					(batchStartDate BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''' OR batchEndDate BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''')
					OR (batchStartDate <= ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND batchEndDate >= ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''')
					)) OR ', '') 
				+ '(modules.module_type <> 4 AND (
					Published_On BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''' 
					OR Completed_On BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''' 
					OR Last_Accessed_On BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''')) 
			) AND ', '') 
		+ IIF(@fromTimePeriod IS NOT NULL AND @toTimePeriod IS NULL AND ISNULL(@datePeriodType, 0) = 0, '
        (
            (' 
            + IIF(@fetchIltDetails = 1, 'modules.module_Type = 4 AND (''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' BETWEEN batchStartDate AND batchEndDate)) 
            )) OR ', '') + '
            (modules.module_type <> 4 AND (
                Published_On BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''' 
                OR Completed_On BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''' 
                OR Last_Accessed_On BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + '''))
        )) AND ', '') +
        IIF(@toTimePeriod IS NOT NULL AND @fromTimePeriod IS NULL AND ISNULL(@datePeriodType, 0) = 0, '
        (
            ' + IIF(@fetchIltDetails = 1,'(modules.module_Type = 4 AND (''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''' BETWEEN batchStartDate AND batchEndDate)) 
            OR ' ,'') + '
            (modules.module_Type <> 4 AND (
                Published_On <= ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''' 
                OR Completed_On <= ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''' 
                OR Last_Accessed_On <= ''' + CAST(@toTimePeriod AS VARCHAR(100)) + '''))
        ) AND ', '') 
        + IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
        (    
				(
					modules.module_type <> 4 AND (' + @applyDateFilterOn + ' >= ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' 
					AND ' + @applyDateFilterOn + ' <= ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''')
				) 
				 '+ IIF(@fetchIltDetails = 1, 'OR 
				(
					modules.module_type = 4 
					AND (' + @applyDateFilterOnForILT + ' >= ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' 
					AND ' + @applyDateFilterOnForILT + ' <= ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''')
				)','') + '
		)
        and ','')
        + IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
        (
            (
				 modules.module_type <> 4 
				 AND ' + @applyDateFilterOn + ' >= ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + '''
			) 
			'+ IIF(@fetchIltDetails = 1, 'OR 
			(
				modules.module_type = 4 
				AND ' + @applyDateFilterOnForILT + ' >= ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + '''
			)','') + '
        )
        and ','')
        + IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
        (
                (
					modules.module_type <> 4 
					AND ' + @applyDateFilterOn + ' <= ''' + CAST(@toTimePeriod AS VARCHAR(100)) + '''
				) 
				'+ IIF(@fetchIltDetails = 1, 'OR 
				(
					modules.module_type = 4 
					AND ' + @applyDateFilterOnForILT + ' <= ''' + CAST(@toTimePeriod AS VARCHAR(100)) + '''
				)','') + '
        ) and ','')
)
else
''
end

IF(@isClassroomModulesExists = 1)
BEGIN
    SET @WhereCondition = 'WHERE 1=1 '

    IF @isComplete IS NOT NULL
    BEGIN
        SET @WhereCondition = @WhereCondition + ' AND cmu.Attendance_Status = ''present'' AND mb.batch_Status = 3'
    END

    IF @notStarted IS NOT NULL
    BEGIN
        SET @WhereCondition = @WhereCondition + ' AND cmu.Attendance_Status = ''absent'''
    END

    IF @moduleFromDate IS NOT NULL
    BEGIN
        SET @WhereCondition = @WhereCondition + ' AND Published_On >= ''' + CAST(@moduleFromDate AS VARCHAR(100)) + ''''
    END

    IF @moduleToDate IS NOT NULL
    BEGIN
        SET @WhereCondition = @WhereCondition + ' AND Published_On <= ''' + CAST(@moduleToDate AS VARCHAR(100)) + ''''
    END

    IF @fromTimePeriod IS NOT NULL
    BEGIN
        SET @WhereCondition = @WhereCondition + ' AND mb.batch_Start_Date >= ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''''
    END

    IF @fromTimePeriod IS NOT NULL AND @toTimePeriod IS NOT NULL
    BEGIN
        SET @WhereCondition = @WhereCondition + ' AND (mb.batch_Start_Date BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''' OR mb.batch_End_Date BETWEEN ''' + CAST(@fromTimePeriod AS VARCHAR(100)) + ''' AND ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''')'
    END

    IF @fromTimePeriod IS NULL AND @toTimePeriod IS NOT NULL
    BEGIN
        SET @WhereCondition = @WhereCondition + ' AND mb.batch_End_Date <= ''' + CAST(@toTimePeriod AS VARCHAR(100)) + ''''
    END
END


IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 1)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id and mb.Batch_Status <> 1
	'+IIF(@isComplete = 1 OR @notStarted = 1, 'JOIN classroom_module_Users cmu on cmu.Module_Id = mb.module_Id and cmu.batch_Id = ma.Audience_Batch_Id' ,'') + '
	' + @WhereCondition + ' 
	'
	EXEC(@Query)
END

IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 0)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,mam.batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Status <> 1
	' + IIF(@isComplete = 1 OR @notStarted = 1, ' JOIN classroom_module_Users cmu ON cmu.Module_Id = mb.module_Id AND cmu.batch_Id = mb.batch_Id', '') + ' 
	JOIN Module_Audience_Metadata mam ON mam.User_Id = #tblFilteredUserIds.User_Id
	' + @WhereCondition + ' 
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
		CASE 
                    WHEN Module_Type = 1 THEN @selfpacedModuleTerminology_1
                    WHEN Module_Type = 2 THEN @liveModuleTerminology_1
                    WHEN Module_Type = 4 THEN @classroomModuleTerminology_1
					WHEN Module_Type = 3 THEN @moocModuleTerminology_1
        END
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

SET @timeSpentDetails = 
    CASE 
        WHEN ISNULL(@excludeTimeSpentColumn,0) = 0 
        THEN 
            N' case
                when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
                '+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
                    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)')+
                'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
                else null end as ' + @aliasEstimatedDuration + ',
                case
                when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time))
                when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
                when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
                '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4  then CONVERT(varchar(20),NULLIF(dbo.GetActualTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id),0))',
                    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
                'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent)
                when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
                else null end as ' + @aliasTimeSpent + ','
        ELSE ''
    END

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
+ IIF(@fetchIltDetails = 1 AND ISNULL(@isIltDetailedReport, 0) = 0, 'Module_Name + CASE WHEN (Batch_Name is not null) then ''-'' + Batch_Name else '''' end', 'Module_Name') + ' as ' + @aliasModuleName + ', ' 
+ IIF( @isVersionEnabled = 1 AND ( @moduleType IS NULL OR @moduleType = @selfPaced_Module),'Modules.Version_Number as '+ @aliasVersionNumber + ', ' , ' ' ) +
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', ' 
+IIF(ISNULL(@isReport,0) = 0,'Modules.Module_Cost as '+ @aliasModuleCost + ', ' , '') +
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
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL AND ISNULL(@excludeTimeSpentColumn,0) = 0, 
' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),CAST((2 * Module_Est_Time) AS DECIMAL(18, 2))) 
 when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
 '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4  then CONVERT(varchar(20),NULLIF(dbo.GetActualTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id),0))',
	'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
 'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent) 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
 else null end as ' + @aliasTimeSpent + ', ','')
 +IIF(ISNULL(@fetchModuleSpecificDetails,0) = 0 AND ISNULL(@fetchActivityAnalytics,0) = 0  AND @isMyPeopleReport = 1 AND ISNULL(@excludeTimeSpentColumn,0) = 0,''+@timeSpentDetails +'','')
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
													iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND ('''+CAST(@classroomSurveyCompletion AS NVARCHAR) + ''' <> ''1'' OR (iltDetails.survey = ''NA'' OR iltDetails.survey = ''Submitted''))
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
Skill_Name as ' + @aliasSkillName  +
IIF((@isLXPClient = 1 AND ISNULL(@isReport,0) = 1),
    ', CASE  
        WHEN Programs.Program_type = 2 AND (' + IIF(@isLXPEssentialsClient = 1, 
                          'ISNULL(sums.Is_Skill_Driven_Enrolment, 1) <> 0', 
                          '1=1') + ')   THEN
            CASE
                WHEN sums.Is_User_Self_Enrolled = 0 THEN ''' + 
                    CASE
                        WHEN @isLXPEssentialsClient = 1 THEN 'Company-assigned' 
                        ELSE 'Role based' 
                    END + '''
				WHEN sums.Is_User_Self_Enrolled = 1 AND sums.Meta_Data IS NOT NULL AND sums.Meta_Data <> ''''
					AND ISJSON(sums.Meta_Data) > 0 AND JSON_Value(sums.Meta_Data,''$.isCareerBased'') = CAST(1 as bit)
					THEN ''Career based'' -- CAREER BASED
                ELSE ''' + 
                    CASE 
                        WHEN @isLXPEssentialsClient = 1 THEN 'Self-assigned' 
                        ELSE 'Interest based' 
                    END + '''
            END
        ELSE ''-''
     END AS ' + @aliasSkillType , '') + '
' + IIF(@fetchAssesmentDetail = 1, ',ISNULL(#tblModuleAssesmentCount.Assesment_Count,0) as ' + @aliasAssesmentCount + ''+IIF(@isLearnerLevelReport = 0,', ISNULL(PassCount,0) as ' + @aliasPassCount + '',' ')+', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@isIltDetailedReport = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial +  
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner 
+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',', Instructors, InstructorIds as '+@aliasInstructorUserIds)
,'') + '
' + IIF(@isIltDetailedReport = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@isIltDetailedReport = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@isIltDetailedReport = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
+ ', SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1 AND @UdfSummaryColumnName <> '', ', ' + @UdfSummaryColumnName,'') + '
' + IIF(((@isReport = 1 OR @fetchModuleAttributes = 1) AND @isLearnerLevelReport = 0 ) AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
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
	batchStartDate, 
	batchEndDate,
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
IF @isClassroomModulesExists = 1
BEGIN
    SET @iltFilterQuery = REPLACE(@iltFilterQuery,'mb.Batch_Id','#tblUserBatches.batch_id')
END

IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12', 'EncryptionTest','DisprzIndiaEncrypted')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id, Module_Type, TotalCount
	from
	(
		SELECT
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		Modules.Module_Type as Module_Type,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		inner join Modules ON Modules.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.Module_Id = #tblFilteredModuleIds.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id', '') + '
		'+REPLACE(@iltFilterQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') +'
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
	select User_Id,Module_Id,Batch_Id,Module_Type,TotalCount from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		Modules.Module_Type as Module_Type,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','')
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
		LEFT JOIN #tblModuleAssesmentCount on '+@ModuleAudiencesTable+'.Module_ID = #tblModuleAssesmentCount.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID  
		INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' 
		END+'
		'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId','SkillName'))
		BEGIN
			SET @Query = @Query + ' INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		                     INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
			       LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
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
		REPLACE(@iltFilterQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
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



        Select MAM.module_Id as moduleId,MAM.User_Id as userId,MAM.Batch_Id as batchId
		INTO #tblModuleAudienceBatchMeta
		from #tblFilteredModuleAndUserIds tbl 
		JOIN Module_Audience_metadata MAM  on tbl.User_Id = MAM.user_Id and tbl.Module_Type = 4



IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT mud.User_Id, u.User_Status 
	FROM #tblFilteredModuleAndUserIdsWithDuplicates mud
	INNER JOIN Users u ON mud.User_Id = u.User_Id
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
' + IIF(@isReport = 1 OR @fetchModuleAttributes = 1, 'LEFT JOIN #tblModuleAttributes on  ' + @ModuleAudiencesTable + '.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@isLXPClient = 1 AND ISNULL(@isReport,0) = 1, 'LEFT JOIN Skill_Users_Mapping sums on sums.Skill_Id = Skills.Skill_Id AND sums.User_Id =  Users.User_Id AND sums.User_Context_Id = 2 ','')+ '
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

IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12', 'EncryptionTest','DisprzIndiaEncrypted')) and ISNULL(@isJourneyFlow, 0) = 0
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


---- End of Script 13


/****** Object:  StoredProcedure [dbo].[BulkInsertUserDefinedFieldsFromJsonInput]    Script Date: 20-02-2025 12:57:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[BulkInsertUserDefinedFieldsFromJsonInput]
    @userIds NVARCHAR(MAX),  -- Accepts a list of user IDs (including 0 for creation)
    @inputJson NVARCHAR(MAX) -- JSON input containing user-defined fields
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Temporary table to store UDF details
        CREATE TABLE #tblUdfDetails
        (
            userId INT,
            userName NVARCHAR(300),  
            fieldId INT,
            fieldName NVARCHAR(300),
            fieldType NVARCHAR(100),
            fieldValue NVARCHAR(300),
            listItemId NVARCHAR(300),
            fieldText NVARCHAR(300)
        );

        -- Temporary table for storing inserted list item IDs
        CREATE TABLE #insertedListItemIds
        (
            fieldId INT,
            listItemId INT,
            listItemValue NVARCHAR(1000)
        );

        -- Temporary table for fetching existing UDF values for given userIds
        CREATE TABLE #tblUserUdfs
        (
            fieldId INT,
            fieldName NVARCHAR(300),
            fieldValue NVARCHAR(300),
            fieldType NVARCHAR(100),
            userId INT
        );

        -- Fetch existing UDF values for provided userIds
        INSERT INTO #tblUserUdfs
        EXEC GetUserUdfDetails @userIds;

        -- Parse JSON input and insert UDF details
        INSERT INTO #tblUdfDetails (userId, userName, fieldId, fieldName, fieldType, fieldValue, listItemId)
        SELECT 
            j.[userId],  
            j.[userName],  
            omdd.Field_Id, 
            f.fieldName, 
            omdd.Field_Type, 
            f.fieldValue,
            CASE 
                WHEN ISNULL(f.fieldValue, '') = '' THEN ''
                WHEN omdd.Field_Type = 'List' THEN CAST(udflm.List_Item_Id AS NVARCHAR(300))
                ELSE NULL
            END
        FROM OPENJSON(@InputJson)
		WITH (
		    userId INT '$.userId',
		    userName NVARCHAR(255) '$.userName',
		    organizationMetaFields NVARCHAR(MAX) AS JSON
		) AS j
		CROSS APPLY OPENJSON(j.organizationMetaFields)
        WITH 
        (
            fieldId INT '$.fieldId',
            fieldName NVARCHAR(300) '$.fieldName',
            fieldType NVARCHAR(300) '$.fieldType',
            fieldValue NVARCHAR(300) '$.fieldValue'
        ) AS f
        LEFT JOIN Organisation_Meta_Data_Definitions omdd
            ON omdd.Field_ID = f.fieldId 
            OR RTRIM(LTRIM(omdd.Field_Name)) = RTRIM(LTRIM(f.fieldName))
        LEFT JOIN User_Defined_Fields_List_Master udflm
            ON udflm.Field_Id = omdd.Field_Id 
            AND RTRIM(LTRIM(udflm.List_Item_Value)) = RTRIM(LTRIM(f.fieldValue))
            AND omdd.Field_Type = 'List';

        -- Validate UDF details, raise error if any fieldId is NULL
        IF EXISTS (SELECT 1 FROM #tblUdfDetails WHERE fieldId IS NULL)
        BEGIN
            RAISERROR ('User defined field doesn''t exist', 11, -1);
        END;


        -- Insert missing List Item IDs
        BEGIN TRY
			INSERT INTO User_Defined_Fields_List_Master (Field_ID, List_Item_Value, Updated_On)
				SELECT DISTINCT fieldId, RTRIM(LTRIM(fieldValue)), GETUTCDATE()
				FROM #tblUdfDetails AS src
				WHERE fieldType = 'List' 
				AND listItemId IS NULL
				AND NOT EXISTS (
					SELECT 1 FROM User_Defined_Fields_List_Master AS target 
					WHERE target.Field_ID = src.fieldId 
					AND target.List_Item_Value = RTRIM(LTRIM(src.fieldValue))
				);
		END TRY
		BEGIN CATCH 
            -- Ignore duplicate key insertion error
			IF ERROR_NUMBER() NOT IN (2601, 2627)
				THROW;
		END CATCH

        -- Update UDF details with new List Item IDs
        UPDATE #tblUdfDetails
        SET listItemId = ulm.List_Item_Id,
            fieldText = ulm.List_Item_Value
        FROM #tblUdfDetails udf
        INNER JOIN User_Defined_Fields_List_Master ulm
        ON udf.fieldId = ulm.Field_ID 
        AND RTRIM(LTRIM(udf.fieldValue)) = ulm.List_Item_Value
        WHERE udf.listItemId IS NULL;


         --Return final UDF details as JSON
        SELECT 
            u.userId,
            u.userName,
            (
                SELECT 
                    o.Field_ID AS fieldId,
                    o.Field_Name AS fieldName,
                    o.Field_Type AS fieldType,
                    ISNULL(
                        CASE 
                            WHEN o.Field_Type = 'String' THEN 
                                ISNULL(
                                    (SELECT TOP 1 fieldValue 
                                     FROM #tblUdfDetails d 
                                     WHERE d.fieldId = o.Field_Id 
                                     AND ( (u.userId > 0 AND d.userId = u.userId) 
                                            OR (ISNULL(u.userId, 0) = 0 AND d.userName = u.userName) )
                                    ),
                                    (SELECT TOP 1 fieldValue 
                                     FROM #tblUserUdfs udfs 
                                     WHERE udfs.fieldId = o.Field_ID 
                                     AND ( (u.userId > 0 AND udfs.userId = u.userId) 
                                            OR (ISNULL(u.userId, 0) = 0 AND udfs.userId = u.userId) )
                                    )
                                )
                            ELSE 
                                ISNULL(
                                    (SELECT TOP 1 listItemId 
                                     FROM #tblUdfDetails d 
                                     WHERE d.fieldId = o.Field_Id 
                                     AND ( (u.userId > 0 AND d.userId = u.userId) 
                                            OR (ISNULL(u.userId, 0) = 0 AND d.userName = u.userName) )
                                    ),
                                    (SELECT TOP 1 List_Item_Id 
                                     FROM User_Defined_Fields_List_Master udfm
                                     INNER JOIN #tblUserUdfs udfs 
                                     ON udfm.Field_Id = udfs.fieldId 
                                     AND udfm.List_Item_Value = udfs.fieldValue
                                     WHERE udfs.fieldId = o.Field_ID 
                                     AND ( (u.userId > 0 AND udfs.userId = u.userId) 
                                            OR (ISNULL(u.userId, 0) = 0 AND udfs.userId = u.userId) )
                                    )
                                )
                        END, ''
                    ) AS fieldValue,
                    ISNULL(
                        (SELECT TOP 1 fieldValue 
                         FROM #tblUserUdfs udfs 
                         WHERE udfs.fieldId = o.Field_ID 
                         AND ( (u.userId > 0 AND udfs.userId = u.userId) 
                                OR (ISNULL(u.userId, 0) = 0 AND udfs.userId = u.userId) )
                        ), ''
                    ) AS fieldText, 
                    o.Is_Mandatory AS isMandatory
                FROM Organisation_Meta_Data_Definitions o
                LEFT JOIN #tblUdfDetails d 
                    ON o.Field_ID = d.fieldId 
                    AND ( (u.userId > 0 AND d.userId = u.userId) 
                          OR (ISNULL(u.userId, 0) = 0 AND d.userName = u.userName) )
        LEFT JOIN #tblUserUdfs udfs ON o.Field_ID = udfs.fieldId AND udfs.userId = u.userId
                WHERE o.Field_ID IS NOT NULL
                FOR JSON PATH
            ) AS organizationMetaFields
        FROM #tblUdfDetails u
        GROUP BY u.userId, u.userName;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
---- End of Script 14


/****** Object:  View [dbo].[Skill_Master_Modules_Accessibility_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[Skill_Master_Modules_Accessibility_View] AS


WITH cteTrainerUsers AS
(
	SELECT user_Id FROM Users WHERE User_Contexts LIKE '%1%' -- SKILL_MASTER
)

--SELF PACED
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join cteTrainerUsers U
Where not exists (select 1 from Module_Audiences MA 
JOIN Modules on MA.Module_ID = Modules.Module_ID
Where M.Module_ID = MA.Module_ID 
and MA.User_Id = U.User_Id
AND Modules.Module_Author <> U.User_Id)

-- view/add/publish self paced
and M.Module_Type = 1
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID 
				and (UR.User_Role_Permission_Id = 27 OR UR.User_Role_Permission_Id = 31) 
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID 
				and (UR.User_Role_Permission_Id = 27 OR UR.User_Role_Permission_Id = 31) 
		)
		and exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 2
		)
		and ( M.Module_Author = U.User_Id or not exists 
			(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
	)
)

union

-- MOOC
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join cteTrainerUsers U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add mooc
and M.Module_Type = 3
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 28
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 28
		)
		and exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 16
		)
		and ( M.Module_Author = U.User_Id or not exists 
			(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
	)
)

union

-- LIVE
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join cteTrainerUsers U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)
-- view/add live
and M.Module_Type = 2
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 29
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 29
		)
		and 
		( 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 13
				)
				and ( M.Module_Author = U.User_Id or not exists 
					(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 14
				)
				and (
					exists (select 1 from Module_Trainers_View 
						Where Trainer_Type = 'presenter' and Trainer_Id = U.User_Id and M.Module_ID = Module_Id)
				)
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 15
				)
				and (
					exists (select 1 from Module_Trainers_View 
						Where Trainer_Type = 'moderator' and Trainer_Id = U.User_Id and M.Module_ID = Module_Id)
				)
			)
		)
	)
)

union

-- CLASSROOM
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join cteTrainerUsers U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add classroom
and M.Module_Type = 4
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and (UR.User_Role_Permission_Id = 30 OR UR.User_Role_Permission_Id = 32 OR UR.User_Role_Permission_Id = 155 OR UR.User_Role_Permission_Id = 156)
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 30
		)
		and 
		( 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 25
				)
				and ( M.Module_Author = U.User_Id or not exists 
					(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 26
				)
				and (
					exists (select 1 from Module_Batch_Instructors 
						Where Instructor_User_Id = U.User_Id and Module_Id = M.Module_ID)
				)
			)
		)
	)
)
GO
---- End of Script 15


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
	@journeyLaunchDateFilter NVARCHAR(Max) = null,
	@skillId INT = 0,
	@moduleId INT = 0,
	@teamFilterIds nvarchar(MAX)= null,
	@moduleIds NVARCHAR(MAX) = NULL
AS
BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblJourneyLaunchDateFilter
--DROP TABLE IF EXISTS #tblUserGroupsIds

SET @firstName =  REPLACE(@firstName,'''','''''')
SET @lastName =  REPLACE(@lastName,'''','''''')
SET @userName =  REPLACE(@userName,'''','''''')
SET @email =  REPLACE(@email,'''','''''')
SET @searchText =  REPLACE(@searchText,'''','''''')
SET @udfFilterJson =  REPLACE(@udfFilterJson,'''','''''')


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @UdfFilterQuery AS NVARCHAR(MAX)
DECLARE @isLaunchedDateFilterAvailable AS INT
SET @isLaunchedDateFilterAvailable = 0


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

CREATE TABLE #tblUserGroupsIds
	(
	userId INT
	)

IF @teamFilterIds IS NOT NULL AND @teamFilterIds <> '[]'
	BEGIN
		INSERT INTO #tblUserGroupsIds 
		SELECT Member_Id from 
		(Select [value] as TeamId FROM OPENJSON(@teamFilterIds)) userGroupsTeamId
		JOIN Team_Members TM ON TM.Team_Id = userGroupsTeamId.TeamId
		JOIN Teams T on T.Team_Id = TM.Team_Id
		Where TM.Member_Status = 2
		and TM.Member_Role = 1
	END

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

IF @adminUserId is not null AND (@userId IS NULL OR @adminUserId <> @userId) AND (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0 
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

IF @teamFilterIds IS NOT NULL AND @teamFilterIds <> '[]'
BEGIN
		DELETE #tblFilteredUserIds FROM #tblFilteredUserIds
		LEFT JOIN #tblUserGroupsIds ON #tblUserGroupsIds.userId = #tblFilteredUserIds.User_Id
		WHERE  #tblUserGroupsIds.userId is null;			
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

IF (@moduleId IS NOT NULL AND @moduleId > 0) OR (@moduleIds IS NOT NULL AND LEN(@moduleIds) > 0) 
BEGIN	
    WITH CombinedModuleIds AS (
    SELECT TRY_CAST(@moduleId AS INT) AS Module_ID
    WHERE @moduleId IS NOT NULL AND @moduleId > 0

    UNION 

    SELECT TRY_CAST(value AS INT) AS Module_ID
    FROM STRING_SPLIT(@moduleIds, ',')
    WHERE @moduleIds IS NOT NULL AND LEN(@moduleIds) > 0
      AND TRY_CAST(value AS INT) IS NOT NULL
    )

	
	DELETE F
	FROM #tblFilteredUserIds F
	WHERE NOT EXISTS (
		SELECT 1
		FROM Module_Audiences MA
		JOIN CombinedModuleIds MI ON MA.Module_ID = MI.Module_ID
		WHERE F.User_Id = MA.User_Id
	);
		
END	



IF ((@moduleId IS NULL OR @moduleId = 0 AND (@moduleIds IS NULL OR LEN(@moduleIds) = 0))) AND (@skillId IS NOT NULL AND @skillId > 0)
BEGIN

	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	LEFT JOIN Skill_Users_Mapping ON #tblFilteredUserIds.User_Id = Skill_Users_Mapping.User_Id
	AND Skill_Users_Mapping.Skill_Id = @skillId AND Skill_Users_Mapping.User_Context_Id = 2-- Learner User_Context_Id 
	WHERE  
	Skill_Users_Mapping.User_Id IS NULL
END

select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where (User_Status != 2 or ISNULL(@includeInActiveUsers,0) = 1) and (Users.Is_Archived is null or Users.Is_Archived <> 1)

END

GO

---- End of Script 16


/****** Object:  StoredProcedure [dbo].[FilterUserIdsForEncryptedDB]    Script Date: 22-08-2022 2.05.26 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[FilterUserIdsForEncryptedDB]
	@udfFilterJson NVARCHAR (MAX), 
	@managerId INT,
	@managerTypeId INT, 
	@fetchNestedReportees BIT, 
	@userId INT,
	@adminUserId INT, 
	@firstName NVARCHAR (100), 
	@lastName NVARCHAR (100),
	@userName NVARCHAR (150),
	@email NVARCHAR (150), 
	@userContexts NVARCHAR (50),
	@userStatus INT, 
	@journeyId INT, 
	@includeInActiveUsers BIT, 
	@searchText NVARCHAR (150), 
	@journeyIds VARCHAR (MAX)=NULL, 
	@additionalFilterQuery NVARCHAR (MAX)=NULL, 
	@userIds NVARCHAR (MAX)=NULL, 
	@journeyLaunchDateFilter NVARCHAR (MAX)=NULL,
	@skillId INT = 0,
	@moduleId INT = 0,
	@teamFilterIds nvarchar(MAX)= null,
    @moduleIds NVARCHAR(MAX) = NULL
AS
BEGIN
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @UdfFilterQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @isLaunchedDateFilterAvailable AS INT = NULL;
    DECLARE @userFilterApplied AS BIT = NULL;
    SET @isLaunchedDateFilterAvailable = 0;
    CREATE TABLE #tblFilteredUserIds (
        User_Id INT
    );

	CREATE TABLE #tblUserGroupsIds
	(
	userId INT
	)

	IF @teamFilterIds IS NOT NULL AND @teamFilterIds <> '[]'
		BEGIN
			INSERT INTO #tblUserGroupsIds 
			SELECT Member_Id from 
			(Select [value] as TeamId FROM OPENJSON(@teamFilterIds)) userGroupsTeamId
			JOIN Team_Members TM ON TM.Team_Id = userGroupsTeamId.TeamId
			JOIN Teams T on T.Team_Id = TM.Team_Id
			Where TM.Member_Status = 2
			and TM.Member_Role = 1
		END

    CREATE TABLE #tblJourneyLaunchDateFilter (
        learnerLaunchedDate DATE
    );
    IF @journeyLaunchDateFilter IS NOT NULL
       AND ISJSON(@journeyLaunchDateFilter) > 0
        BEGIN
            INSERT INTO #tblJourneyLaunchDateFilter
            SELECT value AS learnerLaunchedDate
            FROM   OPENJSON (@journeyLaunchDateFilter);
            SET @isLaunchedDateFilterAvailable = (SELECT count(1)
                                                  FROM   #tblJourneyLaunchDateFilter);
        END
    DECLARE @filteredUserId AS INT = NULL;
    IF @userName IS NOT NULL
       OR @email IS NOT NULL
        BEGIN
            SET @filteredUserId = (SELECT TOP 1 User_Id
                                   FROM   Users
                                   WHERE  User_Name = @userName
                                          OR Email = @email);
            SET @userFilterApplied = 1;
        END
    IF @filteredUserId IS NULL
       AND @searchText IS NOT NULL
        BEGIN
            SET @filteredUserId = (SELECT TOP 1 User_Id
                                   FROM   Users
                                   WHERE  User_Name = @searchText);
            SET @userFilterApplied = 1;
        END
    SET @Query = '';
    DECLARE @managerUserStatus AS INT = NULL;
    IF @managerId IS NOT NULL
       AND @managerTypeId IS NOT NULL
        BEGIN
            SET @managerUserStatus = (SELECT User_Status
                                      FROM   Users
                                      WHERE  User_Id = @managerId);
            IF ISNULL(@fetchNestedReportees, 0) = 0
                BEGIN
                    SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)';
                END
            ELSE
                BEGIN
                    SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + CAST (@managerId AS VARCHAR (10)) + ' and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + '
			and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                END
        END
    ELSE
        IF @managerId IS NOT NULL
            BEGIN
                SET @managerUserStatus = (SELECT User_Status
                                          FROM   Users
                                          WHERE  User_Id = @managerId);
                IF ISNULL(@fetchNestedReportees, 0) = 0
                    BEGIN
                        SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)';
                    END
                ELSE
                    BEGIN
                        SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + CAST (@managerId AS VARCHAR (10)) + '
			and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                    END
            END
        ELSE
            IF @managerTypeId IS NOT NULL
                BEGIN
                    SET @managerUserStatus = (SELECT User_Status
                                              FROM   Users
                                              WHERE  User_Id = @managerId);
                    IF ISNULL(@fetchNestedReportees, 0) = 0
                        BEGIN
                            SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)';
                        END
                    ELSE
                        BEGIN
                            SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + '
			and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                        END
                END
    IF @udfFilterJson IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SELECT @UdfFilterQuery = ISNULL(@UdfFilterQuery + ' UNION ALL ', '') + filterQuery
            FROM   (SELECT 'select 
		distinct User_Id 
		from UDF_Summary 
		where ' + CASE WHEN fieldValue IS NULL THEN 'Field_Value_' + CAST (fieldId AS VARCHAR (10)) + ' is null ' ELSE 'Field_Value_' + CAST (fieldId AS VARCHAR (10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue, 'null') + ''','','') ' + ')' END AS filterQuery
                    FROM   OPENJSON (@udfFilterJson) WITH (fieldId NVARCHAR (20) '$.fieldId', fieldValue NVARCHAR (300) '$.fieldValue') AS udfFilter
                           INNER JOIN
                           Organisation_Meta_Data_Definitions
                           ON udfFilter.fieldId = Organisation_Meta_Data_Definitions.Field_ID) AS filters;
            IF ISNULL(@UdfFilterQuery, '') <> ''
                BEGIN
                    DECLARE @udfFilterCount AS INT = (SELECT count(1)
                                                      FROM   OPENJSON (@udfFilterJson));
                    SET @UdfFilterQuery = 'select User_Id from
								(
								' + @UdfFilterQuery + '
								)a group by User_Id having count(1) = ' + CAST (@udfFilterCount AS VARCHAR (5));
                    SET @Query = @Query + @UdfFilterQuery;
                END
        END
    IF @userId IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'select ' + CAST (@userId AS VARCHAR (10)) + ' as User_Id';
        END
    IF @adminUserId IS NOT NULL  AND (@userId IS NULL OR @adminUserId <> @userId)
       AND (SELECT COUNT(User_Id)
            FROM   GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + CAST (@adminUserId AS VARCHAR (10)) + ')';
        END
    IF (@userIds <> ''
        AND @userIds IS NOT NULL)
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT value as User_Id from string_split(''' + @userIds + ''','','')';
        END
    IF @userContexts IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT User_Id from Users where ISJSON(User_Contexts) = 1 
	and  
	exists
	(
		select
		1
		from
		OPENJSON(User_Contexts,''$'') as userContext INNER JOIN OPENJSON(''' + @userContexts + ''',''$'') as filterUserContext  on userContext.value = filterUserContext.value
	)
	';
        END
    IF @userStatus IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT User_Id from Users where User_Status = ' + CAST (@userStatus AS VARCHAR (1));
        END
    IF @additionalFilterQuery IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + @additionalFilterQuery;
        END
    IF @Query <> ''
        BEGIN
            SET @Query = REPLACE(@Query, '{insertQuery}', 'insert into #tblFilteredUserIds ');
            EXECUTE (@Query);
        END
    ELSE
        BEGIN
            INSERT INTO #tblFilteredUserIds
            SELECT User_Id
            FROM   Users;
        END

	IF @teamFilterIds IS NOT NULL AND @teamFilterIds <> '[]'
		BEGIN
				DELETE #tblFilteredUserIds FROM #tblFilteredUserIds
		LEFT JOIN #tblUserGroupsIds ON #tblUserGroupsIds.userId = #tblFilteredUserIds.User_Id
		WHERE  #tblUserGroupsIds.userId is null;	

		END

    IF @journeyId IS NOT NULL
        BEGIN
            DELETE #tblFilteredUserIds
            FROM   #tblFilteredUserIds
                   LEFT OUTER JOIN
                   journey_users
                   ON #tblFilteredUserIds.User_Id = journey_users.User_Id
                      AND journey_id = @journeyId
                   LEFT OUTER JOIN
                   #tblJourneyLaunchDateFilter
                   ON #tblJourneyLaunchDateFilter.learnerLaunchedDate = CAST (journey_users.Launched_Date AS DATE)
                      AND journey_id = @journeyId
            WHERE  journey_users.User_Id IS NULL
                   OR (@isLaunchedDateFilterAvailable <> 0
                       AND learnerLaunchedDate IS NULL);
        END
    IF @journeyIds IS NOT NULL
        BEGIN
            DELETE #tblFilteredUserIds
            FROM   #tblFilteredUserIds
                   LEFT OUTER JOIN
                   journey_users
                   ON #tblFilteredUserIds.User_Id = journey_users.User_Id
                      AND journey_id IN (SELECT value
                                         FROM   STRING_SPLIT (@journeyIds, ','))
            WHERE  journey_users.User_Id IS NULL;
        END
		
IF (@moduleId IS NOT NULL AND @moduleId > 0) OR (@moduleIds IS NOT NULL AND LEN(@moduleIds) > 0) 
BEGIN	
    WITH CombinedModuleIds AS (
    SELECT TRY_CAST(@moduleId AS INT) AS Module_ID
    WHERE @moduleId IS NOT NULL AND @moduleId > 0

    UNION 

    SELECT TRY_CAST(value AS INT) AS Module_ID
    FROM STRING_SPLIT(@moduleIds, ',')
    WHERE @moduleIds IS NOT NULL AND LEN(@moduleIds) > 0
      AND TRY_CAST(value AS INT) IS NOT NULL
    )

	
	DELETE F
	FROM #tblFilteredUserIds F
	WHERE NOT EXISTS (
		SELECT 1
		FROM Module_Audiences MA
		JOIN CombinedModuleIds MI ON MA.Module_ID = MI.Module_ID
		WHERE F.User_Id = MA.User_Id
	);
		
END	



IF ((@moduleId IS NULL OR @moduleId = 0 AND (@moduleIds IS NULL OR LEN(@moduleIds) = 0))) AND (@skillId IS NOT NULL AND @skillId > 0)
BEGIN

	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	LEFT JOIN Skill_Users_Mapping ON #tblFilteredUserIds.User_Id = Skill_Users_Mapping.User_Id
	AND Skill_Users_Mapping.Skill_Id = @skillId AND Skill_Users_Mapping.User_Context_Id = 2-- Learner User_Context_Id 
	WHERE  
	Skill_Users_Mapping.User_Id IS NULL
END
	
    SELECT #tblFilteredUserIds.User_Id
    FROM   #tblFilteredUserIds
           INNER JOIN
           Users
           ON #tblFilteredUserIds.User_Id = Users.User_Id
    WHERE  (User_Status != 2
            OR ISNULL(@includeInActiveUsers, 0) = 1)
           AND (Users.Is_Archived IS NULL
                OR Users.Is_Archived <> 1)
           AND (@userFilterApplied IS NULL
                OR #tblFilteredUserIds.User_Id = @filteredUserId);
END

---- End of Script 17


CREATE OR ALTER PROCEDURE [dbo].[MapSkillToUsers]  
 @userIds NVARCHAR(max),  
 @skillId NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(200),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT,
 @metaData NVARCHAR(MAX) = NULL,
 @usersToTargetProficiencyLevelMap NVARCHAR(max) = NULL,
 @isSkillDrivenEnrolment BIT = 0
AS  
BEGIN   
  DECLARE @isLxpEssentialsClient BIT = 
  (
      SELECT CASE WHEN EXISTS (
          SELECT 1
          FROM Application_Settings
          CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
          WHERE Setting_Id = 42 AND value = 'lxp'
      ) THEN 1 ELSE 0 END
  );

  DECLARE @ProgramType INT = 
  (
      SELECT TOP 1 Programs.Program_Type 
      FROM Skills
      JOIN Programs ON Skills.Program_Id = Programs.Program_Id
      WHERE Skills.Skill_ID = @skillId
  );
  
  CREATE TABLE #tblUserIds
  (
	User_Id INT
  );
  
  INSERT INTO #tblUserIds 
	SELECT DISTINCT CAST(value AS INT) FROM string_split(@userIds,',')
  
  CREATE TABLE #tblUserIdsToInsert
  (
	User_Id INT,
  Target_Proficiency_Level INT
  );

  IF (@isSkillDrivenEnrolment = 1 AND @userContext = 2 AND @isLxpEssentialsClient = 1 AND @ProgramType = 2)
  BEGIN
      UPDATE sm
      SET 
          sm.Is_Skill_Driven_Enrolment = 1,
          sm.Skill_User_Role_Name      = ISNULL(@userRoleName, sm.Skill_User_Role_Name),
          sm.Updated_On                = GETUTCDATE()
      FROM Skill_Users_Mapping sm
      INNER JOIN #tblUserIds u ON sm.User_Id = u.User_Id
      WHERE sm.Skill_ID = @skillId
        AND sm.User_Context_Id = 2
        AND sm.Is_Skill_Driven_Enrolment = 0;
  END

  INSERT INTO #tblUserIdsToInsert
	SELECT #tblUserIds.User_Id, UTTP.[value] from #tblUserIds
	LEFT JOIN Skill_Users_Mapping on #tblUserIds.User_Id = Skill_Users_Mapping.User_Id AND Skill_Users_Mapping.Skill_ID = @skillId AND Skill_Users_Mapping.User_Context_Id = @userContext
  LEFT JOIN OPENJSON(ISNULL(@usersToTargetProficiencyLevelMap, '{}')) UTTP ON UTTP.[Key] = #tblUserIds.User_Id
	WHERE Skill_Users_Mapping.User_Id IS NULL


  INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level,Meta_Data, Target_Proficiency_Level,Is_Skill_Driven_Enrolment)
    Select @skillId,User_Id,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel,@metaData,Target_Proficiency_Level,
           CASE 
               WHEN @isSkillDrivenEnrolment = 1 
                AND @isLxpEssentialsClient = 1 
                AND @ProgramType = 2 
                AND @userContext = 2 
               THEN 1 
               ELSE 0 
           END
    FROM #tblUserIdsToInsert
  IF(@userContext = 2) -- 2 - Learner
  BEGIN
		UPDATE Skills set Skill_Learners_Count = (Skill_Learners_Count + (Select count(*) from #tblUserIdsToInsert)),Updated_On = GETUTCDATE() WHERE Skill_ID = @skillId
  END

  Select User_Id from #tblUserIdsToInsert
END  

GO
---- End of Script 18


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentAnalytics]
	@assignmentIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@adminUserId INT,
	@offSet INT = 0,
	@rowCount INT = 100,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@participantStatus INT = 10,
	@isReport BIT = 0,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@searchText NVARCHAR(150) = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
AS
BEGIN

DECLARE @ParticipantStatus_NotStarted INT = 0;
DECLARE @ParticipantStatus_InProgress INT = 1;
DECLARE @ParticipantStatus_Submitted INT = 2;
DECLARE @ParticipantStatus_SubmittedAndNotGraded INT = 3;
DECLARE @ParticipantStatus_SubmittedAndGraded INT = 4;
DECLARE @ParticipantStatus_SubmittedAndGradedByManager INT = 7;
DECLARE @ParticipantStatus_AllLearners INT = 10;
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@assignmentIds,',');

	DECLARE @Query AS NVARCHAR(MAX);

	CREATE TABLE #tblGradings
	(
	  assignmentId INT,
	  totalGrading decimal(18,2)
	);

	DECLARE @moduleId INT 
	SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = (Select top 1 Activity_ID from #tblActivityIds));

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	DECLARE @isSubAdmin BIT = 0;
	DECLARE @isFilterApplied BIT = 0;

	
	IF EXISTS(SELECT * FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id  = @adminUserId)
	BEGIN
		SET @isSubAdmin = 1
	END

	IF (@isSubAdmin = 1 OR 
		(@firstName IS NOT NULL OR 
		@lastName IS NOT NULL OR 
		@userNameForEncryption IS NOT NULL OR 
		@emailForEncryption IS NOT NULL OR 
		@searchStringForEncryption IS NOT NULL OR 
		@userName IS NOT NULL OR 
		@email IS NOT NULL OR 
		@searchText IS NOT NULL OR 
		@udfFilterJson IS NOT NULL)
		)
	BEGIN
		SET @isFilterApplied = 1
	END


	IF (@isFilterApplied = 1)
		BEGIN
		IF (ISNULL(@columnEncrytpionEnabled, 0) = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
			EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,null
		END
		ELSE
		BEGIN		
			insert into #tblFilteredUserIds
			EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText,null,null,null
		END
	END

	CREATE TABLE #tblUserIds ( UserId INT, DisplayName NVARCHAR(MAX), UpdatedOn Datetime )

	Declare @participationStatusFilter nvarchar(max)
	SET @participationStatusFilter= ''
	IF @participantStatus <> @ParticipantStatus_AllLearners AND @participantStatus <> @ParticipantStatus_NotStarted 
	BEGIN
        SET @participationStatusFilter ='INNER Join 
										(SELECT Participant_User_Id as User_Id  FROM Assignment_Participants a 
										JOIN #tblActivityIds t ON a.Assignment_Id = t.Activity_ID
										LEFT JOIN Learner_Activity_Completion lac ON lac.Activity_ID = t.Activity_ID
										WHERE Participant_Status =  '+ cast(@participantStatus as nvarchar(20)) +
										CASE 
											WHEN @participantStatus = @ParticipantStatus_SubmittedAndGraded THEN 
    											' OR Participant_Status = ' + CAST(@ParticipantStatus_SubmittedAndGradedByManager AS NVARCHAR)
											ELSE ''
										END + '
										) as US
										ON Module_Audiences.User_Id = US.User_Id
										' 						
	END

	Declare @paginatedQuery nvarchar(max)
	Set @paginatedQuery = '	INSERT INTO #tblUserIds  
							SELECT DISTINCT Module_Audiences.User_Id,' + IIF ('true' = @ColumnEncrytpionEnabled, 'null', ' U.Display_Name') + ',U.Updated_On
							FROM Module_Audiences 
							'+@participationStatusFilter +'
							'+IIF((@isFilterApplied = 1), 'INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id','') +'
							Inner Join Users U on Module_Audiences.User_Id= U.User_Id
							WHERE Module_ID = ' + cast(@moduleId as nvarchar(20)) +''
							+case when @isPaginated = 1
							then
							+' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') 
							+' OFFSET '+cast(@offSet as nvarchar(20))+' ROWS 
							FETCH NEXT '+cast(@rowCount as nvarchar(20))+' ROWS ONLY
							'
							else ' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') end
							+
							'
	'

	EXEC(@paginatedQuery)

	CREATE TABLE #tblTotalUserInModule
	(
		User_Id INT
	)
	DECLARE @totalUserQuery nvarchar(max)
	SET @totalUserQuery='	INSERT INTO #tblTotalUserInModule
							SELECT DISTINCT m.User_Id AS User_Id
							FROM Module_Audiences m
							'+IIF((@isFilterApplied = 1),'INNER JOIN #tblFilteredUserIds f  ON m.User_Id = f.User_Id' ,'')+'
							WHERE Module_ID=  '+cast(@moduleId as nvarchar(20)) +''


	EXEC(@totalUserQuery)

	DECLARE @ColumnName AS NVARCHAR(MAX)
	DECLARE @TableColumns AS NVARCHAR(MAX)


	SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
			+ QUOTENAME(Field_Name)
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


	SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
			+ columnName
	FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

	CREATE TABLE #tblUserDetails
	(
	User_Id INT,
	User_Status INT
	)
	SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns
	EXEC(@Query)
	
	SET @Query =
	N'
	insert into #tblUserDetails
	select * from
	(
	select 
	Users.User_Id,	
	User_Status,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Users
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	) as sourcetable
	PIVOT 
	(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
	'
	EXEC(@Query)


INSERT INTO #tblGradings
		select Assignment_Id,SUM(cast(ROUND(maxPoint,2) as decimal(18,2))) from Assignments 
		JOIN #tblActivityIds on Assignment_Id = #tblActivityIds.Activity_ID	
		CROSS APPLY
		OPENJSON(Grading_Settings,'$.grades')
		WITH
		(
			maxPoint VARCHAR(10) '$.maxPoint'
		)
		where 
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0 and
		ISNULL(maxPoint,'') <> '' 
		group by Assignment_Id


	CREATE TABLE #tblAssignmentUserScores
	(
		User_Id int,
		Assignment_Id INT,
		Total_Score decimal(18,2),
		User_Score decimal(18,2),
		Participant_Status int
	)

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	User_Id as User_Id,
	Assignment_Scores_View.Activity_Id as Assignment_Id,
	(select top 1 totalGrading from #tblGradings where assignmentId = Assignment_Scores_View.Activity_Id) as Total_Score,
	Avg_Score as User_Score,
	CASE WHEN Avg_Score IS NOT NULL THEN 4 ELSE Participant_Status END as Participant_Status
	from Assignment_Scores_View 
	JOIN #tblActivityIds on Assignment_Scores_View.Activity_Id = #tblActivityIds.Activity_ID

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	UserId as User_Id,
	Assignment_Id,
	(select top 1 totalGrading from #tblGradings Where assignmentId = Assignment_Id) as Total_Score,
	NULL as User_Score,
	0 as Participant_Status
	FROM #tblUserIds 
	left join #tblAssignmentUserScores ON #tblUserIds.UserId = #tblAssignmentUserScores.User_Id
	WHERE #tblAssignmentUserScores.User_Id IS NULL

	CREATE TABLE #tblTotalParticipants
	(
	User_Id int,
	Participant_Status int
	)

	INSERT INTO #tblTotalParticipants
	SELECT 
	distinct Participant_User_Id as User_Id,
	CASE WHEN Activity_Score IS NOT NULL THEN 4 ELSE Participant_Status END as Participant_Status
	from Assignment_Participants ap
	JOIN #tblActivityIds ac on ap.Assignment_Id = ac.Activity_ID
	LEFT JOIN Learner_Activity_Completion lac on lac.User_Id = ap.Participant_User_Id and lac.Activity_Id =  ac.Activity_ID

	INSERT INTO #tblTotalParticipants
	SELECT 
	u.User_Id as User_Id,
	0 as Participant_Status
	FROM #tblTotalUserInModule u
	left join #tblTotalParticipants tp ON u.User_Id = tp.User_Id
	WHERE tp.User_Id IS NULL

	DECLARE @filterQuery NVARCHAR(MAX) 
	SET @filterQuery = '';
	IF @participantStatus = @ParticipantStatus_AllLearners
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblTotalUserInModule)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblTotalParticipants where Participant_Status =  @participantStatus)
		SET @filterQuery = ' where Participant_Status = '+cast(@participantStatus as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) 
	SET @aliasForUserFullName = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) 
	SET @aliasForUserName = case when @isReport = 1 then '[User Id]' else '[User Name]' end

	--Mark Score as NULL if not completed--
	DECLARE @activityId int = (select top 1 Activity_ID from #tblActivityIds)
	DECLARE @minEvaluators INT = 1;
	DECLARE @passPercentage INT = 0;
	DECLARE @isPassNeeded BIT = 0;
	DECLARE @evaluatorType INT = 0;

	;WITH activityMetaInformation AS
	(
		SELECT 
			ami.passPercentage AS passPercentage,
			ami.isPassNeeded AS isPassNeeded,
			ami.minEvaluatorCount AS minEvaluators,
			ami.evaluatorType AS evaluatorType
		FROM Activities
		CROSS APPLY OPENJSON(Activity_Meta_Information) 
		WITH (
			passPercentage INT,
			isPassNeeded BIT,
			minEvaluatorCount INT,
			evaluatorType INT
		) ami
		WHERE Activity_ID = @activityId
		AND ISJSON(Activity_Meta_Information) = 1
	)
	SELECT 
		@minEvaluators = minEvaluators,
		@passPercentage = passPercentage,
		@isPassNeeded = isPassNeeded,
		@evaluatorType = evaluatorType
	FROM activityMetaInformation;


	IF (@isPassNeeded=1)
	BEGIN
		CREATE TABLE #gradedByEvaluators (User_Id int, Total_Evaluations INT, Graded_Evaluations INT)
		
		INSERT INTO #gradedByEvaluators
		SELECT 
			ap.Participant_User_Id,
			COUNT(apm.Evaluator_Id) AS Total_Evaluations,
			SUM(CASE WHEN apm.Is_Evaluated = 1 THEN 1 ELSE 0 END) AS Graded_Evaluations
		FROM Assignment_Participants ap
		LEFT JOIN Assignment_Participants_Metadata apm ON ap.Assignment_Id = apm.Assignment_Id AND ap.Participant_User_Id = apm.Participant_User_Id
		WHERE ap.Assignment_Id = @activityId
		GROUP BY ap.Participant_User_Id;

		UPDATE A
			SET A.User_Score = NULL
		FROM #tblAssignmentUserScores A
		JOIN #gradedByEvaluators G ON A.User_Id = G.User_Id
		WHERE (G.Graded_Evaluations < @minEvaluators AND G.Graded_Evaluations <> G.Total_Evaluations)
		AND @evaluatorType = 0 -- specific people

	END
	SET @Query = 
	N'	
	select 
	participantUserDetails.Display_Name as '+@aliasForUserFullName+',
	participantUserDetails.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUserDetails.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = '+CAST(@ParticipantStatus_SubmittedAndNotGraded AS NVARCHAR)+' then null else User_Score end as [User Score],
	case when User_Score is not null then cast((User_Score/Total_Score*100) as decimal(18,2)) else null end as [Score Percentage],
	'+case when @passPercentage > 0
	then+
		'case when User_Score is not null then 
		case when cast((User_Score/Total_Score*100) as int)>='+CAST(@passPercentage AS varchar)+' then ''PASS''
		else ''FAIL'' end
		else null end'
	else  +
		' case when User_Score is not null then
		''PASS''
		else null end' end +' as [Result],'+
	' case when User_Score is not null then (select count(Attempt_Number)+1 from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id)
	else null end
	as [AttemptCount],
	case when Participant_Status = '+CAST(@ParticipantStatus_NotStarted AS NVARCHAR)+' then
	''Not Started''
	when Participant_Status = '+CAST(@ParticipantStatus_InProgress AS NVARCHAR)+' then
	''In Progress''
	when Participant_Status IN('+CAST(@ParticipantStatus_Submitted AS NVARCHAR)+','+CAST(@ParticipantStatus_SubmittedAndNotGraded AS NVARCHAR)+') then
	''Submitted and Not Graded''
	when Participant_Status = '+CAST(@ParticipantStatus_SubmittedAndGraded AS NVARCHAR)+' then
	''Submitted and Graded'' else
		null
	end as [Participant Status],
	Module_Audiences.Published_On as [Enrolled On],
	case when Participant_Status != '+CAST(@ParticipantStatus_NotStarted AS NVARCHAR)+' then
	(
		SELECT MIN(Start_Time) from Learner_Activity_Analytics where Activity_Id IN ('+ @assignmentIds +') and USER_ID = #tblAssignmentUserScores.User_Id
	)else
		null
	end as [Started On],
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id) as [ReattemptCount],
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id IN ('+ @assignmentIds +')
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	'+@filterQuery + 
	''

	EXEC(@Query)

END
GO
---- End of Script 19


CREATE OR ALTER   PROCEDURE [dbo].[GetSkillsForUserAndProgram]
    @userId INT,
    @programId INT,
    @programCategoryId INT = NULL
AS
BEGIN

    DECLARE @isLxpEssentialsClient BIT = 
    (
        SELECT CASE WHEN EXISTS (
            SELECT 1
            FROM Application_Settings
            CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
            WHERE Setting_Id = 42 AND value = 'lxp'
        ) THEN 1 ELSE 0 END
    );
    SELECT
        Skills.Skill_ID as skillId,
        Skill_Name as name,
        Skill_Description as description,
        Skill_Image_URL as imageUrl,
        Skill_Learners_Count as learnersCount,
        Skill_Modules_Count as modulesCount,
        (case when Skill_Learners_Count > 0 then Skill_Learners_Count - 1 else 0 end) as peersCount,
        Skill_Masters_Count as skillMastersCount,
        Program_Name as programName,
        Program_Description as programDescription,
        Programs.Program_Id as programId,
        Program_Category_Id as programCategoryId,
        Program_Categories.Category_Name as programCategoryName,
        Skill_User_Role_Name AS skillUserRoleName,
        Current_Competency_Level as competencyLevel,
        cast(1 as bit) as isAccessible,
        Is_User_Self_Enrolled as isSelfEnrolled,
        (SELECT COUNT(Module_Id) FROM Modules Where Skill_Id = Skill_Users_Mapping.Skill_Id AND (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))) as explorableModulesCount,
		CASE WHEN Skill_Users_Mapping.Meta_Data is not null and Skill_Users_Mapping.Meta_Data <> '' and ISJSON(Skill_Users_Mapping.Meta_Data) > 0 AND JSON_Value(Skill_Users_Mapping.Meta_Data,'$.isSkillPinned') IS NOT NULL
        THEN JSON_Value(Skill_Users_Mapping.Meta_Data,'$.isSkillPinned')  ELSE CAST(0 as bit)  END as isSkillPinned,
        Skills.Disprz_Skill_Id as disprzSkillId
    from Skill_Users_Mapping
        inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
        inner join Programs on Skills.Program_Id = Programs.Program_Id
        left join Program_Categories on Program_Categories.Category_Id = Programs.Program_Category_Id
    where User_Id = @userId
        and User_Context_Id = 2
        and Programs.Program_Id = ISNULL(@programId,Programs.Program_Id)
        and ( @programCategoryId IS NULL or Program_Categories.Category_Id = @programCategoryId )
        and (
                    Programs.Program_Type = 1
                    OR (
                        Programs.Program_Type = 2
                        AND (
                                @isLxpEssentialsClient = 0 
                                OR ISNULL(Is_Skill_Driven_Enrolment, 1) <> 0
                            )
                    )
            );
END 
GO
---- End of Script 20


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
    @ignoreFetchCount BIT = NULL,
    @filterBatchIds NVARCHAR(MAX) = NULL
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
    IF @filterBatchIds IS NOT NULL
    BEGIN
        INSERT INTO #tblBatchIds
        SELECT value FROM OPENJSON(@filterBatchIds)
    END
    ELSE
    BEGIN
        INSERT INTO #tblBatchIds
        EXEC GetBatchListWithCounts
            @moduleId, @userId, @skillMasterUserContextsId, @deliverClassroomModulesSkillLevelPermission, @addClassroomModulesSkillLevelPermission,
            @viewClassroomModulesSkillLevelPermission, @addClassroomBatchesSkillLevelPermission, @searchText, @offset, @fetchFutureBatches, @limit,
            @orderBy, @orderByType, @batchesToExclude, @batchName, @userName, @email, @authorName, @userNameEncrypted, @emailEncrypted, @authorNameEncrypted,
            @status, @startDate, @endDate, @sessionName, @timezoneOffsetInMins, @isReport, @ignoreFetchCount;
    END
    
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
---- End of Script 21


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
	@toTimePeriod DATETIME,
	@journeyId INT = null,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null,
    @includeJourneyNotStartedUsers bit = 0,
	@includeStartAndEndDateForJourney bit = 0,
	@details BIT,
	@userIds NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null,
	@teamFilterIds nvarchar(MAX)= null,
    @preferredExportUdfFieldsJson NVARCHAR(MAX) = NULL

AS

BEGIN

-- DROP TABLE IF EXISTS #tblUserSkillDetails
-- DROP TABLE IF EXISTS #tblUserManagerDetails
-- DROP TABLE IF EXISTS #tblEligibleUserIds
-- DROP TABLE IF EXISTS #tblFilteredUserIds
-- DROP TABLE IF EXISTS #tblFilteredModuleIds
-- DROP TABLE IF EXISTS #tblActivityScoresView
-- DROP TABLE IF EXISTS #tblModuleAudienceDetailsByUserId
-- DROP TABLE IF EXISTS #tblModuleParticipationCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentDetail
-- DROP TABLE IF EXISTS #tblModuleAssesmentResult
-- DROP TABLE IF EXISTS #tblUserAssesmentCount
-- DROP TABLE IF EXISTS #tblPaginatedUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @ModuleAudienceDetailsByUserIdQuery NVARCHAR(MAX)
DECLARE @UserSkillDetailsQuery NVARCHAR(MAX)
DECLARE @ModuleParticipationCountQuery NVARCHAR(MAX)
DECLARE @ModuleUserAssesmentCountQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentDetailQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentResultQuery NVARCHAR(MAX)
DECLARE @offSetQuery NVARCHAR(MAX)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

DECLARE @ModuleAttributeNames NVARCHAR(MAX)
DECLARE @ModuleAttributeAggregateColumns NVARCHAR(MAX)
DECLARE @ModuleAttributeSubQueries NVARCHAR(MAX)
DECLARE @ModuleAttributTableColumns NVARCHAR(MAX)

declare @moduleAudienceFilter NVARCHAR(MAX)
DECLARE @journeyTypeQuery NVARCHAR(MAX)
DECLARE @journeyFilter NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) 
SET @applyDateFilterOn = ''

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF @fetchUdfDetails = 1
BEGIN
	IF @preferredExportUdfFieldsJson IS NOT NULL AND ISJSON(@preferredExportUdfFieldsJson) = 1
	BEGIN
		SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','')   
			+ columnName
		FROM (SELECT o.Field_Id, case when o.Field_Type = 'String' then 'Field_Value_' + cast(o.Field_ID as varchar(10)) else 'List_Item_Value_' + cast(o.Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(o.Field_Name,' ','_'),o.Field_Name
		) + ']' as columnName,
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
		SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
			+ columnName
		FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
	END

END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;

    SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

IF @isReport = 1
BEGIN

	SELECT @ModuleAttributeNames= ISNULL(@ModuleAttributeNames + ',','') 
			   + QUOTENAME(Attribute_Name)
	FROM 
	(
		SELECT DISTINCT Attribute_Name,Attribute_Id FROM Module_Attribute_Definitions 
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	) AS columnNames;


	SELECT @ModuleAttributeAggregateColumns= ISNULL(@ModuleAttributeAggregateColumns + ',','') 
			   + colName
	FROM 
	(
		SELECT DISTINCT CONCAT('SUM(attributeValue',Attribute_Id,')') as colName,Attribute_Id FROM Module_Attribute_Definitions 
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	) AS columnNames;

	SELECT @ModuleAttributeSubQueries= ISNULL(@ModuleAttributeSubQueries + ',','') 
			   + colName
	FROM 
	(
		SELECT DISTINCT
		'
			(
				select TOP 1 TRY_PARSE(Attribute_Value as DECIMAL(18,2)) from Module_Attribute_Values where 
				Module_Id = Module_Audiences_Copy.Module_ID
				and Attribute_Id = ' + cast(Attribute_Id as varchar(10)) + '
			) as attributeValue' + cast(Attribute_Id as varchar(10))
		as colName,Attribute_Id FROM Module_Attribute_Definitions 
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	) AS columnNames;

	SELECT @ModuleAttributTableColumns= ISNULL(@ModuleAttributTableColumns + ',','') 
			+ columnName 
	FROM 
	(
		SELECT DISTINCT QUOTENAME(Attribute_Name) + ' DECIMAL(18,2)' as columnName,Attribute_Id FROM Module_Attribute_Definitions
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	)
	AS columnNames;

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
Result NVARCHAR(20)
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

CREATE TABLE #tblModuleAttributes
(
User_Id INT
)


IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds,null,null,null,@teamFilterIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds,null,null,null,@teamFilterIds
END

IF @details = 0 and @journeyId is not null
BEGIN
	SET @journeyFilter = 
	case when @isComplete is not null then ' Where Is_Complete = 1'
		 when @inProgress is not null then ' Where Learning_Items_Completed != 0 and Learning_Items_Count > Learning_Items_Completed'
		 when @notStarted is not null then ' Where Learning_Items_Completed = 0'
	else ''
		END

	SET @Query = N'select #tblFilteredUserIds.User_Id as userId from #tblFilteredUserIds 
	inner join Journey_User_Summary on #tblFilteredUserIds.User_Id = Journey_User_Summary.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))
	+ @journeyFilter
	EXEC(@Query)
END
ELSE
BEGIN

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds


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
			ON p1.User_Id = p2.User_Id
		'
	EXEC(@Query)
END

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

SET @moduleAudienceFilter =
case when ((@isComplete is not null or @inProgress is not null or @notStarted is not null) and @journeyId is null) or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null and @journeyId is null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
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

SET @ModuleAudienceDetailsByUserIdQuery = N'
select
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Module_Audiences_Copy.Module_Id) as ModuleCount'
+
case when @fetchCompletionDetails = 1 then
',
COUNT
(
	DISTINCT
	(
		case when Is_Complete = 1 then Module_Audiences_Copy.Module_Id else null end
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
Module_Audiences_Copy
inner join #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id 
' 
+ @moduleAudienceFilter 
+ ' 
group by Module_Audiences_Copy.User_Id
'

SET @UserSkillDetailsQuery = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Skill_Users_Mapping.Skill_Id) as SkillCount 
from 
Module_Audiences_Copy
inner join #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id 
inner join Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
left join Skill_Users_Mapping  on Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Module_Audiences_Copy.User_Id = Skill_Users_Mapping .User_Id 
' 
+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

SET @ModuleParticipationCountQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case 
			when Module_Type = 1 and isParticipated = 1 then Module_Audiences_Copy.Module_Id
			when  Modules.Module_Type IN (2,3) and Module_Audiences_Copy.Completion_Percentage > 0 then Module_Audiences_Copy.Module_Id
			when Modules.Module_Type = 4 and Module_Audiences_Copy.Is_Complete = 1 then Module_Audiences_Copy.Module_Id
			else null
		end
	)
) as ParticipationCount
from Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences_Copy.Module_Id = Module_Activities_Mapping.Module_Id
OUTER APPLY ( select TOP 1 cast(1 as bit) as isParticipated from Learner_Activity_Analytics where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = Module_Audiences_Copy.User_ID) la 
' 
+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

SET @ModuleUserAssesmentCountQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
SUM(AssesmentCount) as AssesmentCount
from Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
LEFT JOIN #tblModuleAssesmentCount on  Module_Audiences_Copy.Module_Id = #tblModuleAssesmentCount.Module_Id
' 
+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'


SET @ModuleAssesmentDetailQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
	)
) as PassCount,
AVG(UserScorePercentage) as AverageScore
from  Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences_Copy.Module_Id = Module_Activities_Mapping.Module_Id 
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences_Copy.User_Id = #tblActivityScoresView.UserId
' 
+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

SET @ModuleAssesmentResultQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or  Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
	MAX(Result)
else
	cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
end as AssesmentResult
from Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences_Copy.Module_Id = Module_Activities_Mapping.Module_Id
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences_Copy.User_Id = #tblActivityScoresView.UserId 
' 
+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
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
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) then Module_Activities_Mapping.Activity_Id else null end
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

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%' or @ManagerColumnUserName like '%' + @orderBy + '%'
BEGIN
		IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			SET @orderBy = 'Users.Updated_On'
		END

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = 'Display_Name'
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

		SET @journeyFilter = 
		case when @journeyId is not null and @isComplete is not null then '(Journey_User_Summary.Is_Complete = 1)'
			 when @journeyId is not null and @inProgress is not null then '(Journey_User_Summary.Learning_Items_Completed != 0 and Journey_User_Summary.Learning_Items_Count > Journey_User_Summary.Learning_Items_Completed)'
			 when @journeyId is not null and @notStarted is not null then '(Journey_User_Summary.Learning_Items_Completed = 0)'
		else ''
		END

		SET @Query = N'
			INSERT INTO #tblPaginatedUserIds
			select 
			Users.User_Id '
			+ IIF(@fetchTotalUserCount = 1 , ',COUNT(1) OVER() as TotalCount',',null') + '
			from
			Users 
			' + IIF(@UdfSummaryColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
			' + IIF(@ManagerColumnName like '%' + QUOTENAME(@orderBy) + '%' or @ManagerColumnUserName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
			where Users.User_Id in
			(
				select
				#tblFilteredUserIds.User_Id
				from #tblFilteredUserIds
				'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
				'left outer join Module_Audiences_Copy on Module_Audiences_Copy.User_Id = #tblFilteredUserIds.User_Id
				left outer join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id'
				ELSE 'inner join Module_Audiences_Copy on Module_Audiences_Copy.User_Id = #tblFilteredUserIds.User_Id
				inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id' END 
				+ 
				IIF(@journeyId is not null and(@isComplete is not null or @inProgress is not null or @notStarted is not null),' join Journey_User_Summary on Journey_User_Summary.User_Id = #tblFilteredUserIds.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))+ ' ','')
				+ ' ' + IIF(@journeyFilter = '', @moduleAudienceFilter, IIF(@moduleAudienceFilter='','where '+ @journeyFilter, @moduleAudienceFilter + ' and ' + @journeyFilter))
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

IF @ModuleAttributeNames is not null
BEGIN
	SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @ModuleAttributTableColumns
	EXEC(@Query)

	SET @Query = 
	'
	insert into #tblModuleAttributes
	select 
	User_Id,
	' + @ModuleAttributeAggregateColumns + '
	from
	(
		select
		Module_Audiences_Copy.User_Id,
		' + @ModuleAttributeSubQueries + '
		from
		Module_Audiences_Copy
		inner join #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
		inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id 
	) a
	group by User_Id
	'

	EXEC(@Query)
END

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

IF @includeStartAndEndDateForJourney = 1 AND @journeyId IS NOT NULL
BEGIN
	
	DECLARE @journeyModuleCount INT
	SET @journeyModuleCount = (Select Count(1) from Journey_modules where journey_id = @journeyId)
	CREATE TABLE #tmpUserJourneyDetails
	(
		userId INT,
		journeyStartDate DATETIME,
		journeyEndDate DATETIME,
		isJourneyCompleted bit
	)

	INSERT INTO #tmpUserJourneyDetails
	SELECT
	tpui.User_Id,
	CAST(SWITCHOFFSET(MIN(ma.Started_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as startDate,
	CAST(SWITCHOFFSET(MAX(ma.Completed_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as endDate,
	CASE WHEN count(ma.Is_Complete) = @journeyModuleCount THEN 1 ELSE 0 END 
	FROM
	#tblPaginatedUserIds tpui
	INNER JOIN Journey_Users ju ON ju.user_id = tpui.user_id
	INNER JOIN Journey_modules jm on ju.journey_id = jm.journey_id
	LEFT JOIN Module_Audiences_Copy ma on ju.user_Id = ma.user_id and jm.module_id = ma.module_id
	WHERE ju.journey_Id = @journeyId
	Group By tpui.user_Id 
END


DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

DECLARE @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]')
DECLARE @aliasUserId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserId','[User Id]')
DECLARE @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Name]')
DECLARE @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
DECLARE @aliasModuleCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleCount','['+@moduleTerminology+' Count]')
DECLARE @aliasSkillCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillCount','['+@skillTerminology+' Count]')
DECLARE @aliasParticipationCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationCount','[Participation Count]')
DECLARE @aliasCompletionCount varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CompletionCount','[Completed '+@moduleTerminology+' Count]')
DECLARE @aliasAvgCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AvgCompletionPercentage','[Avg Completion Percentage]')
DECLARE @aliasCompletionRatio varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionRatio','[Completion Ratio]')
DECLARE @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assesment Count]')
DECLARE @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
DECLARE @aliasPassCountPercent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassPercent','[Pass %]')
DECLARE @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
DECLARE @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
DECLARE @aliasJourneyModulesCount varchar(100) = IIF(ISNULL(@isReport,0) = 0, 'JourneyModulesCount','['+@journeyTerminology+' '+@moduleTerminology+' Count]')
DECLARE @aliasParticipationAvg varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationPercent','[Participation %]')
DECLARE @aliasStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartDate','[Start Date]')
DECLARE @aliasEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EndDate','[End Date]')
DECLARE @aliasJourneyType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'JourneyType','['+@journeyTerminology+' Type]')

IF @journeyId IS NOT NULL
BEGIN 
	DECLARE @journeyAssignmentType INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentType') FROM Learner_Journeys where Journey_Id = @journeyId)
	DECLARE @journeyAssignmentFlow INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentFlow') FROM Learner_Journeys where Journey_Id = @journeyId)
	IF(@journeyAssignmentType = 2)
	BEGIN
		IF(@journeyAssignmentFlow = 1)
		BEGIN
			SET @journeyTypeQuery = ',''Flexible '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
		ELSE 
		BEGIN
			SET @journeyTypeQuery = ',''Rigid '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
	END
	ELSE 
	BEGIN
		SET @journeyTypeQuery = ',''Assign all together'' AS '+@aliasJourneyType
	END
END

DECLARE @journeyModulesCount INT
SET @journeyModulesCount = 0

SET @journeyModulesCount = IIF(@journeyId is not null OR @journeyIds IS NOT NULL , (select count(1) from #tblFilteredModuleIds),0)


SET @Query = N'
SELECT  
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as DbId,','') + '
User_Name as ' + @aliasUserId + ',Display_Name as ' + @aliasUserName + ',Email'
+ ',case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus 
+ IIF(@journeyId is not null , @journeyTypeQuery,'')
+',ISNULL(ModuleCount,0) as ' + @aliasModuleCount 
+ IIF(@fetchTotalUserCount = 1 , ',#tblPaginatedUserIds.TotalCount as ' + @aliasTotalCount ,'') 
+ IIF(@journeyId is not null , ','+CAST(@journeyModulesCount as nvarchar(100))+' as ' + @aliasJourneyModulesCount ,'') 
+ IIF(@fetchSkillCount = 1, ',SkillCount as ' + @aliasSkillCount,'') 
+ IIF(@fetchParticipationDetails = 1 , (IIF(@journeyId IS NOT NULL,',IIF(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) > 0,(CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) AS FLOAT)) * 100) AS DECIMAL(18,2))),0) as '+@aliasParticipationAvg,''))+IIF(@journeyId IS  NULL,',ParticipationCount as ' + @aliasParticipationCount,'') ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',#tmpUserJourneyDetails.journeyStartDate as ' + @aliasStartDate ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',CASE WHEN #tmpUserJourneyDetails.isJourneyCompleted = 1 THEN #tmpUserJourneyDetails.journeyEndDate ELSE null END as ' + @aliasEndDate ,'') 
+

case when @fetchCompletionDetails = 1 then
','+IIF(@journeyId is not null ,('CAST((CAST(ISNULL(CompletionCount,0) AS decimal(18,2))/(select count(1) from #tblFilteredModuleIds)*100) AS decimal(18,2))  as '),'ISNULL(AvgCompletionPercentage,0) as ') + @aliasAvgCompletionPercentage + ',
ISNULL(CompletionCount,0) as ' + @aliasCompletionCount +
CASE WHEN @journeyId IS NOT NULL THEN
''
ELSE 
',ISNULL(CompletionRatio,0) as ' + @aliasCompletionRatio 
END
else
''
end
+
case when @fetchAssesmentDetail = 1 then
',' +
'ISNULL(AssesmentCount,0) as ' + @aliasAssesmentCount +
IIF(@journeyId IS NULL,',ISNULL(PassCount,0) as ' + @aliasPassCount,'') +','+
IIF(@journeyId IS NOT NULL,'CASE WHEN ISNULL(AssesmentCount,0) > 0 THEN CAST((CAST(ISNULL(PassCount,0) AS FLOAT) / CAST(ISNULL(AssesmentCount,0) AS FLOAT)) * 100 AS DECIMAL(18,2)) ELSE 0 END as '+@aliasPassCountPercent+',','')
+'ISNULL(AverageScore,0) as ' + @aliasAverageScore
+ IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,'')
else
''
end
+ IIF(@ModuleAttributeNames is not null, ',' + @ModuleAttributeNames,'')
+ IIF(@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') 
+ IIF(@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '') 
+ IIF(@fetchUdfDetails = 1 AND @UdfSummaryColumnName <> '', ',' + @UdfSummaryColumnName,'') 
+ ' FROM  #tblPaginatedUserIds
inner join Users on  #tblPaginatedUserIds.User_Id = Users.User_Id
'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
'left outer join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id'
ELSE '
inner join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id' END
  + IIF(@fetchSkillCount = 1, 'LEFT JOIN #tblUserSkillDetails on Users.User_Id = #tblUserSkillDetails.User_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
' + IIF(@fetchUdfDetails = 1 , 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblUserAssesmentCount ON Users.User_Id = #tblUserAssesmentCount.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblModuleAssesmentDetail ON Users.User_Id = #tblModuleAssesmentDetail.User_Id','') + '
' + IIF(@fetchAssesmentResult = 1 , 'LEFT JOIN #tblModuleAssesmentResult ON Users.User_Id = #tblModuleAssesmentResult.User_Id','') + '
' + IIF(@fetchParticipationDetails = 1 , 'LEFT JOIN #tblModuleParticipationCount ON Users.User_Id = #tblModuleParticipationCount.User_Id','') + '
' + IIF(@ModuleAttributeNames is not null , 'LEFT JOIN #tblModuleAttributes on Users.User_Id = #tblModuleAttributes.User_Id','') + '
' + IIF(@includeStartAndEndDateForJourney = 1 , 'INNER JOIN #tmpUserJourneyDetails ON Users.User_Id = #tmpUserJourneyDetails.userId','') + '
'
+
'
order by ' + ISNULL(@orderBy,'UserName') + ' '  + ISNULL(@orderByType,'asc ') + '
'
EXEC(@Query)
END
END

GO
---- End of Script 22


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
    ON p1.User_Id = p2.User_Id
'
EXEC(@Query)
END


DROP TABLE IF EXISTS #tblEntities
DROP TABLE IF EXISTS #tblBatchesDurationAndTimeSpent
DROP TABLE IF EXISTS #tblClassroomBatches
DROP TABLE IF EXISTS #tblRevelantBatches

CREATE TABLE #tblEntities
(
    TotalCount INT,
    User_Id INT,
    Entity_Id  NVARCHAR(MAX),
    Entity_Type INT
)

CREATE TABLE #tblBatchesDurationAndTimeSpent
(
    Module_Id NVARCHAR(MAX),
	Batch_Id INT,
    User_Id INT,
    Duration INT,
    Time_Spent  NVARCHAR(150)
)

CREATE TABLE #tblClassroomBatches
(
	Module_ID INT,
	User_Id INT,
	Batch_Id INT,
	Attendance_Status NVARCHAR(MAX),
	Enrolled_On DATETIME,
    Completed_On DATETIME
)

CREATE TABLE #tblRevelantBatches
(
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
	AND Module_Batches.Batch_Start_Date <=  ''' + cast(@toTimePeriod as varchar(100)) + '''
'
EXEC(@Query)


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
mb.Batch_Start_Date as EnrolledOn,
mb.Batch_End_Date as CompletedOn

from  
(

select  
module_audiences.Module_ID,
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
--INNER JOIN #tblRevelantBatches on module_audiences.Module_Id = #tblRevelantBatches.Module_Id
cross apply
(
select JSON_VALUE(Participation_Log,'$.attendance') as attendance,JSON_VALUE(Participation_Log,'$.comments') as comments,JSON_Query(Participation_Log,'$.sessionParticipationLog') as sessionParticipationLog,JSON_VALUE(Participation_Log,'$.batchId') as batchId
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
where
module_audiences.module_id in
(
select modules.Module_ID from modules
INNER JOIN #tblRevelantBatches on modules.Module_Id = #tblRevelantBatches.Module_Id
where Module_Type = 4
)
and audMeta.batchId in
(
select batch_id from #tblRevelantBatches
)
and audMeta.batchId = participation.batchId
) as ma  

left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.batchId') as int) = mb.batch_id  

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID
END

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
	SET @Query = N'
	INSERT INTO #tblBatchesDurationAndTimeSpent
	Select Module_Id,
    Batch_Id,
    User_Id,
    SUM(Duration),
    SUM(TimeSpent)
    FROM
    (
        Select #tblEntities.User_Id,
        #tblEntities.Entity_Id as Module_Id,
        Module_Batches.Batch_Id,
        (CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
                THEN CAST(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
                    THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
                    THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                ELSE 0
        END) AS Duration,
        CAST(SUM(CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
                THEN CAST(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
                        THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null AND Session_Start_Date is not null AND ((Live_Session_Provider_Type = 50005 AND ISJson(MP.Meta_Data) = 1 AND CAST(JSON_VALUE(MP.Meta_Data,''$.isBasicGmeet'') as bit) = 1)
				OR (Live_Session_Provider_Type = ' + CAST(@msTeamsD AS NVARCHAR(10)) + ' AND Attendance_Sync_Type = ' + CAST(@manualAttSyncType AS NVARCHAR(10)) + '))
                        THEN CAST(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date) AS decimal(18, 2))
                WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
                THEN CAST(JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'') AS decimal(18, 2))
            ELSE 0
        END) AS decimal(18, 2)) AS TimeSpent
        FROM #tblEntities
        INNER JOIN Modules ON Modules.Module_ID = #tblEntities.Entity_Id AND Entity_Type = 4
        INNER JOIN Module_Audiences ON Module_Audiences.Module_ID = #tblEntities.Entity_Id AND Module_Audiences.User_Id = #tblEntities.User_Id
        INNER JOIN Module_Batches on Module_Batches.Module_Id = #tblEntities.Entity_Id
        INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = #tblEntities.Entity_Id AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = #tblEntities.User_Id  
        LEFT JOIN Batch_Sessions ON Batch_Sessions.Module_Id = Modules.Module_ID AND Batch_Sessions.Batch_Id = #tblClassroomBatches.Batch_Id    
        LEFT JOIN Live_Session_To_Entity_Mappings ON Live_Session_To_Entity_Mappings.Entity_Id = Batch_Sessions.Module_SessionRecord_Id
        LEFT JOIN MOOC_Partners MP on MP.Partner_Id = Live_Session_To_Entity_Mappings.Live_Session_Provider_Type
        LEFT JOIN Live_Session_To_Entity_Module_Audiences ON Live_Session_To_Entity_Module_Audiences.Entity_Id = Batch_Sessions.Module_SessionRecord_Id AND #tblEntities.User_Id = Live_Session_To_Entity_Module_Audiences.User_Id
         WHERE (Batch_Status = 3 OR Live_Session_To_Entity_Mappings.Entity_Id is null)
        AND Module_Audiences.Audience_Metadata IS NOT NULL and Module_Audiences.Audience_Metadata <> '''' 
        and Attendance_Status = ''present''
        GROUP BY
        #tblEntities.User_Id,
        #tblEntities.Entity_Id,
        Module_Batches.Batch_Id,
        Live_Session_To_Entity_Mappings.Entity_Id,
        Batch_Start_Date, Batch_End_Date,
        Session_Start_Date, Session_End_Date,
        Live_Session_To_Entity_Module_Audiences.Audience_Metadata,
        MP.Meta_Data,
        Live_Session_To_Entity_Mappings.Live_Session_Provider_Type
    )a
    GROUP BY User_Id, Module_Id, Batch_Id
	'
	EXEC(@Query)
END

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)
 
END
GO


---- End of Script 23


/****** Object:  StoredProcedure [dbo].[GetUsersUnderRoleInSkill]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE IF EXISTS [dbo].[GetUsersUnderRoleInSkill]
GO
/****** Object:  StoredProcedure [dbo].[GetUsersUnderRoleInSkill]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


--Included userStatus whicle fetching data
CREATE OR ALTER   PROCEDURE [dbo].[GetUsersUnderRoleInSkill]
(
	@skillId int,
	@details bit,
	@adminUserId int, 
	@roleName NVARCHAR(MAX) = null,

	--pagination Parameters
	@limit INT = 50,
	@offset INT = 0,

		--User Filter Parameters
	@firstname NVARCHAR(200) = null,
	@lastname NVARCHAR(200) = null,
	@userId NVARCHAR(200) = null,
	@email NVARCHAR(200) = null,
	@searchString NVARCHAR(MAX) = null,
	@udfFilters NVARCHAR(MAX) = null,
	@userStatus int = -1,
	@totalCount INT = 0 OUTPUT,
	@searchCount INT = 0 OUTPUT,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null,
	@teamFilterIds NVARCHAR (MAX) =null
)
AS
BEGIN

--drop table if exists #tblUserIds
--drop table if exists #tblFilteredUserIds
--drop table if exists #tmpFilteredUsers

DECLARE @Query AS NVARCHAR(MAX);
DECLARE @whereQuery AS NVARCHAR(MAX);
DECLARE @udfFilterQuery AS NVARCHAR(MAX);
DECLARE @TableCreateColumns AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @FilterApplied BIT
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblUserIds
(
	UserId INT
)

INSERT INTO #tblUserIds
SELECT 
	User_Id
FROM GetAllowedUserIdsForAdminAccess(@adminUserId);

/*Has subadmin users*/
IF EXISTS (SELECT TOP 1 * FROM #tblUserIds)
	BEGIN
		IF NOT EXISTS ( SELECT 
							UserId
						FROM #tblUserIds
						WHERE UserId = @adminUserId )
			BEGIN
				INSERT INTO #tblUserIds (UserId)
				VALUES (@adminUserId);
			END
	END
ELSE
BEGIN
	INSERT INTO #tblUserIds
	SELECT
		User_Id
	FROM Skill_Users_Mapping 
	Join Skills on Skills.Skill_ID = Skill_Users_Mapping.Skill_ID
	JOIN Programs ON Programs.Program_Id = Skills.Program_Id
	WHERE Skills.Skill_Id = @skillId
END

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

DECLARE @userStatusInfo  INT
SET @userStatusInfo = IIF(@userStatus <> -1, @userStatus, null)

if (@udfFilters is not null and ISJSON(@udfFilters) = 1)
OR @searchString IS NOT NULL OR @userId IS NOT NULL OR @email IS NOT NULL
OR @searchStringForEncryption IS NOT NULL OR @userNameForEncryption IS NOT NULL OR @emailForEncryption IS NOT NULL	
OR @userStatusInfo IS NOT NULL
OR @teamFilterIds IS NOT NULL
BEGIN
	SET @FilterApplied = 1
	DECLARE @udfFilterJson NVARCHAR(MAX)
	SET @udfFilterJson = 
	(
		select fieldId,fieldValue from OPENJSON(@udfFilters)
		with
		(
			fieldId int '$.fieldId',
			fieldValue nvarchar(max) '$.listVal'
		)
		FOR JSON PATH
	)		
	IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		insert into #tblFilteredUserIds
		exec FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,@userId,null,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,@userStatusInfo ,null,1,@searchStringForEncryption,null,null,null,null,null,null,@teamFilterIds
	END
	ELSE
	BEGIN
		insert into #tblFilteredUserIds
		exec FilterUserIds @udfFilterJson,null,null,null,@userId,null,@firstName,@lastName,@userId,@email,null,@userStatusInfo,null,1,@searchString,null,null,null,null,null,null,@teamFilterIds
	END
END

SET @whereQuery = ' '
SET @udfFilterQuery = ' '

if @roleName != null or @roleName != ''
BEGIN
SET @whereQuery += ' and Skill_User_Role_Name = '''+ @roleName + ''''
END 

SET @Query = N'SET @totalCount = (select COUNT(DISTINCT User_Id) from Skill_Users_Mapping inner join  #tblUserIds tui on Skill_Users_Mapping.User_Id = tui.UserId where skill_id = '+cast(@skillId as varchar(20))+' '+@whereQuery+' )'

EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;

			
Create Table #tmpFilteredUsers
(
UserId int,
Skill_User_Role_Name NVARCHAR(400),
searchScore int
)



SET @Query = 
N'
insert into #tmpFilteredUsers
select
Skill_Users_Mapping.User_Id as UserId,
ISNULL(STRING_AGG(Skill_User_Role_Name,'',''),''''),
0 as searchScore
from
Skill_Users_Mapping
inner join #tblUserIds on #tblUserIds.UserId = Skill_Users_Mapping.User_Id
' + IIF(ISNULL(@FilterApplied,0) = 1, ' inner join #tblFilteredUserIds on #tblFilteredUserIds.User_Id = #tblUserIds.UserId ',' ') + '
where Skill_Id = '+cast(@skillId as varchar(20))+' '+@whereQuery
+ ' group by Skill_Users_Mapping.User_Id
 order by Skill_Users_Mapping.User_Id
 OFFSET '+cast(@offset as varchar(20))+' ROWS 
 FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'
	
	EXEC (@Query)

	SET @Query = 
	N'
	select
	@searchCount = COUNT(1)
	from
	(
	select
	Skill_Users_Mapping.User_Id
	from
	Skill_Users_Mapping
	inner join #tblUserIds on #tblUserIds.UserId = Skill_Users_Mapping.User_Id
	' + IIF(ISNULL(@FilterApplied,0) = 1, ' inner join #tblFilteredUserIds on #tblFilteredUserIds.User_Id = #tblUserIds.UserId ',' ') + '
	where Skill_Id = '+cast(@skillId as varchar(20))+' '+@whereQuery
	+ ' group by Skill_Users_Mapping.User_Id
	)a'

	EXECUTE sp_executesql @Query,N'@searchCount INT OUT',@searchCount OUT

	SET @Query =
	N'
	select 
	UserId,
	Users.First_Name as FirstName,
	Users.Last_Name as LastName,
	Users.Profile_Pic as ProfilePic,
	Users.Email ,
	Users.User_Name as UserName,
	Users.Display_Name as userFullName,
	Users.User_Profile_Links as userProfileLinks,
	Users.User_Status as userStatus,
	searchScore,
	Skill_User_Role_Name as RoleName
	from 
	#tmpFilteredUsers
	INNER JOIN Users On Users.User_Id = #tmpFilteredUsers.UserId
	'

	if @details = 0
	SET @Query = N'select UserId as userId,Users.Display_Name as userFullName,Users.User_Profile_Links as ProfilePic,ISNULL(Skill_User_Role_Name,'''') as RoleName from #tmpFilteredUsers INNER JOIN Users On Users.User_Id = #tmpFilteredUsers.UserId'
	
	
	EXEC (@Query)
	
END

GO
---- End of Script 24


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
 Skill_Id INT NOT NULL,
 Target_Proficiency_Level INT    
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
  DECLARE @targetProficiencyLevel INT 
  DECLARE @ProgramType INT = 1
    
  DECLARE @userContext INT    
  DECLARE @userRoleName NVARCHAR(20)    
  SET @userContext = 2    
  SET @userRoleName = (SELECT DISTINCT TOP 1 User_Role_Name FROM User_Roles WHERE User_Role_Context_Id = 2)    
    
  DECLARE @isLxpEssentialsClient BIT = 
  (
      SELECT CASE WHEN EXISTS (
          SELECT 1
          FROM Application_Settings
          CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
          WHERE Setting_Id = 42 AND value = 'lxp'
      ) THEN 1 ELSE 0 END
  );   
    
  SET @fieldIdCount = (SELECT count(DISTINCT Field_Id) from UDFS_Mapping_Field_Value_Associations where Mapping_Id=@mappingID)    
    
  INSERT INTO #tblUserIds     
  SELECT User_Meta_Data.User_Id from User_Meta_Data INNER JOIN UDFS_Mapping_Field_Value_Associations    
  ON User_Meta_Data.Field_Id = UDFS_Mapping_Field_Value_Associations.Field_Id AND User_Meta_Data.Field_Value = CAST (UDFS_Mapping_Field_Value_Associations.List_Item_Id AS NVARCHAR(20))  
  INNER JOIN Users on User_Meta_Data.User_Id = Users.User_Id
   WHERE Mapping_Id=@mappingID AND ISNUMERIC(TRY_PARSE(Field_Value AS INT)) = 1 AND User_Status <> 2  
   AND User_Contexts LIKE '%2%' -- Include only users with LEARNER context for this operation
   GROUP BY User_Meta_Data.User_Id HAVING count(DISTINCT UDFS_Mapping_Field_Value_Associations.field_Id) = @fieldIdCount    
    
	INSERT INTO #tblSkillIds select DISTINCT Skill_Id, Target_Competency_Level from UDFS_Mapping_Skill_Associations where Mapping_Id = @mappingID 
    
  SET @userIdCount = (select count(User_Id) from #tblUserIds)    
  SET @skillIdCount = (select count(Skill_Id) from #tblSkillIds)    
    
  IF @userIdCount > 0 AND @skillIdCount > 0 AND ISNULL(@userRoleName,'') != ''    
  BEGIN    
   WHILE(@skillLoopCounter <= @skillIdCount)      
   BEGIN      
    SET @skillId =  (SELECT Skill_Id FROM #tblSkillIds WHERE ID = @skillLoopCounter)
    SET @targetProficiencyLevel = (SELECT Target_Proficiency_Level FROM #tblSkillIds WHERE ID = @skillLoopCounter)     
    SET @ProgramType = (
      SELECT TOP 1 Programs.Program_Type 
      FROM Skills
      JOIN Programs ON Skills.Program_Id = Programs.Program_Id
      WHERE Skills.Skill_ID = @skillId
    )
    INSERT INTO #tblUserIdsNotInSkillMapping SELECT User_Id FROM #tblUserIds WHERE User_Id NOT IN     
    (    
     SELECT User_Id FROM Skill_Users_Mapping WHERE Skill_ID = @skillId and Skill_User_Role_Name = @userRoleName  and Target_Proficiency_Level = @targetProficiencyLevel
    )    
       
	UPDATE sum SET sum.Target_Proficiency_Level  = @targetProficiencyLevel 
	FROM Skill_Users_Mapping sum 
	JOIN #tblUserIdsNotInSkillMapping tusm
    ON sum.Skill_ID = @skillId
    AND sum.User_Id = tusm.User_Id
    AND sum.User_Context_Id = @userContext
    AND sum.Skill_User_Role_Name = @userRoleName;
  
  IF (@userContext = 2 AND @isLxpEssentialsClient = 1 AND @ProgramType = 2)
  BEGIN
      UPDATE sm
      SET 
          sm.Is_Skill_Driven_Enrolment = 1,
          sm.Skill_User_Role_Name      = ISNULL(@userRoleName, sm.Skill_User_Role_Name),
          sm.Updated_On                = GETUTCDATE()
      FROM Skill_Users_Mapping sm 
      INNER JOIN #tblUserIds t  ON t.User_Id = sm.User_Id
      WHERE sm.Skill_ID = @skillId
        AND sm.User_Context_Id = 2
        AND sm.Is_Skill_Driven_Enrolment = 0;
  END

    INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level,Target_Proficiency_Level,Is_Skill_Driven_Enrolment)       
    SELECT @skillId,User_Id,@userContext,0,GETUTCDATE(),@userRoleName,0,@targetProficiencyLevel,
           CASE 
               WHEN @isLxpEssentialsClient = 1 
                AND @ProgramType = 2 
                AND @userContext = 2 
               THEN 1 
               ELSE 0 
           END 
    FROM #tblUserIdsNotInSkillMapping tusm 
    WHERE NOT EXISTS (
      SELECT 1 
      FROM Skill_Users_Mapping M
      WHERE 
          M.Skill_ID = @skillId
          AND M.User_Id = tusm.User_Id
          AND M.User_Context_Id = @userContext
          AND M.Skill_User_Role_Name = @userRoleName
	); 
    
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
---- End of Script 25


CREATE OR ALTER PROCEDURE [dbo].[GetIltParticipantsAttendanceDetails]
(
    @batchId INT,
    @moduleId INT,
    @userId INT,
    @offset INT,
    @fetchCount INT,
    @orderBy NVARCHAR(100),
    @orderByType NVARCHAR(10),
    @isReport BIT = 0,
	@filterValue INT = null,
	@sessionId INT = 0,
    @totalCount INT OUTPUT
)
AS
--DROP TABLE IF EXISTS #tblModuleAttributes,#liveSessionTimeSpent,#batchDetails,#iltParticipants , #allowedUserIds , #participantActivityCount, #iltBuzzDetails,#iltParticipantLogs , #sessionParticipantDetails
BEGIN

	DECLARE @Query NVARCHAR(MAX) 
	DECLARE @allowedUserIdsForAdminAccessCount INT 
	DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX) = null
	DECLARE @isSessionAvailable BIT = 0
	DECLARE @isSurveyAvailable BIT = 0

    DECLARE @securitySettingId INT = 41
	DECLARE @systemConfig INT = 42
    DECLARE @preReadType INT = 1
    DECLARE @materialTrainingType INT = 2
    DECLARE @postReadType INT = 3
	DECLARE @moduleFeedbackType INT = 1
	DECLARE @buzzSpecificShareType INT = 6
	DECLARE @buzzPost INT = 1
	DECLARE @clientTimeZoneSetting INT =13
	DECLARE @fullDayHours INT = 8
	DECLARE @msteamD INT = 50004
	DECLARE @gameinar INT = 50002
	DECLARE @Gmeet INT = 50005
	DECLARE @manualAttendanceUpdate INT = 1
	DECLARE @marked INT = 1
    DECLARE @unMarked INT = 2
	DECLARE @timeZone NVARCHAR(MAX)
	DECLARE @isStrictSchedule BIT
	DECLARE @ModuleAttributeColumns AS NVARCHAR(MAX) = NULL;
	DECLARE @TableAttributeColumns AS NVARCHAR(MAX) = NULL;

	--DROP TABLE IF EXISTS #iltParticipants,
	--					#allowedUserIds,
	--					#participantActivityCount, 
	--					#iltBuzzDetails,
	--					#iltParticipantLogs,
	--					#sessionParticipantDetails,
	--					#batchDetails,
	--					#liveSessionTimeSpent
	--					#tblModuleAttributes


	CREATE TABLE #iltParticipants
	(
		user_Id INT,
		batch_Id INT,
		module_Id INT,
		moduleName nvarchar(max),
		moduleDescription nvarchar(max),
		isSurveyTaken INT
	)

	CREATE TABLE #allowedUserIds
	(
		user_Id INT
	)

	CREATE NONCLUSTERED INDEX idx_user_Id
	ON #allowedUserIds (user_Id);

	CREATE TABLE #participantActivityCount
	(
		user_Id INT, 
		preModuleCompletionCount INT,
		materialCompletionCount INT,
		postModuleCompletionCount INT
	)

	create table #iltBuzzDetails
	(
		user_Id INT,
		batch_Id INT,
		buzzPostId INT
	)

	CREATE TABLE #iltParticipantLogs
	(
		user_Id INT,
		batch_Id INT,
		metaInfo NVARCHAR(MAX),
		participationLog NVARCHAR(MAX),
		session_start DATETIME,
		session_end DATETIME,
	)

	CREATE TABLE #sessionParticipantDetails
	(
		user_Id INT, 
		batch_Id INT,
		module_Id INT,
		session_Id INT,
		session_name NVARCHAR(MAX),
		session_start DATETIME,
		session_end DATETIME,
		participationLog NVARCHAR(MAX)
	)

	CREATE TABLE #batchDetails
	(
		batch_Id INT,
		batch_name NVARCHAR(MAX),
		batch_cost INT,
		batch_venue NVARCHAR(MAX),
		start_Date DATETIME,
		end_date DATETIME,
		batch_Instructor_Ids NVARCHAR(300)
	)

	CREATE TABLE #liveSessionTimeSpent
	(
		userId INT,
		liveSessionId INT,
		timeSpent FLOAT
	)

	CREATE TABLE #tblModuleAttributes
	(
		Module_Id INT
	);

	DECLARE @ColumnEncrytpionEnabled AS BIT;
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
										FROM   Application_Settings
										WHERE  Setting_Id = @securitySettingId);
    
    SET @timeZone  = (select Setting_Value from Application_Settings where Setting_Id = @clientTimeZoneSetting)
	SET @isStrictSchedule = (select JSON_VALUE(Setting_Value, '$.clientDefaults.isStrictSchedule') FROM Application_Settings WHERE setting_ID = @systemConfig)

	DECLARE @sessionFilterQuery AS NVARCHAR(max);
	DECLARE @batchFilterQuery AS NVARCHAR(max);
	

	DECLARE @filter NVARCHAR(MAX) = (CASE WHEN @filterValue = @unMarked THEN @unMarked ELSE @marked END);
	DECLARE @ComparisonSymbol NVARCHAR(MAX) = (CASE WHEN @filterValue = @unMarked THEN '=' ELSE ' <= ' END);

	SET @sessionFilterQuery = ' AND (EXISTS (
                                             SELECT 1
                                             FROM OPENJSON(iltpl.participationLog, ''$.sessionParticipationLog'')
                                             WHERE iltpl.participationLog IS NOT NULL
                                             AND iltpl.participationLog <> ''''
                                             AND JSON_VALUE([value], ''$.sessionId'') = ' + CAST(@sessionId AS NVARCHAR(MAX)) + '
                                               AND JSON_VALUE([value], ''$.attendance'')  ' + @ComparisonSymbol + @filter + '
                                            ) OR (JSON_VALUE(iltpl.participationLog,''$.attendance'')  ' + @ComparisonSymbol + @filter + ' AND ( JSON_QUERY(iltpl.participationLog, ''$.sessionParticipationLog'') = JSON_QUERY(''[]'') OR
											 NOT EXISTS (
                                                 SELECT 1
                                                 FROM OPENJSON(iltpl.participationLog, ''$.sessionParticipationLog'')
                                                 WHERE JSON_VALUE([value], ''$.sessionId'') =' + CAST(@sessionId AS NVARCHAR(MAX)) + '))))';
	SET @batchFilterQuery = ' AND (iltpl.participationLog IS NOT NULL AND iltpl.participationLog <> '''') AND JSON_VALUE(iltpl.participationLog,''$.attendance'')  ' + @ComparisonSymbol + @filter + '';

	INSERT INTO #allowedUserIds
		SELECT User_Id FROM GetAllowedUserIdsForAdminAccess(@userId)

	SET @allowedUserIdsForAdminAccessCount = (SELECT TOP 1 1 FROM #allowedUserIds)

	SET @Query = N'INSERT INTO #iltParticipants
                    SELECT u.user_Id as userId,
						b.batchId, 
						ma.Module_Id,
						m.module_Name as moduleName,
						m.module_Description as moduleDescription,
						ISNULL(MAX(ea.evaluation_status), 0) as isSurveyTaken
						FROM module_Audiences ma 
						CROSS APPLY
						(
							SELECT 
								JSON_VALUE(Audience_Metadata, ''$.batchId'') AS batchId,
								JSON_VALUE(Audience_Metadata, ''$.participantMode'') as ParticipantMode
							UNION ALL
							SELECT
								batchId,
								participantMode
								FROM OPENJSON (Audience_Metadata, ''$.additionalBatches'') 
								WITH (
									batchId INT ''$.batchId'',
									participantMode  INT ''$.participantMode''
								)
						) AS b
						INNER JOIN USERS u on u.user_id = ma.user_id 
						INNER JOIN Modules m on m.module_Id =  '+cast(@moduleId as nvarchar(max)) +'
						INNER JOIN module_batches mb on mb.batch_Id = b.batchId and mb.Batch_Status <> 1 and mb.module_ID = '+ cast(@moduleId as nvarchar(max)) 
						+ IIF(@allowedUserIdsForAdminAccessCount = 1, ' INNER JOIN #allowedUserIds au ON au.user_Id = u.user_Id', '') +'
						LEFT JOIN Evaluations e ON e.Evaluation_Entity_Id = ' + cast(@moduleId as nvarchar(max)) + ' and Evaluation_Type = 1
						LEFT JOIN Evaluation_Runs er ON er.evaluation_run_entity_Id = b.batchId and e.Evaluation_Id = er.Evaluation_Id
						LEFT JOIN Evaluation_Audiences ea ON ea.evaluation_Id = er.evaluation_Id AND ea.evaluation_run_Id = er.evaluation_run_Id AND ea.Evaluatee_User_Id = ma.user_Id
						WHERE ma.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
						AND ISJSON(mb.Batch_metaData) = 1 
						AND CAST(ISNULL(JSON_VALUE(mb.Batch_metaData, ''$.isNominationBatch''), 0) AS BIT) = 0 
						AND b.participantMode = 1
						AND (b.batchId = ' + cast(@batchId as nvarchar(max)) + '
						OR ' + cast(@batchId as nvarchar(max)) + ' = 0)
						GROUP BY u.user_Id,b.batchId,ma.Module_Id,m.Module_Name,m.Module_Description, '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + '
						ORDER BY '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' +CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10));

						IF @filterValue IS NULL
						BEGIN
						SET @Query = @Query + '
						OFFSET '+ CAST(ISNULL(@offset, 0) as nvarchar(10)) +' ROWS 
						FETCH NEXT '+ CAST(ISNULL(@fetchCount, '2000000000') as nvarchar(20))+' ROWS ONLY'
						END
	EXEC(@Query)


	INSERT INTO #participantActivityCount
		select 
			a.user_Id, 
			SUM(preModuleCompletionCount) AS preModuleCompletionCount, 
			SUM(materialCompletionCount) AS materialCompletionCount, 
			SUM(postModuleCompletionCount) AS postModuleCompletionCount
		from 
		(
			select 
				iltp.user_Id, JSON_VALUE(mam.Mapping_Meta_Data, '$.groupId') as groupId, 
				ISNULL(IIF(Mapping_Type = 1, MAX(CAST(Is_Complete as int)), 0), 0) AS preModuleCompletionCount,
				ISNULL(IIF(Mapping_Type = 2, MAX(CAST(Is_Complete as int)), 0), 0) AS materialCompletionCount,
				ISNULL(IIF(Mapping_Type = 3, MAX(CAST(Is_Complete as int)), 0), 0) AS postModuleCompletionCount
			from 
			(
				SELECT DISTINCT 
					user_id, module_Id 
				FROM #iltParticipants
			) iltp
			LEFT JOIN module_activities_mapping mam ON mam.module_Id = iltp.module_Id
			LEFT JOIN Learner_Activity_Completion lac ON lac.user_id = iltp.user_Id AND mam.activity_Id =lac.activity_Id
			GROUP BY iltp.user_Id, JSON_VALUE(mam.Mapping_Meta_Data, '$.groupId'), mam.Mapping_Type
		) a
		group by a.user_ID
 
	INSERT INTO #iltBuzzDetails
	SELECT
    iltp.user_Id,
    iltp.batch_Id,
    bpa.buzzPost_Id
    FROM #iltParticipants iltp
    JOIN BuzzPosts bp ON iltp.batch_Id = TRY_CAST(JSON_VALUE(ISNULL(NULLIF(bp.BuzzPost_MetaData,''),'{}'),'$.batchId') AS INT)
    JOIN BuzzPost_Audience bpa ON iltp.user_Id = bpa.User_Id  AND bpa.buzzpost_Id = bp.buzzPost_Id
    WHERE
        bp.BuzzPost_Type = @buzzPost
        AND bp.BuzzPost_Share_Type = @buzzSpecificShareType
        AND ISNULL(bp.BuzzPost_MetaData, '') <> ''
        AND ISJSON(bp.BuzzPost_MetaData) = 1
        AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(bp.BuzzPost_MetaData,''),'{}'), '$.batchId') AS INT) IS NOT NULL

	INSERT INTO #iltParticipantLogs
		SELECT iltp.user_ID, iltp.batch_Id,
			(SELECT
				amd.enrollmentType,
				amd.participantMode,
				amd.batchId,
				amd.viewSource
					FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
				) AS metaInfo,
			(SELECT 
				pl.batchId,
				pl.attendance,
				pl.comments,
				ISNULL(JSON_QUERY(sessionParticipationLog, '$'), '[]') as sessionParticipationLog,
				ISNULL(pl.isByQrCode, 0) as isByQrCode,
				pl.scannedOn
					FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
				) AS participationLog,
				null, null
				FROM #iltParticipants iltp
				JOIN module_audiences ma ON iltp.user_Id = ma.user_Id AND iltp.module_Id = ma.module_Id
				OUTER APPLY (
					SELECT * FROM OPENJSON(ma.audience_metaData) WITH 
						(
							enrollmentType INT,
							participantMode INT, 
							batchId INT,
							viewSource NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
					UNION
					SELECT * FROM OPENJSON(JSON_QUERY(ma.audience_metaData, '$.additionalBatches')) WITH 
						(
							enrollmentType INT,
							participantMode INT, 
							batchId INT,
							viewSource NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
				) amd
				OUTER APPLY (
					SELECT * FROM OPENJSON(ma.participation_Log) WITH 
						(
							batchId INT,
							attendance INT,
							comments NVARCHAR(MAX),
							sessionParticipationLog NVARCHAR(MAX) AS JSON,
							isByQrCode BIT,
							scannedOn NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
					UNION
					SELECT * FROM OPENJSON(JSON_Query(ma.participation_Log, '$.additionalParticipationLogs')) WITH 
						(
							batchId INT,
							attendance INT,
							comments NVARCHAR(MAX),
							sessionParticipationLog NVARCHAR(MAX) AS JSON,
							isByQrCode BIT,
							scannedOn NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
				) pl

	IF @isReport = 0
	BEGIN

        IF @offset = 0
		BEGIN
			SET @Query = N'SET @totalCount = 
							(SELECT count(1)
										FROM module_Audiences ma 
										CROSS APPLY
										(
											SELECT 
								               JSON_VALUE(Audience_Metadata, ''$.batchId'') AS batchId,
								               JSON_VALUE(Audience_Metadata, ''$.participantMode'') as participantMode
							                UNION ALL
							                SELECT
								               batchId,
								               participantMode
								               FROM OPENJSON (Audience_Metadata, ''$.additionalBatches'') 
								               WITH (
								               	batchId INT ''$.batchId'',
								               	participantMode  INT ''$.participantMode''
								               )
								        ) AS b
										INNER JOIN USERS u on u.user_id = ma.user_id  '
										+IIF(@filterValue >= 0, ' JOIN #iltParticipants iltp ON ma.user_Id = iltp.user_Id and ma.module_Id = iltp.module_Id
										JOIN #iltParticipantLogs iltpl ON iltp.user_Id = iltpl.user_Id and iltpl.batch_Id = iltp.batch_Id', '') + 
										+ IIF(@allowedUserIdsForAdminAccessCount = 1, ' INNER JOIN #allowedUserIds au ON au.user_Id = u.user_Id', '') +'
										WHERE ma.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
										AND (b.batchId = ' + cast(@batchId as nvarchar(max)) + '
										AND b.participantMode = 1
										OR ' + cast(@batchId as nvarchar(max)) + ' = 0)'

			IF @filterValue IS NOT NULL
            BEGIN
              IF @sessionId > 0
                BEGIN

                 SET @Query = @Query + @sessionFilterQuery;
                END
            ELSE
            BEGIN
            SET @Query = @Query +  @batchFilterQuery
            END
            END

			SET @Query = @Query + ' )';
										
			EXEC sp_executesql @Query, N'@totalCount int out', @totalCount = @totalCount OUTPUT;

END
        SET @Query = N'SELECT u.user_Name as userName,
            u.display_name as participantName,
            iltp.user_Id as participantId,
            u.User_Status as userStatus,
            iltp.module_Id as moduleId,
            iltp.batch_Id as batchId,
            ISNULL(pac.preModuleCompletionCount, 0) as preModuleCompletionCount,
            ISNULL(pac.materialCompletionCount, 0) as materialCompletionCount,
            ISNULL(pac.postModuleCompletionCount, 0) as postModuleCompletionCount,
            iltpl.metaInfo as metaInfo,
            iltpl.participationLog as participationLog,
            iltp.isSurveyTaken,
            ibd.buzzPostId
            FROM #iltParticipants iltp
			INNER JOIN Users u on u.user_Id = iltp.user_Id
            JOIN Module_Audiences ma ON ma.user_Id = iltp.user_Id and ma.module_Id = iltp.module_Id
            JOIN #iltParticipantLogs iltpl ON iltp.user_Id = iltpl.user_Id and iltpl.batch_Id = iltp.batch_Id
            LEFT JOIN #participantActivityCount pac ON pac.user_Id = iltp.user_ID
            LEFT JOIN #iltBuzzDetails ibd on ibd.user_Id = iltp.user_Id and ibd.batch_Id = iltp.batch_Id
            WHERE 1 = 1';
	   
	        IF @filterValue IS NOT NULL
            BEGIN
              IF @sessionId > 0
                BEGIN

                 SET @Query = @Query + @sessionFilterQuery;
                END
            ELSE
            BEGIN
            SET @Query = @Query +  @batchFilterQuery
            END
            END

       
        SET @Query = @Query + ' ORDER BY '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' +CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10));

        IF @filterValue IS NOT NULL

            SET @Query = @Query +' OFFSET '+ CAST(ISNULL(@offset, 0) as nvarchar(10)) +' ROWS
                         FETCH NEXT '+ CAST(ISNULL(@fetchCount, '2000000000') as nvarchar(20))+' ROWS ONLY'
       
        EXEC(@Query)
	END
	ELSE
	BEGIN

		SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
				+ columnName
		FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  REPLACE(Field_Name,' ','_') + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

		SELECT @ModuleAttributeColumns   =	COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
												FROM
													(SELECT DISTINCT mad.Attribute_Name
													 FROM Module_Attribute_Definitions AS mad 
													 JOIN Module_Attribute_Values AS mav 
													 ON mad.Attribute_Id = mav.Attribute_Id
													 WHERE mav.Module_Id = @moduleId
													) AS mod_attributes
		IF @ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL
			BEGIN
				SELECT @TableAttributeColumns =	ISNULL(@TableAttributeColumns + ', ','') + columnName
												FROM 
												(SELECT DISTINCT QUOTENAME(Attribute_Name) + ' NVARCHAR(300)' AS columnName 
												FROM Module_Attribute_Definitions AS mad 
												JOIN Module_Attribute_Values AS mav ON mad.Attribute_Id = mav.Attribute_Id
												WHERE mav.Module_Id = @moduleId) AS columnNames
										
				SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableAttributeColumns
				EXEC(@Query)

				SET @Query = 'INSERT INTO #tblModuleAttributes
								SELECT *
								FROM 
									(
									SELECT 
									mav.Module_Id,
									mad.Attribute_Name,
									mav.Attribute_Value
									FROM 
									Module_Attribute_Definitions mad
									JOIN 
									Module_Attribute_Values mav on mav.Attribute_Id = mad.Attribute_Id
									WHERE 
									mav.Module_Id = ' + CAST(@moduleId AS VARCHAR(10)) + ' 
									) AS PivotData
							PIVOT(
								MIN(Attribute_Value)
								FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
							) AS PivotResult
							'
				EXEC(@Query)
			END

		INSERT INTO #sessionParticipantDetails
			SELECT 
			iltp.user_Id,
			iltp.batch_Id,
			iltp.module_Id,
			bs.module_sessionRecord_Id,
			bs.session_name,
			bs.session_start_date,
			bs.session_end_date,
			(SELECT 
					attendance,
					comments,
					scannedOn
					FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
			) as participationLog
			FROM 
			#iltParticipants iltp
			JOIN Batch_Sessions bs on iltp.batch_Id = bs.batch_Id and iltp.module_Id = bs.module_Id
			JOIN #iltParticipantLogs iltpl on iltp.batch_Id = iltpl.batch_Id and iltp.user_ID = iltpl.user_Id
			OUTER APPLY(
				select * from OPENJSON(JSON_QUERY(iltpl.participationLog, '$.sessionParticipationLog')) with
				(
					sessionId int,
					attendance int,
					comments nvarchar(max),
					scannedOn nvarchar(max)
				) s
				where s.sessionId = bs.Module_SessionRecord_Id or s.sessionId is null
			) a

		SET @isSessionAvailable = (select top 1 1 from #sessionParticipantDetails)
		SET @isSurveyAvailable = (SELECT top 1 1 from Evaluations where Evaluation_Entity_Id = @moduleId and Evaluation_Type = @moduleFeedbackType)
			
		IF @isSessionAvailable = 1
		BEGIN
			INSERT INTO #sessionParticipantDetails
			SELECT 
				user_Id,
				iltpl.batch_Id,
				@moduleId,
				0,null, null,null,
				participationLog
				FROM #iltParticipantLogs iltpl
				LEFT JOIN Batch_Sessions bs on iltpl.batch_Id = bs.batch_Id 
				WHERE @batchId = 0 
				AND bs.Module_SessionRecord_Id IS NULL
				AND (JSON_Query(iltpl.participationLog, '$.sessionParticipationLog') IS NULL OR JSON_Query(iltpl.participationLog, '$.sessionParticipationLog') = '[]')
		
		END

		INSERT INTO #batchDetails
			SELECT 
			mb.batch_Id,
			mb.batch_name,
			JSON_VALUE(mb.batch_metaData, '$.costperlearner') as cost,
			JSON_VALUE(mb.batch_metaData, '$.venue') as batch_venue,
			batch_start_date,
			batch_End_Date,
			'[' + STRING_AGG(u.User_Id, ',') + ']'
			FROM
			module_batches mb
			LEFT JOIN Module_Batch_Instructors mbi ON mbi.module_Id = mb.module_Id AND mbi.batch_Id = mb.batch_Id
			LEFT JOIN Users u on u.user_Id = mbi.Instructor_User_Id
			WHERE mb.module_ID = @moduleId
			GROUP BY mb.batch_Id, mb.batch_name, JSON_VALUE(mb.batch_metaData, '$.costperlearner'), JSON_VALUE(mb.batch_metaData, '$.venue'), batch_start_date, batch_End_Date
	

		

		IF @isSessionAvailable = 1 AND (select CAST(JSON_VALUE(Setting_Value, '$.clientDefaults.enableHybridClassroom') AS BIT)  FROM application_settings WHERE setting_Id  = 42) = 1
		BEGIN
			INSERT INTO #liveSessionTimeSpent
				SELECT User_Id AS userId,
					Entity_Id As liveSessionId,
					IIF((Live_Session_Provider_Type = @msteamD) OR Live_Session_Provider_Type = @gameinar, 
						ROUND(CAST(JSON_VALUE(a.Audience_Metadata, '$.sessionAttendedDuration') AS FLOAT),2), 
						ROUND(SUM(duration),2)) 
						AS timeSpent
					FROM
					(
						SELECT DISTINCT 
							lsema.User_Id, 
							lsema.Entity_Id,
							pl.startTime, 
							pl.endTime, 
							pl.duration,
							lsema.Audience_Metadata,
							lsem.Live_Session_Provider_Type
							FROM Live_Session_To_Entity_Module_Audiences lsema 
							JOIN Live_Session_To_Entity_Mappings lsem ON lsem.Entity_Id = lsema.Entity_ID
							JOIN #iltParticipants iltp ON iltp.user_Id = lsema.user_ID 
							JOIN Batch_Sessions bs ON bs.Module_SessionRecord_Id = lsem.Entity_Id AND iltp.batch_Id = bs.batch_Id
							JOIN MOOC_Partners MP on MP.Partner_Id = lsem.Live_Session_Provider_Type
							OUTER APPLY OPENJSON(JSON_QUERY(Audience_Metadata, '$.patricipationLogs'))
							WITH (
								startTime nvarchar(max) '$.startTime',
								endTime nvarchar(max) '$.endTime',
								duration float
							) pl
							WHERE lsem.Entity_Type = 1 
							AND ISJSON(Audience_Metadata) = 1
							AND 1 = (
								CASE 
									WHEN MP.Partner_Id = @Gmeet  AND
										 CASE 
											 WHEN ISJSON(MP.Meta_Data) = 1 
												  AND CAST(ISNULL(JSON_VALUE(MP.Meta_Data, '$.isBasicGmeet'),0) AS bit) = 1
											 THEN 1
											 ELSE 0
										 END = 1
									THEN 0
									WHEN MP.Partner_Id = @msteamD 
										 AND bs.Attendance_Sync_Type = @manualAttendanceUpdate
									THEN 0
									ELSE 1
								END
							)
					) a
				GROUP BY  a.User_Id, a.Entity_Id, a.Audience_Metadata, a.Live_Session_Provider_Type
		END

		DECLARE @preModuleCount INT = (SELECT COUNT(DISTINCT JSON_VALUE(mapping_meta_data, '$.groupId')) FROM module_activities_mapping WHERE module_Id = @moduleId AND mapping_type = @preReadType)
		DECLARE @materialCount INT = (SELECT COUNT(DISTINCT JSON_VALUE(mapping_meta_data, '$.groupId')) FROM module_activities_mapping WHERE module_Id = @moduleId AND mapping_type = @materialTrainingType)
		DECLARE @postModuleCount INT = (SELECT COUNT(DISTINCT JSON_VALUE(mapping_meta_data, '$.groupId')) FROM module_activities_mapping WHERE module_Id = @moduleId AND mapping_type = @postReadType)
	
	
		SET @Query = N'SELECT 
			u.user_Name AS [User ID],
			u.display_name AS [Name],
			iltp.moduleName AS [Classroom Module Name],
			iltp.moduleDescription AS [Classroom Module Description],
			CASE WHEN u.User_Status = 1 THEN ''Active'' 
				WHEN u.User_Status = 2 THEN ''Inactive'' 
				WHEN u.User_Status = 3 THEN ''Locked'' 
				WHEN u.User_Status = 4 THEN ''Guest'' 
				ELSE ''Active'' 
			END AS [User Status], '
			+ IIF(@isSessionAvailable = 1,
				'iltpl.session_name as [Session Name], 
				 iltpl.session_start as [Session Start Date],
				 iltpl.session_end as [Session End Date], ',
				'')+
			'CASE WHEN lst.timeSpent is not null 
					THEN cast(lst.timeSpent as nvarchar(10))
				WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 0 AND ' + cast(ISNULL(@isSessionAvailable, 0) as nvarchar(10)) + ' = 1
					THEN cast(dbo.GetCumulativeTimeSpentForClassroom(iltp.module_Id, iltp.batch_Id, iltp.user_Id,''' + @timeZone+''', ' +CAST(@fullDayHours as nvarchar(10))+',iltpl.session_start, iltpl.session_end,1,1) as nvarchar(10))
				WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 0
					THEN cast(dbo.GetCumulativeTimeSpentForClassroom(iltp.module_Id, iltp.batch_Id, iltp.user_Id,''' + @timeZone+''', ' +CAST(@fullDayHours as nvarchar(10))+',bd.start_Date, bd.end_date,1,1) as nvarchar(10))
				ELSE ''-'' END AS [Time Spent (mins)],
			CASE WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 0 THEN ''Present'' 
				WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 1 THEN ''Absent'' 
				ELSE ''Unmarked'' 
			END AS [Attendance],
			JSON_VALUE(iltpl.participationLog,''$.comments'') AS [Comments],
			JSON_VALUE(iltpl.participationLog,''$.scannedOn'') AS [QR Code Scanned On],'
			+IIF(@preModuleCount > 0, 'CASE WHEN pac.preModuleCompletionCount = 0 THEN ''Not completed'' WHEN pac.preModuleCompletionCount = '+cast(@preModuleCount as nvarchar(10))+' THEN ''Completed'' ELSE ''In Progress'' END AS [Pre-Read], ', '')+
			+IIF(@materialCount > 0, 'CASE WHEN pac.materialCompletionCount = 0 THEN ''Not completed'' WHEN pac.materialCompletionCount = '+cast(@materialCount as nvarchar(10))+' THEN ''Completed'' ELSE ''In Progress'' END AS [Training Material], ', '')+
			+IIF(@postModuleCount > 0, 'CASE WHEN pac.postModuleCompletionCount = 0 THEN ''Not completed'' WHEN pac.postModuleCompletionCount = '+cast(@postModuleCount as nvarchar(10))+' THEN ''Completed'' ELSE ''In Progress'' END AS [Post-Read], ', '')+
			+IIF(@isSurveyAvailable = 1, 'CASE WHEN iltp.isSurveyTaken > 0 THEN ''Completed'' ELSE ''Not completed'' END AS [Survey], ', '')+ 
			'CONCAT(
                bd.batch_name,
                CASE
                  WHEN bd.batch_venue <> '''' AND bd.batch_venue IS NOT NULL THEN '' - '' + bd.batch_venue
                ELSE ''''
                END
             ) AS [Batch Name],
             bd.batch_cost AS [Batch Cost],
             bd.start_Date AS [Start Date],
             bd.end_date AS [End Date],
             bd.batch_Id AS [Batch Id],
             '''' AS [Batch Instructors],
             '''' AS [Batch Instructor Ids],
			' + @UdfSummaryColumnName + '
			' + IIF((@ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL AND @isReport = 1), ',' + @ModuleAttributeColumns,'') + '
			FROM 
			#iltParticipants iltp
			JOIN Users u on u.user_Id = iltp.user_Id
			JOIN Module_Audiences ma ON ma.user_Id = iltp.user_Id AND ma.module_Id = iltp.module_Id '
			+ IIF(@isSessionAvailable = 1, 
				' LEFT JOIN #sessionParticipantDetails ', 
				' LEFT JOIN #iltParticipantLogs ') 
			+' iltpl ON iltp.user_Id = iltpl.user_Id AND iltpl.batch_Id = iltp.batch_Id 
			LEFT JOIN #liveSessionTimeSpent lst ON lst.liveSessionId = '+IIF(@isSessionAvailable = 1, 'iltpl.session_Id' , '0') +' AND lst.userId = iltpl.user_Id 
			JOIN #batchDetails bd ON bd.batch_ID = iltp.batch_Id 
			LEFT JOIN #participantActivityCount pac ON pac.user_Id = iltp.user_ID

			LEFT JOIN UDF_Summary us ON iltp.User_Id = us.User_Id
			' + IIF((@ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL AND @isReport = 1), 'LEFT JOIN #tblModuleAttributes ON ma.Module_Id = #tblModuleAttributes.Module_Id','') + '
			ORDER BY bd.batch_name asc, '+ IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name') + ' ASC'

			EXEC(@Query)
	END
END
GO

---- End of Script 26


-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:      <Author, , Name>
-- Create Date: <Create Date, , >
-- Description: <Description, , >
-- =============================================


CREATE OR ALTER PROCEDURE [dbo].[GetDetailedFeedback]
(
	@AssignmentId INT,
	@EvaluatorId INT,
	@byUser BIT,
    @searchText NVARCHAR (150),
    @searchTextEncrypted NVARCHAR(150),
	@offset INT, 
	@limit INT, 
	@orderBy NVARCHAR (50), 
	@orderByType NVARCHAR (4)
)
AS
BEGIN
	DECLARE @moduleId INT = (
		SELECT 
			Module_Id 
		FROM Module_Activities_Mapping 
		WHERE Activity_ID = @AssignmentId
	)


	 --DROP TABLE IF EXISTS #tblAllowedUserIds,
 	-- 					 	#tblAssignmentUsersMapping,
	 --						#tblByUsersMapping,
	 --						#tblAssignmentUserQuestionGradedBy,
	 --						#tblAssignmentUserGradedByEvaluator,
	 --				    	#tblQuestionUserMapping,
	 --						#tblQuestionDefinitions,
	 --				    	#tblQuestionName,
	 --						#tblByQuestionMapping

	DECLARE @Security_Settings INT = 41;

	SET @searchText =  REPLACE(@searchText,'''','''''')


	DECLARE @ColumnEncryptionEnabled AS BIT = (	SELECT 
													CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
												FROM Application_Settings
												WHERE Setting_Id = @Security_Settings );
	CREATE TABLE #tblAllowedUserIds
	(
		UserId INT
	);

	CREATE TABLE #tblAssignmentUsersMapping
	(
		UserId INT,
		UserName NVARCHAR(MAX),
		ProfilePic NVARCHAR(MAX),
		ReattemptCount INT,
		EnrolledOn DateTime
	);

	CREATE TABLE #tblByUsersMapping
	(
		UserId INT,
		UserName NVARCHAR(MAX),
		ProfilePic NVARCHAR(MAX),
		ReattemptCount INT,
		EnrolledOn DateTime,
		CompletionStatus INT
	);

	CREATE TABLE #tblAssignmentUserQuestionGradedBy
	(
		QuestionId INT,
		UserId INT,
		GradedBy NVARCHAR(MAX),
		UpdatedOn DateTime
	);

	CREATE TABLE #tblAssignmentUserGradedByEvaluator
	(
		UserId INT,
		GradedBy NVARCHAR(MAX)
	);

	CREATE TABLE #tblQuestionUserMapping
	(
		QuestionId INT, 
		LearnerAttempted INT, 
		ReporteesEvaluated INT
	);


	CREATE TABLE #tblQuestionDefinitions
	(
		QuestionId INT, 
		QuestionDefinition NVARCHAR(MAX)
	);

	CREATE TABLE #tblQuestionName
	(
		questionId INT, 
		questionName NVARCHAR(MAX)
	);

	CREATE TABLE #tblByQuestionMapping
	(
		QuestionId INT, 
		QuestionName NVARCHAR(MAX), 
		LearnerAttempted INT, 
		ReporteesEvaluated INT
	);
    CREATE TABLE #FilteredUserIDs (UserId INT);

	INSERT INTO #tblAllowedUserIds
		SELECT 
			User_Id 
		FROM dbo.GetAllowedUserIdsForAdminAccess(@EvaluatorId)

	DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(1) FROM #tblAllowedUserIds)

	DECLARE @userMappingQuery  NVARCHAR(MAX) = N'WITH MaxAttempts AS (
			SELECT
				ap.Participant_User_Id,
				ISNULL(MAX(app.Attempt_Number),0) AS MaxAttemptNumber
			FROM Assignment_Participants ap
			LEFT JOIN Assignment_Participants_Past_Attempts app 
				ON ap.Assignment_Id = app.Assignment_Id 
				AND ap.Participant_User_Id = app.Participant_User_Id
			WHERE ap.Assignment_id = ' + CAST(@AssignmentId AS NVARCHAR(20)) + '
			GROUP BY ap.Participant_User_Id
		)
		SELECT
			u.User_Id AS UserId,
    ' + CASE WHEN @ColumnEncryptionEnabled = 1 THEN 'NULL' ELSE 'u.Display_Name' END + ' AS UserName,
			u.Profile_Pic AS ProfilePic,
			mat.MaxAttemptNumber,
			ma.Published_On AS EnrolledOn
		FROM Users u
		JOIN Assignment_Participants ap ON ap.Participant_User_Id =  u.User_id
		'+ IIF(@allowedUserIdsForAdminAccessCount > 0,N' JOIN #tblAllowedUserIds aui ON ap.Participant_User_Id = aui.UserId ',' ') +'
		JOIN MaxAttempts mat ON mat.Participant_User_Id = ap.Participant_User_Id
		JOIN Module_Audiences ma ON ma.Module_Id = '+ CAST(@moduleId AS NVARCHAR(20)) +' AND ap.Participant_User_Id = ma.User_Id
		JOIN Assignment_Participants_Metadata apm ON apm.Assignment_Id = ap.Assignment_Id AND apm.Participant_User_Id = ap.Participant_User_Id
		WHERE ap.Assignment_id = '+ CAST(@AssignmentId AS NVARCHAR(20)) +'
		AND ap.Participant_Status > 1
		AND apm.Evaluator_Id = '+ CAST(@evaluatorId AS NVARCHAR(20)) +'
		'+ IIF( @byUser = 1 , ' AND apm.Is_Evaluated = 0  ', '  ')+''  

	INSERT INTO #tblAssignmentUsersMapping
		EXEC(@userMappingQuery)

	INSERT INTO #tblAssignmentUserQuestionGradedBy
		SELECT 
			q.Question_Id AS QuestionId,
			q.User_Id AS UserId,
			additionalEvaluations.gradedByUserId AS GradedBy,
			MAX(q.Updated_On) AS UpdatedOn 
		FROM Question_User_Responses q
		JOIN Question_Collection qc ON qc.Question_Id = q.Question_Id
		JOIN #tblAssignmentUsersMapping tum on tum.UserId = q.User_Id
		OUTER APPLY   
		(
			SELECT gradedByUserId FROM OPENJSON
			(
				IIF(
					ISNULL(q.User_Response_MetaData, '') = '',
					'{}',
					IIF(
						ISJSON(q.User_Response_MetaData) = 1,
						q.User_Response_MetaData
						, '{}'
						)
					), 
				N'$.additionalEvaluations'
			)
			WITH 
			(
				gradedByUserId INT
			)
			UNION
			SELECT JSON_VALUE(
								IIF(ISJSON(q.User_Response_MetaData) = 1,
									q.User_Response_MetaData,
									'{}'
									)
								,'$.gradedByUserId'
							)
		) AS additionalEvaluations
		WHERE qc.Question_Context_Id = @AssignmentId
		GROUP BY q.Question_Id,q.User_Id, additionalEvaluations.gradedByUserId


	
	INSERT INTO #tblAssignmentUserGradedByEvaluator
		SELECT 
			UserId AS UserId,
			'['+STRING_AGG(GradedBy,',')+']' AS GradedBy
		FROM #tblAssignmentUserQuestionGradedBy
		Where GradedBy = @EvaluatorId
		GROUP BY UserId

	INSERT INTO #tblByUsersMapping
	SELECT 
		tum.UserId AS UserId,
		UserName,
		ProfilePic,
		ReattemptCount,
		EnrolledOn,
		CASE WHEN GradedBy IS NOT NULL THEN 4 ELSE 2 END AS CompletionStatus
	FROM #tblAssignmentUsersMapping tum
	LEFT JOIN #tblAssignmentUserGradedByEvaluator tag ON tum.UserId = tag.UserId

	INSERT INTO #tblQuestionUserMapping
	SELECT 
		a.QuestionId as questionId,
		Count(DISTINCT UserId) as learnerAttempted,
		(
			SELECT 
				COUNT(UserId) 
			FROM #tblAssignmentUserQuestionGradedBy 
			WHERE Gradedby = @evaluatorId 
			AND QuestionId = a.QuestionId
		)  AS reporteesEvaluated
	FROM #tblAssignmentUserQuestionGradedBy a
	GROUP BY a.QuestionId

	INSERT INTO #tblQuestionDefinitions
		SELECT
			DISTINCT qc.Question_Id ,qc.Question_Definition 
		FROM Question_User_Responses q 
		INNER JOIN Question_Collection qc ON q.Question_Id=qc.Question_Id
		where qc.Question_Context_Id=@AssignmentId

	INSERT INTO #tblQuestionName
		SELECT 
			DISTINCT qc.questionId ,STRING_AGG(blocks.text, ' <br/> ') as questionName 
		FROM #tblQuestionDefinitions qc 
		OUTER APPLY  OPENJSON
		(
			IIF
				(
					ISNULL(qc.questionDefinition, '') = '', 
					'{}', 
					IIF(ISJSON(qc.questionDefinition) = 1,
					qc.questionDefinition,
					'{}')
				), 
				N'$.blocks'
		)
		WITH
		(
			text NVARCHAR(MAX)
		)
		AS blocks
		GROUP BY qc.questionId

	INSERT INTO #tblByQuestionMapping
		SELECT 
			qum.questionId,qc.questionName, qum.learnerAttempted, qum.reporteesEvaluated
		FROM #tblQuestionUserMapping qum
		INNER JOIN #tblQuestionName qc ON qc.questionId= qum.questionId
		WHERE qum.learnerAttempted <> qum.reporteesEvaluated

	DECLARE @searchQuery NVARCHAR(200)=''
	DECLARE @sortQuery NVARCHAR(200)=' order by '+ @orderBy + ' ' + @orderByType 
	DECLARE @offsetQuery NVARCHAR(200)=	' OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY ';

	IF @byUser = 1
	BEGIN
		DECLARE @sql NVARCHAR(MAX);

		IF (@ColumnEncryptionEnabled = 1 AND @searchTextEncrypted IS NOT NULL)
	BEGIN
    INSERT INTO #FilteredUserIDs
    EXEC FilterUserIdsForEncryptedDB 
        NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
        NULL,NULL,NULL,NULL,
        @searchTextEncrypted,
        NULL,NULL,NULL,NULL;

    SELECT COUNT(*) AS TotalCount FROM #FilteredUserIDs;

    SET @sql = N'
        SELECT 
            bu.UserId, 
            u.Display_Name AS UserName, 
            bu.ProfilePic, 
            bu.ReattemptCount, 
            bu.EnrolledOn, 
            bu.CompletionStatus
        FROM #tblByUsersMapping bu
        INNER JOIN Users u ON u.User_Id = bu.UserId
        INNER JOIN #FilteredUserIDs f ON f.UserId = bu.UserId
        ' + @sortQuery + @offsetQuery;

    EXEC sp_executesql @sql;
    END		ELSE IF (@searchText IS NOT NULL AND LTRIM(RTRIM(@searchText)) <> '')
		BEGIN
			DECLARE @pattern NVARCHAR(400) = N'%' + @searchText + N'%';
			SET @sql = N'
				SELECT COUNT(bu.UserId) AS TotalCount
				FROM #tblByUsersMapping bu
				INNER JOIN Users u ON u.User_Id = bu.UserId
				WHERE u.Display_Name LIKE @pattern;

				SELECT bu.UserId, u.Display_Name AS UserName, bu.ProfilePic, bu.ReattemptCount, bu.EnrolledOn, bu.CompletionStatus
				FROM #tblByUsersMapping bu
				INNER JOIN Users u ON u.User_Id = bu.UserId
				WHERE u.Display_Name LIKE @pattern' + @sortQuery + @offsetQuery;

			EXEC sp_executesql @sql, N'@pattern NVARCHAR(400)', @pattern = @pattern;
		END
		ELSE
		BEGIN
			SET @sql = N'
				SELECT COUNT(bu.UserId) AS TotalCount
				FROM #tblByUsersMapping bu;

				SELECT bu.UserId, u.Display_Name AS UserName, bu.ProfilePic, bu.ReattemptCount, bu.EnrolledOn, bu.CompletionStatus
				FROM #tblByUsersMapping bu
				INNER JOIN Users u ON u.User_Id = bu.UserId' + @sortQuery + @offsetQuery;

			EXEC sp_executesql @sql;
		END
	END
    ELSE
    BEGIN
	DECLARE @QuestionSearchQuery NVARCHAR(MAX);
		IF(@searchText!='')
		BEGIN
			SET @QuestionSearchQuery=' where questionName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT 
				COUNT(questionId) 
			FROM #tblByQuestionMapping '
			+@QuestionSearchQuery+'
			SELECT
				questionId, questionName, learnerAttempted, reporteesEvaluated
			FROM #tblByQuestionMapping'
			+ @QuestionSearchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
END
GO
---- End of Script 27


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
---- End of Script 28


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




---- End of Script 29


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




---- End of Script 30


IF(SELECT JSON_Value(setting_value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled') FROM application_settings WHERE setting_id = 44) IS NULL
BEGIN
	UPDATE application_settings 
		SET setting_value = JSON_MODIFY(setting_Value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled', cast(0 as bit))
		WHERE setting_id = 44
END
GO
---- End of Script 31

BEGIN TRY
    BEGIN TRANSACTION;
    
    -- Create temp table for duplicates to keep
    CREATE TABLE #DuplicatesToKeep (
        Field_ID INT,
        List_Item_Value NVARCHAR(MAX),
        List_Item_Id_To_Keep INT
    );
    
    -- Identify the lowest List_Item_Id for each duplicate set
    INSERT INTO #DuplicatesToKeep
    SELECT 
        Field_ID,
        List_Item_Value,
        MIN(List_Item_Id) AS List_Item_Id_To_Keep
    FROM User_Defined_Fields_List_Master
    GROUP BY Field_ID, List_Item_Value
    HAVING COUNT(*) > 1;
    
    -- Create mapping table that includes Field_ID
    CREATE TABLE #IdMapping (
        Field_ID INT,
        Old_List_Item_Id INT,
        New_List_Item_Id INT
    );
    
    -- Populate the mapping table with Field_ID context
    INSERT INTO #IdMapping
    SELECT 
        udflm.Field_ID,
        udflm.List_Item_Id AS Old_List_Item_Id,
        dtk.List_Item_Id_To_Keep AS New_List_Item_Id
    FROM User_Defined_Fields_List_Master udflm
    JOIN #DuplicatesToKeep dtk 
        ON udflm.Field_ID = dtk.Field_ID 
        AND udflm.List_Item_Value = dtk.List_Item_Value
    WHERE udflm.List_Item_Id <> dtk.List_Item_Id_To_Keep;
       
    -- Update references in User_Meta_Data with Field_ID context
    UPDATE umd
    SET umd.Field_Value = CAST(im.New_List_Item_Id AS INT)
    FROM User_Meta_Data umd
    JOIN #IdMapping im 
        ON TRY_CAST(umd.Field_Value AS INT) = im.Old_List_Item_Id
        AND umd.Field_ID = im.Field_ID;

	-- Update references in Module_User_Defined_Field_Associations table
	UPDATE mudfa
	SET mudfa.List_Item_Id = im.New_List_Item_Id
	FROM Module_User_Defined_Field_Associations mudfa
	JOIN #IdMapping im
	ON  mudfa.List_Item_Id = im.Old_List_Item_Id
	AND mudfa.Field_Id = im.Field_ID;

	-- Update references in UDFS_Mapping_Field_Value_Associations table
	UPDATE umfva
	SET umfva.List_Item_Id = im.New_List_Item_Id
	FROM UDFS_Mapping_Field_Value_Associations umfva
	JOIN #IdMapping im
	ON  umfva.List_Item_Id = im.Old_List_Item_Id
	AND umfva.Field_Id = im.Field_ID;

	-- Update references in Admin_User_Data_Access_Restrictions table
	UPDATE adar
	SET adar.List_Item_Id = im.New_List_Item_Id
	FROM Admin_User_Data_Access_Restrictions adar
	JOIN #IdMapping im
	ON  adar.List_Item_Id = im.Old_List_Item_Id
	AND adar.Field_Id = im.Field_ID;

	-- Update references in Business_Role_User_Defined_Field_Associations table
	UPDATE brudfa
	SET brudfa.List_Item_Id = im.New_List_Item_Id
	FROM Business_Role_User_Defined_Field_Associations brudfa
	JOIN #IdMapping im
	ON  brudfa.List_Item_Id = im.Old_List_Item_Id
	AND brudfa.Field_Id = im.Field_ID;

	PRINT 'Foreign key references updated successfully.';
    
    -- Delete duplicate records in User_Defined_Fields_List_Master
    DELETE udflm
    FROM User_Defined_Fields_List_Master udflm
    JOIN #IdMapping im 
        ON udflm.List_Item_Id = im.Old_List_Item_Id
        AND udflm.Field_ID = im.Field_ID;

	PRINT 'Duplicate cleanup completed successfully.';
    
    -- Remove existing index on Field_ID, List_Item_Value
    IF EXISTS (
        SELECT 1 FROM sys.indexes 
        WHERE name = 'NclIndx_User_Defined_Fields_List_Master_List_Item_Value_Field_Id'
          AND object_id = OBJECT_ID('User_Defined_Fields_List_Master')
    )
    DROP INDEX NclIndx_User_Defined_Fields_List_Master_List_Item_Value_Field_Id 
	ON User_Defined_Fields_List_Master;

    -- Create new index with unique constraint on Field_ID, List_Item_Value
	CREATE UNIQUE NONCLUSTERED INDEX NclIndx_User_Defined_Fields_List_Master_List_Item_Value_Field_Id
	ON User_Defined_Fields_List_Master(Field_ID, List_Item_Value);
	PRINT 'Unique constraint added successfully.';
    
    -- Clean up temp tables
    DROP TABLE #DuplicatesToKeep;
    DROP TABLE #IdMapping;
    
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    
    PRINT 'Error occurred: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO
---- End of Script 33


DECLARE @CompletionPermissionId INT = 155;
DECLARE @BatchDeletePermissionId INT = 156;

SET IDENTITY_INSERT Constants_Role_Permissions ON;

IF NOT EXISTS (SELECT 1 FROM Constants_Role_Permissions WHERE User_Role_Permission_Id = @CompletionPermissionId)
BEGIN
    INSERT INTO Constants_Role_Permissions 
    (User_Role_Permission_Id,
    User_Role_Permission_Name,
    User_Role_Permission_Segment,
    User_Role_Permission_Level, 
    User_Role_Permission_Context_Id, 
    Locale_Settings)
    VALUES 
    (@CompletionPermissionId, 
    '{term_classroom_module_n} Completion', 
    'Corporate', 
    'Skill', 
    1, 
    NULL);
END

IF NOT EXISTS (SELECT 1 FROM Constants_Role_Permissions WHERE User_Role_Permission_Id = @BatchDeletePermissionId)
BEGIN
    INSERT INTO Constants_Role_Permissions 
    (User_Role_Permission_Id,
    User_Role_Permission_Name,
    User_Role_Permission_Segment,
    User_Role_Permission_Level, 
    User_Role_Permission_Context_Id, 
    Locale_Settings)
    VALUES 
    (@BatchDeletePermissionId, 
    'Delete Batch in {term_classroom_module_n}', 
    'Corporate', 
    'Skill', 
    1, 
    NULL);
END

SET IDENTITY_INSERT Constants_Role_Permissions OFF;

GO

DECLARE @AddModulePermissionId INT = 25;
DECLARE @DeliverModulePermissionId INT = 26;
DECLARE @AddBatchPermissionId INT = 32;
DECLARE @CompletionPermissionId INT = 155;
DECLARE @BatchDeletePermissionId INT = 156;

-- Guard checks
IF NOT EXISTS (SELECT 1 FROM Constants_Role_Permissions WHERE User_Role_Permission_Id = @CompletionPermissionId)
BEGIN
    THROW 50001, 'Permission 155 not found in Constants_Role_Permissions table', 1;
END

IF NOT EXISTS (SELECT 1 FROM Constants_Role_Permissions WHERE User_Role_Permission_Id = @BatchDeletePermissionId)
BEGIN
    THROW 50002, 'Permission 156 not found in Constants_Role_Permissions table', 1;
END

;WITH RolePermissionAnalysis AS (
    SELECT 
        User_Role_Name,
        User_Role_Context_Id,
        
        CASE WHEN 
            (MAX(CASE WHEN User_Role_Permission_Id = @AddModulePermissionId THEN 1 ELSE 0 END) = 1 OR
             MAX(CASE WHEN User_Role_Permission_Id = @DeliverModulePermissionId THEN 1 ELSE 0 END) = 1 OR
             MAX(CASE WHEN User_Role_Permission_Id = @AddBatchPermissionId THEN 1 ELSE 0 END) = 1) AND
            MAX(CASE WHEN User_Role_Permission_Id = @CompletionPermissionId THEN 1 ELSE 0 END) = 0
        THEN 1 ELSE 0 END AS ShouldAddCompletion,
        
        CASE WHEN 
            (MAX(CASE WHEN User_Role_Permission_Id = @AddModulePermissionId THEN 1 ELSE 0 END) = 1 OR
             MAX(CASE WHEN User_Role_Permission_Id = @AddBatchPermissionId THEN 1 ELSE 0 END) = 1) AND
            MAX(CASE WHEN User_Role_Permission_Id = @BatchDeletePermissionId THEN 1 ELSE 0 END) = 0
        THEN 1 ELSE 0 END AS ShouldAddBatchDelete
        
    FROM User_Roles 
    GROUP BY User_Role_Name, User_Role_Context_Id
)

INSERT INTO User_Roles (User_Role_Name, User_Role_Permission_Id, User_Role_Context_Id, Updated_On, User_Role_Context_Metadata)
SELECT User_Role_Name, @CompletionPermissionId, User_Role_Context_Id, GETDATE(), ''
FROM RolePermissionAnalysis WHERE ShouldAddCompletion = 1
UNION ALL
SELECT User_Role_Name, @BatchDeletePermissionId, User_Role_Context_Id, GETDATE(), ''
FROM RolePermissionAnalysis WHERE ShouldAddBatchDelete = 1;
GO
---- End of Script 34


-- Add column if it doesn't exist
IF COL_LENGTH('Skill_Users_Mapping', 'Is_Skill_Driven_Enrolment') IS NULL
BEGIN
    ALTER TABLE Skill_Users_Mapping
    ADD Is_Skill_Driven_Enrolment BIT NULL;

    -- Add default constraint for future inserts
    ALTER TABLE Skill_Users_Mapping
    ADD CONSTRAINT DF_Skill_Users_Mapping_Is_Skill_Driven_Enrolment DEFAULT 0 FOR Is_Skill_Driven_Enrolment;
END
ELSE
BEGIN
    -- Check if a default constraint exists for the column
    IF NOT EXISTS (
        SELECT 1
        FROM sys.default_constraints dc
        INNER JOIN sys.columns c ON c.default_object_id = dc.object_id
        WHERE dc.parent_object_id = OBJECT_ID('Skill_Users_Mapping')
          AND c.name = 'Is_Skill_Driven_Enrolment'
    )
    BEGIN
        -- Add default constraint if missing
        ALTER TABLE Skill_Users_Mapping
        ADD CONSTRAINT DF_Skill_Users_Mapping_Is_Skill_Driven_Enrolment DEFAULT 0 FOR Is_Skill_Driven_Enrolment;
    END
END
GO
---- End of Script 35


DECLARE @emailFooterImage NVARCHAR(MAX) = (SELECT TOP 1 Email_Footer_Image FROM Constants_Email_Types WHERE Email_Footer_Image IS NOT NULL AND Email_Footer_Image <> '')
DECLARE @newEmailTypeId int = 105

IF NOT EXISTS(SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = @newEmailTypeId)
BEGIN
	INSERT INTO Constants_Email_Types
	(
		Email_Type_Id,
		Email_Type_Description,
		Template_File_Path,
		Email_Placeholders,
		Email_Subject,
		Email_Header_Text,
		Email_Footer_Text,
		Email_Footer_Image,
		Configuration_MetaData,
		Locale_Settings
	)
	VALUES
	(
		@newEmailTypeId,
		'{term_ojt_1} Completion',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/OjtCompletionNotification.html',
		'skydiveTerminology,skydiveName,evaluatorName,evaluatorId,learnerName,completionDate,skydiveDescription,trainingObjective,venue,geolocation,startDate,endDate,assignedOn,dueDate,attemptCount,result,totalScore,completionDate',
		'Completion Summary for {{skydiveName}} with {{evaluatorName}}',
		'Dear {{learnerName}},<br /><br />You have completed the {{skydiveTerminology}} - {{skydiveName}}, with {{evaluatorName}} ({{evaluatorId}}) on {{completionDate}}.<br />Below is a quick summary of your performance in the {{skydiveTerminology}}:<br /><br /><hr><br />    <b>{{skydiveTerminology}} details:</b><br /><br />    - {{skydiveTerminology}} Description: {{skydiveDescription}}<br />    - Training Objectives: {{trainingObjective}}<br />    - Venue: {{venue}}<br />    - Geolocation: {{geolocation}}<br /><br /><hr><br />    <b>{{skydiveTerminology}} evaluation details:</b><br /><br />    - Start date: {{startDate}}<br />    - End date: {{endDate}}<br />    - Assigned On: {{assignedOn}}<br />    - Due date: {{dueDate}}<br />    - Attempts: {{attemptCount}}<br />    - Result: {{result}}<br />    - Total Score: {{totalScore}}<br />    - Completed On: {{completionDate}}',
		'Happy Learning!',
		@emailFooterImage,
		'{"managerTypesToCc":[99]}',
		NULL
	)
END


IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = @newEmailTypeId)
BEGIN
INSERT INTO Client_Email_Settings
(
	Email_Type_Id,
	Is_Enabled,
	Email_Subject,
	Email_Header_Text,
	Email_Footer_Text,
	Email_Footer_Image
)
VALUES
(
	@newEmailTypeId,
	0,
	'',
	'',
	'',
	''
)
END
GO
---- End of Script 36


IF(	
	SELECT 
		JSON_Value(setting_value, '$.webEntitlements.preferredExportUDFLimit') 
	FROM application_settings 
	WHERE setting_id = 33) IS NULL
BEGIN
	UPDATE application_settings 
	SET setting_value = JSON_MODIFY(setting_Value, '$.webEntitlements.preferredExportUDFLimit', 15)
	WHERE setting_id = 33
END
GO
---- End of Script 37


-- Add column if it doesn't exist
IF COL_LENGTH('Skill_Users_Mapping_DELETED', 'Is_Skill_Driven_Enrolment') IS NULL
BEGIN
    ALTER TABLE Skill_Users_Mapping_DELETED
    ADD Is_Skill_Driven_Enrolment BIT NULL;
END
GO
---- End of Script 38


IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 106)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		106,
		'Report hub export ready for download',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ReportHubExportProcessed.html',
		'displayName,date,reportName,reportHubScreenUrl',
		'Your Report is ready!',
		N'Hi <br><br>The following report is ready for download. <br>Report Name: {{reportName}} <br>Requested on: {{date}} <br>Requested by: {{displayName}} <br><br>Visit the report hub to download the report!',
		'Happy Learning!',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		N'{}',
		N'{}'
	)
END
GO


IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 106)
BEGIN
	INSERT INTO Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
	VALUES
	(
		106,
		1,
		1,
		null,
		'Your Report is ready!',
		N'Hi <br><br>The following report is ready for download. <br>Report Name: {{reportName}} <br>Requested on: {{date}} <br>Requested by: {{displayName}} <br><br>Visit the report hub to download the report!',
		'Happy Learning!',
		'',
		GETUTCDATE()
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 107)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		107,
		'Report hub export failed',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ReportHubExportProcessed.html',
		'displayName,date,reportName,reportHubScreenUrl',
		'Your Report download failed!',
		N'Hi <br><br>The following report download failed! <br>Report Name: {{reportName}} <br>Requested on: {{date}} <br>Requested by: {{displayName}} <br><br>Visit the Report Hub to initiate download again!',
		'Happy Learning!',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		N'{}',
		N'{}'
	)
END
GO


IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 107)
BEGIN
	INSERT INTO Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
	VALUES
	(
		107,
		1,
		1,
		null,
		'Your Report download failed!',
		N'Hi <br><br>The following report download failed! <br>Report Name: {{reportName}} <br>Requested on: {{date}} <br>Requested by: {{displayName}} <br><br>Visit the Report Hub to initiate download again!',
		'Happy Learning!',
		'',
		GETUTCDATE()
	)
END
GO



SET IDENTITY_INSERT Constants_Notification_Types ON
GO

IF NOT EXISTS (SELECT * FROM Constants_Notification_Types Where Notification_Type_Id = 101 AND Notification_Type_Name ='REPORT_HUB_EXPORT_READY_FOR_DOWNLOAD' )
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(101,'REPORT_HUB_EXPORT_READY_FOR_DOWNLOAD',N'Your Report ''{0}'' is ready! Click here to visit the Report Hub to download it.',null,null,1,'Report hub export ready for download')
END

IF NOT EXISTS (SELECT * FROM Constants_Notification_Types Where Notification_Type_Id = 102 AND Notification_Type_Name ='REPORT_HUB_EXPORT_FAILED' )
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(102,'REPORT_HUB_EXPORT_FAILED', N'Your Report ''{0}'' download failed! Click here to visit the Report Hub to initiate download again.',null,null,1,'Report hub export failed')
END

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO
---- End of Script 39


DECLARE @hideSchedulerForSubAdmin BIT = ISNULL((
    SELECT
        JSON_VALUE(value, '$.hideForSubAdmin')
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') w
    WHERE Setting_Id = 48 AND JSON_VALUE(w.value, '$.reportId') = 'schedulerReport'
), 0);

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.hideSchedulerForSubAdmin', @hideSchedulerForSubAdmin)
WHERE Setting_Id = 48;
GO

DECLARE @json NVARCHAR(MAX) = N'[]';

;WITH SchedularReportFiltered AS (
    SELECT
        w.[value]
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') w
    WHERE Setting_Id = 48 AND JSON_VALUE(w.value, '$.reportId') <> 'schedulerReport'
),
ReportHubUrlModified AS (
    SELECT
        CASE
            WHEN JSON_VALUE(value, '$.reportId') = 'reporthub' THEN
                JSON_MODIFY(
                    value,
                    '$.url',
                    LEFT(JSON_VALUE(value, '$.url'), CHARINDEX('#', JSON_VALUE(value, '$.url'))) + 'report-hub-and-scheduler'
                )
            ELSE value
        END as value
    FROM SchedularReportFiltered
)
SELECT 
    @json = JSON_MODIFY(@json, 'append $', JSON_QUERY(value)) 
FROM ReportHubUrlModified

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.adminReportItems', JSON_QUERY(REPLACE(@json, '\/', '/')))
WHERE Setting_Id = 48;
GO
---- End of Script 40


CREATE INDEX IX_UPH_UserId_AttributeUpdated 
ON User_Password_History (User_Id, Attribute_Updated)

GO
---- End of Script 41

DECLARE 
    @userLicenseUdfId INT = 0,
    @insertedLMSListItemId INT,
    @insertedLXPListItemId INT,
    @insertedTrialListItemId INT,
    @insertedNoLicenseListItemId INT,
    @userLicenseConfig NVARCHAR(MAX),
    @startTime DATETIME,
    @endTime DATETIME,
    @logMsg NVARCHAR(4000);

-- Table variable for list item inserts
DECLARE @ListItemIds TABLE (List_Item_Id INT, List_Item_Value NVARCHAR(50));

-- Table variable for capturing Field_ID insert
DECLARE @TempField TABLE (Field_ID INT);

BEGIN TRANSACTION;
BEGIN TRY
    -- Start time logging
    SET @startTime = GETDATE();
    SET @logMsg = '--- Process Started at ' + CONVERT(NVARCHAR, @startTime, 121) + ' ---';
    ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

	-- Get current config
    SELECT @userLicenseConfig = JSON_QUERY(Setting_Value, '$.clientDefaults.userLicenseConfig')
    FROM Application_Settings
    WHERE Setting_Id = 42;

	SET @userLicenseUdfId = CAST(JSON_VALUE(@userLicenseConfig, '$.userLicenceUdfId') AS INT);

    -- Check if UDF exists
    IF (@userLicenseUdfId IS NOT NULL AND EXISTS (SELECT 1 FROM Organisation_Meta_Data_Definitions_Collection WHERE Field_ID = @userLicenseUdfId ))
    BEGIN

		SET @logMsg = '--- LXP CLIENT ---';
		;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
        -- Extract existing values
        DECLARE @lmsUdfValue NVARCHAR(10), @lxpUdfValue NVARCHAR(10), @trialUdfValue NVARCHAR(10),@noLicenseAssignedUdfValue NVARCHAR(10);

		SELECT @lmsUdfValue = value
        FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
        WHERE LOWER([key]) LIKE 'lms%';

        SELECT @lxpUdfValue = value
        FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
        WHERE LOWER([key]) LIKE 'lxp%';

		-- Insert Trial if not exists
		IF NOT EXISTS (
			SELECT 1 FROM User_Defined_Fields_List_Master 
			WHERE Field_Id = @userLicenseUdfId AND List_Item_Value = 'Trial'
		)
		BEGIN
			SET @logMsg = '--- CREATING TRIAL LICENSE ---';
			;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
			INSERT INTO User_Defined_Fields_List_Master (Field_Id, List_Item_Value)
			OUTPUT INSERTED.List_Item_Id, INSERTED.List_Item_Value INTO @ListItemIds
			VALUES (@userLicenseUdfId, 'Trial');
		END
		ELSE
		BEGIN
			INSERT INTO @ListItemIds 
			SELECT List_Item_Id, List_Item_Value 
			FROM User_Defined_Fields_List_Master 
			WHERE Field_Id = @userLicenseUdfId AND List_Item_Value = 'Trial';
		END

		-- Insert No_License_Assigned if not exists
		IF NOT EXISTS (
			SELECT 1 FROM User_Defined_Fields_List_Master 
			WHERE Field_Id = @userLicenseUdfId AND List_Item_Value = 'No_License_Assigned'
		)
		BEGIN
			SET @logMsg = '--- CREATING NO_LICENSE_ASSIGNED LICENSE ---';
			;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
			INSERT INTO User_Defined_Fields_List_Master (Field_Id, List_Item_Value)
			OUTPUT INSERTED.List_Item_Id, INSERTED.List_Item_Value INTO @ListItemIds
			VALUES (@userLicenseUdfId, 'No_License_Assigned');
		END
		ELSE
		BEGIN
			INSERT INTO @ListItemIds 
			SELECT List_Item_Id, List_Item_Value 
			FROM User_Defined_Fields_List_Master 
			WHERE Field_Id = @userLicenseUdfId AND List_Item_Value = 'No_License_Assigned';
		END

        SELECT @trialUdfValue = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'Trial';
        SELECT @noLicenseAssignedUdfValue = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'No_License_Assigned';

        -- Update List_Master items
        UPDATE User_Defined_Fields_List_Master
        SET List_Item_Condition = CASE
            WHEN List_Item_Id = @lmsUdfValue THEN '{"licenseType":"LMS"}'
            WHEN List_Item_Id = @lxpUdfValue THEN '{"licenseType":"LXP"}'
            ELSE List_Item_Condition
        END
        WHERE Field_Id = @userLicenseUdfId;

        SET @logMsg = 'List_Master updated';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Update Application_Settings JSON
        UPDATE Application_Settings
        SET Setting_Value = JSON_MODIFY(
            JSON_MODIFY(Setting_Value, '$.clientDefaults.userLicenseConfig.userLicenceUdfValues.Trial', CAST(@trialUdfValue AS NVARCHAR(10))),
            '$.clientDefaults.userLicenseConfig.userLicenceUdfValues.No_License_Assigned', CAST(@noLicenseAssignedUdfValue AS NVARCHAR(10))
        )
        WHERE Setting_Id = 42;

        SET @logMsg = 'Application Settings JSON updated';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
    END
    ELSE
    BEGIN
		SET @logMsg = '--- LMS CLIENT ---';
		;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
        -- Create UDF
        INSERT INTO Organisation_Meta_Data_Definitions_Collection(Field_Name, Field_Type, Is_Mandatory, Is_System_Defined)
        OUTPUT INSERTED.Field_ID INTO @TempField
        VALUES ('User License', 'List', 1, 1);

        SELECT @userLicenseUdfId = Field_ID FROM @TempField;

        SET @logMsg = FORMATMESSAGE('User License UDF created: %d', @userLicenseUdfId);
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Batch insert license types
        INSERT INTO User_Defined_Fields_List_Master (Field_Id, List_Item_Value, List_Item_Condition)
        OUTPUT INSERTED.List_Item_Id, INSERTED.List_Item_Value INTO @ListItemIds
        VALUES
            (@userLicenseUdfId, 'LMS', '{"licenseType":"LMS"}'),
            (@userLicenseUdfId, 'LXP', '{"licenseType":"LXP"}'),
            (@userLicenseUdfId, 'Trial', NULL),
            (@userLicenseUdfId, 'No_License_Assigned', NULL);

        SELECT @insertedLMSListItemId = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'LMS';
        SELECT @insertedLXPListItemId = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'LXP';
        SELECT @insertedTrialListItemId = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'Trial';
        SELECT @insertedNoLicenseListItemId = List_Item_Id FROM @ListItemIds WHERE List_Item_Value = 'No_License_Assigned';

        SET @logMsg = FORMATMESSAGE('List_Items created: LMS=%d, LXP=%d, Trial=%d, No=%d', 
                                     @insertedLMSListItemId, @insertedLXPListItemId, @insertedTrialListItemId, @insertedNoLicenseListItemId);
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Update Application_Settings JSON
        SET @userLicenseConfig = FORMATMESSAGE(
            '{"userLicenceUdfId":%d,"userLicenceUdfValues": { "LMS": "%d","LXP": "%d","Trial":"%d","No_License_Assigned":"%d"}}',
            @userLicenseUdfId, @insertedLMSListItemId, @insertedLXPListItemId, @insertedTrialListItemId, @insertedNoLicenseListItemId
        );

        UPDATE Application_Settings
        SET Setting_Value = JSON_MODIFY(Setting_Value, '$.clientDefaults.userLicenseConfig', JSON_QUERY(@userLicenseConfig))
        WHERE Setting_Id = 42;

        SET @logMsg = 'Application Settings JSON created';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
    END

    COMMIT TRANSACTION;

    -- End time logging
    SET @endTime = GETDATE();
    SET @logMsg = FORMATMESSAGE('--- Process Completed at %s, Duration: %d seconds ---', 
                                CONVERT(NVARCHAR, @endTime, 121), DATEDIFF(SECOND, @startTime, @endTime));
    ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    DECLARE @errMsg NVARCHAR(4000) = ERROR_MESSAGE();
    ;RAISERROR('%s', 16, 1, @errMsg) WITH NOWAIT;
END CATCH

GO

---- End of Script 42

DISABLE TRIGGER TrgAfterInsertAndUpdate_User_Meta_Data ON User_Meta_Data;

DECLARE 
    @userLicenseUdfId INT = 0,
    @userLicenseConfig NVARCHAR(MAX),
    @startTime DATETIME,
    @endTime DATETIME,
    @logMsg NVARCHAR(4000);



-- Table variable for list item inserts
DECLARE @ListItemIds TABLE (List_Item_Id INT, List_Item_Value NVARCHAR(50));

-- Table variable for capturing Field_ID insert
DECLARE @TempField TABLE (Field_ID INT);

-- Variables for batch tracking
DECLARE @TotalToProcess INT = 0,
        @TotalProcessed INT = 0,
        @Remaining INT = 0;

BEGIN TRANSACTION;
BEGIN TRY
    -- Start time logging
    SET @startTime = GETDATE();
    SET @logMsg = '--- Process Started at ' + CONVERT(NVARCHAR, @startTime, 121) + ' ---';
    ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

    -- Get current config
    SELECT @userLicenseConfig = JSON_QUERY(Setting_Value, '$.clientDefaults.userLicenseConfig')
    FROM Application_Settings
    WHERE Setting_Id = 42;

    SET @userLicenseUdfId = CAST(JSON_VALUE(@userLicenseConfig, '$.userLicenceUdfId') AS INT);

    -- Extract existing values
    DECLARE @lmsUdfValue NVARCHAR(10), @lxpUdfValue NVARCHAR(10), @trialUdfValue NVARCHAR(10), @noLicenseAssignedUdfValue NVARCHAR(10);

    SELECT @lmsUdfValue = List_Item_Id  
    FROM User_Defined_Fields_List_Master
    WHERE Field_Id = @userLicenseUdfId AND LOWER([List_Item_Value]) LIKE 'lms%';

    SELECT @lxpUdfValue = List_Item_Id  
    FROM User_Defined_Fields_List_Master
    WHERE Field_Id = @userLicenseUdfId AND LOWER([List_Item_Value]) LIKE 'lxp%';

    SELECT @trialUdfValue = List_Item_Id  
    FROM User_Defined_Fields_List_Master
    WHERE Field_Id = @userLicenseUdfId AND LOWER([List_Item_Value]) = 'trial';

    SELECT @noLicenseAssignedUdfValue = List_Item_Id  
    FROM User_Defined_Fields_List_Master
    WHERE Field_Id = @userLicenseUdfId AND LOWER([List_Item_Value]) = 'no_license_assigned';
    print @userLicenseUdfId
    -- Check if User_Meta_Data has any entry for User License
    IF EXISTS (SELECT 1 FROM User_Meta_Data WHERE Field_Id = @userLicenseUdfId)
    BEGIN
        SET @logMsg = '--- LXP CLIENT ---';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Batch update inactive users
        DECLARE @BatchSize INT = 5000;
        DECLARE @RowsAffected INT = 1;

        -- Total inactive users needing update
        SELECT @TotalToProcess = COUNT(*)
        FROM User_Meta_Data umd
        INNER JOIN Users u ON umd.User_Id = u.User_Id
        WHERE u.User_Status = 2 
          AND umd.Field_Id = @userLicenseUdfId
          AND umd.Field_Value <> CAST(@noLicenseAssignedUdfValue AS NVARCHAR(150));

        SET @Remaining = @TotalToProcess;
        SET @TotalProcessed = 0;

        WHILE @RowsAffected > 0
        BEGIN
            UPDATE TOP(@BatchSize) umd
            SET umd.Field_Value = CAST(@noLicenseAssignedUdfValue AS NVARCHAR(150))
            FROM User_Meta_Data umd
            INNER JOIN Users u ON umd.User_Id = u.User_Id
            WHERE u.User_Status = 2 AND umd.Field_Id = @userLicenseUdfId
              AND umd.Field_Value <> CAST(@noLicenseAssignedUdfValue AS NVARCHAR(150));

            SET @RowsAffected = @@ROWCOUNT;
            SET @TotalProcessed += @RowsAffected;
            SET @Remaining = @TotalToProcess - @TotalProcessed;

            SET @logMsg = FORMATMESSAGE(
                'Batch of %d inactive users updated. Total processed: %d / %d. Remaining: %d',
                @RowsAffected, @TotalProcessed, @TotalToProcess, @Remaining
            );
            ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
        END

        -- Update Users with empty License
        UPDATE User_Meta_Data
        SET Field_Value = @lmsUdfValue
        WHERE Field_Id = @userLicenseUdfId AND Field_Value = '';

        SET @logMsg = 'Updated Users with empty Field_Value with LMS License';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
    END
    ELSE
    BEGIN
        SET @logMsg = '--- LMS CLIENT ---';
        ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

        -- Batch insert user metadata
        DECLARE @UserBatchSize INT = 5000;
        DECLARE @Processed INT = 1;

        -- Total users missing license entries
        SELECT @TotalToProcess = COUNT(*)
        FROM Users u
        WHERE NOT EXISTS (
            SELECT 1 FROM User_Meta_Data umd
            WHERE umd.User_Id = u.User_Id AND umd.Field_Id = @userLicenseUdfId
        );

        SET @Remaining = @TotalToProcess;
        SET @TotalProcessed = 0;

        WHILE @Processed > 0
        BEGIN
            INSERT INTO User_Meta_Data (User_Id, Field_Id, Field_Value, Updated_On)
            SELECT TOP (@UserBatchSize) u.User_Id, @userLicenseUdfId,
                   CASE WHEN u.User_Status = 2 THEN CAST(@noLicenseAssignedUdfValue AS NVARCHAR(150))
                        ELSE CAST(@lmsUdfValue AS NVARCHAR(150))
                   END, GETDATE()
            FROM Users u
            WHERE NOT EXISTS (
                SELECT 1 FROM User_Meta_Data umd
                WHERE umd.User_Id = u.User_Id AND umd.Field_Id = @userLicenseUdfId
            )
            ORDER BY u.User_Id;

            SET @Processed = @@ROWCOUNT;
            SET @TotalProcessed += @Processed;
            SET @Remaining = @TotalToProcess - @TotalProcessed;

            SET @logMsg = FORMATMESSAGE(
                'Batch inserted: %d users. Total processed: %d / %d. Remaining: %d',
                @Processed, @TotalProcessed, @TotalToProcess, @Remaining
            );
            ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;
        END
    END

    COMMIT TRANSACTION;

    -- End time logging
    SET @endTime = GETDATE();
    SET @logMsg = FORMATMESSAGE(
        '--- Process Completed at %s, Duration: %d seconds ---', 
        CONVERT(NVARCHAR, @endTime, 121), DATEDIFF(SECOND, @startTime, @endTime)
    );
    ;RAISERROR('%s', 0, 1, @logMsg) WITH NOWAIT;

END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    DECLARE @errMsg NVARCHAR(4000) = ERROR_MESSAGE();
    ;RAISERROR('%s', 16, 1, @errMsg) WITH NOWAIT;
END CATCH;
ENABLE TRIGGER TrgAfterInsertAndUpdate_User_Meta_Data ON User_Meta_Data;

GO  

---- End of Script 43

--Below query is used to recreate udf summary table 
BEGIN TRY
    BEGIN TRANSACTION;
	
	DECLARE @IndexSQL nvarchar(max) = '';

    -- Step 1: Drop UDF_Summary1 if it exists
    IF OBJECT_ID('dbo.UDF_Summary1', 'U') IS NOT NULL
        DROP TABLE dbo.UDF_Summary1;

    -- Step 2: Create UDF_Summary1 as an exact schema replica of UDF_Summary (without data)
    EXEC sp_executesql N'SELECT * INTO UDF_Summary1 FROM UDF_Summary WHERE 1 = 0';

    -- Step 3: Verify that UDF_Summary1 is empty
    DECLARE @RowCount INT;
    SELECT @RowCount = COUNT(*) FROM UDF_Summary1;

    IF @RowCount = 0
        PRINT 'UDF_Summary1 has been created successfully with 0 rows.'
    ELSE
    BEGIN
        PRINT 'WARNING: UDF_Summary1 contains ' + CAST(@RowCount AS NVARCHAR(10)) + ' rows. This is unexpected.';
        THROW 51000, 'Unexpected rows found in newly created UDF_Summary1.', 1;
    END

    -- Step 4: Verify the schema of UDF_Summary1
    PRINT 'Schema of UDF_Summary1:';
    SELECT 
        COLUMN_NAME, 
        DATA_TYPE, 
        CHARACTER_MAXIMUM_LENGTH, 
        IS_NULLABLE
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'UDF_Summary1'
    ORDER BY ORDINAL_POSITION;

    -- Step 5: Populate UDF_Summary1 
    DECLARE @sql NVARCHAR(MAX);
    SET @sql = 'INSERT INTO dbo.UDF_Summary1 (User_Id'

    SELECT @sql = @sql + ',
        Field_Value_' + CAST(Field_ID AS NVARCHAR(10)) + ',
        List_Item_Value_' + CAST(Field_ID AS NVARCHAR(10))
    FROM Organisation_Meta_Data_Definitions
    ORDER BY Field_ID

    SET @sql = @sql + ')
    SELECT DISTINCT umd.User_Id'

    SELECT @sql = @sql + ',
        MAX(CASE WHEN umd.Field_Id = ' + CAST(Field_ID AS NVARCHAR(10)) + ' THEN 
            CASE 
                WHEN ''' + Field_Type + ''' = ''List'' THEN NULLIF(umd.Field_Value, '''')
                WHEN ''' + Field_Type + ''' = ''String'' AND umd.Field_Value = '''' THEN NULL
                ELSE umd.Field_Value 
            END 
        END) AS Field_Value_' + CAST(Field_ID AS NVARCHAR(10)) + ',
        MAX(CASE WHEN umd.Field_Id = ' + CAST(Field_ID AS NVARCHAR(10)) + ' THEN 
            CASE 
                WHEN ''' + Field_Type + ''' = ''List'' THEN udflm.List_Item_Value 
                ELSE NULL 
            END 
        END) AS List_Item_Value_' + CAST(Field_ID AS NVARCHAR(10))
    FROM Organisation_Meta_Data_Definitions
    ORDER BY Field_ID

    SET @sql = @sql + '
    FROM User_Meta_Data umd
    LEFT JOIN User_Defined_Fields_List_Master udflm ON umd.Field_Id = udflm.Field_Id AND umd.Field_Value = CAST(udflm.List_Item_Id AS NVARCHAR(300))
    GROUP BY umd.User_Id'

    PRINT 'Populating UDF_Summary1 table...'
    EXEC sp_executesql @sql

    -- Verify the data
    SET @RowCount = (SELECT COUNT(*) FROM dbo.UDF_Summary1);
    PRINT 'Rows inserted into UDF_Summary1: ' + CAST(@RowCount AS NVARCHAR(10));

    IF @RowCount = 0
    BEGIN
        THROW 51001, 'No rows were inserted into UDF_Summary1.', 1;
    END
	
	SELECT @IndexSQL = @IndexSQL + '
	CREATE ' + 
		CASE WHEN I.is_unique = 1 THEN 'UNIQUE ' ELSE '' END +
		I.type_desc + ' INDEX ' + QUOTENAME(I.name) + 
		' ON dbo.UDF_Summary1 (' + 
		STRING_AGG(QUOTENAME(C.name) + 
			CASE WHEN IC.is_descending_key = 1 THEN ' DESC' ELSE ' ASC' END, ', ') 
			WITHIN GROUP (ORDER BY IC.key_ordinal) + ')' +
		CASE 
			WHEN I.has_filter = 1 THEN ' WHERE ' + I.filter_definition 
			ELSE '' 
		END + ';
	'
	FROM sys.indexes AS I
	JOIN sys.index_columns AS IC 
		ON I.object_id = IC.object_id AND I.index_id = IC.index_id
	JOIN sys.columns AS C 
		ON IC.object_id = C.object_id AND IC.column_id = C.column_id
	WHERE I.object_id = OBJECT_ID('dbo.UDF_Summary')
	  AND I.is_primary_key = 0      -- skip PKs (handled separately)
	  AND I.is_hypothetical = 0     -- skip hypothetical indexes
	  AND I.name IS NOT NULL
	GROUP BY I.name, I.is_unique, I.type_desc, I.has_filter, I.filter_definition;

	print @IndexSQL;


	IF @IndexSQL IS NOT NULL AND LEN(@IndexSQL) > 0
	BEGIN
		PRINT 'Creating indexes on UDF_Summary1...';
		EXEC sp_executesql @IndexSQL;
		PRINT 'Indexes recreated successfully on UDF_Summary1.';
	END
	ELSE
		PRINT 'No non-PK indexes found to copy from UDF_Summary.';


	--Drop existing UDF_Summary table
	DROP TABLE IF EXISTS dbo.UDF_Summary;
	PRINT 'Droppped table Udf_Summary';

	-- Rename Udf_Summary1 to Udf_Summary
	EXEC sp_rename 'dbo.UDF_Summary1', 'UDF_Summary';
	PRINT 'Renamed Udf_Summary1 to Udf_Summary'

    --  comit the transaction
    COMMIT TRANSACTION;
    PRINT 'Transaction committed successfully. UDF_Summary has been recreated and populated.';

END TRY
BEGIN CATCH
    -- If an error occurs, roll back the transaction
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    PRINT 'An error occurred. The transaction has been rolled back.';
    PRINT 'Error Number: ' + CAST(ERROR_NUMBER() AS NVARCHAR(10));
    PRINT 'Error Message: ' + ERROR_MESSAGE();

END CATCH

GO

-- End of script 44

-- create Customer_License_Details table

DECLARE @userLicenseId INT = 0;
DECLARE @userLicenseConfig NVARCHAR(MAX);
DECLARE @lmsUdfValue NVARCHAR(10),@lxpUdfValue NVARCHAR(10),@trialUdfValue NVARCHAR(10),@noLicenseAssignedUdfValue NVARCHAR(10);
DECLARE @lmsUsersCount INT = 0;
DECLARE @lxpUsersCount INT = 0;
DECLARE @trialUsersCount INT = 0;
DECLARE @noLicenseAssignedUsersCount INT = 0;
SET @userLicenseId = (SELECT Field_ID FROM Organisation_Meta_Data_Definitions_Collection WHERE Field_Name = 'User License')
SET @userLicenseConfig = (
SELECT JSON_QUERY(Setting_Value, '$.clientDefaults.userLicenseConfig')
FROM Application_Settings
WHERE Setting_Id = 42)
    
SELECT @lmsUdfValue = VALUE FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
WHERE LOWER([key]) LIKE 'lms%';
SELECT @lxpUdfValue = VALUE FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
WHERE LOWER([key]) LIKE 'lxp%';
SELECT @trialUdfValue = VALUE FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
WHERE LOWER([key]) = 'trial';
SELECT @noLicenseAssignedUdfValue = VALUE FROM OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
WHERE LOWER([key]) = 'no_license_assigned';
SET @lmsUsersCount = (SELECT COUNT(1) FROM User_Meta_Data WHERE Field_Id = @userLicenseId AND Field_Value = @lmsUdfValue)
SET @lxpUsersCount = (SELECT COUNT(1) FROM User_Meta_Data WHERE Field_Id = @userLicenseId AND Field_Value = @lxpUdfValue)
SET @trialUsersCount = (SELECT COUNT(1) FROM User_Meta_Data WHERE Field_Id = @userLicenseId AND Field_Value = @trialUdfValue)
SET @noLicenseAssignedUsersCount = (SELECT COUNT(1) FROM User_Meta_Data WHERE Field_Id = @userLicenseId AND Field_Value = @noLicenseAssignedUdfValue)
IF NOT EXISTS(SELECT * FROM information_schema.tables WHERE table_name = 'Customer_License_Details')
BEGIN
    CREATE TABLE Customer_License_Details (
    License_Type NVARCHAR(100),
    License_Procured INT,
    License_Consumed INT
    );
    INSERT INTO Customer_License_Details values
    ('Trial',10,@trialUsersCount),
    ('LMS',9999999,@lmsUsersCount),
    ('LXP',9999999,@lxpUsersCount),
    ('No_License_Assigned',9999999,@noLicenseAssignedUsersCount);
END
ELSE
BEGIN
    UPDATE Customer_License_Details
    SET License_Consumed = 
    CASE 
    WHEN License_Type = 'LMS' THEN @lmsUsersCount
    WHEN License_Type = 'LXP' THEN @lxpUsersCount
    WHEN License_Type = 'Trial' THEN @trialUsersCount
    WHEN License_Type = 'No_License_Assigned' THEN @noLicenseAssignedUsersCount
    END
    WHERE License_Type IN ('LMS','LXP','Trial','No_License_Assigned');
END
GO

-- end of script 45

-- Add clinetProducts key of not present in Application setting 42

UPDATE Application_Settings
SET Setting_Value = 
    CASE 
        WHEN JSON_VALUE(Setting_Value, '$.clientProducts') IS NULL 
		AND ISJSON(JSON_QUERY(Setting_Value, '$.clientProducts')) = 0
        THEN JSON_MODIFY(Setting_Value, '$.clientProducts', JSON_QUERY('[]'))
        ELSE Setting_Value
    END
WHERE Setting_Id=42;

GO

-- end of script 46




