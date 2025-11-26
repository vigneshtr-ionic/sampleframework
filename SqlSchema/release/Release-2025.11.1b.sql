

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


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER  PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
--DROP TABLE IF EXISTS #tblModuleSkillMappings
--DROP TABLE IF EXISTS #tmpModuleWithAllSkillsNormalised;

--NOTE: hardcoding this as 0 to disable DIS-22560 changes for 2025.1.1b release
SET @excludeTimeSpentColumn = 0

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
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name / Skills]')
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
DECLARE @isMultiTaggedLxpClient BIT;

SET @isMultiTaggedLxpClient = (select dbo.IsMultiSkillTaggingEnabledForLXP() AS BIT);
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
CREATE TABLE #tmpModuleWithAllSkillsNormalised(
	Module_Id INT,
	Skill_Id INT
)
CREATE TABLE #tblModuleSkillMappings(
	Module_Id INT,
	Skill_Names VARCHAR(MAX),
	Skill_Ids VARCHAR(MAX)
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
IF @isMultiTaggedLxpClient = 1
BEGIN
INSERT INTO #tmpModuleWithAllSkillsNormalised
SELECT 
M.Module_ID as Module_Id,
s.SkillId as Skill_Id
FROM #tblFilteredModuleIds tm
JOIN Modules M ON M.Module_ID = tm.Module_Id
Cross APPLY(
	select 
		ids.SkillId as SkillId
	from OPENJSON(M.All_Skill_Ids) WITH (SkillId INT '$') as ids
) as s
INSERT INTO #tblModuleSkillMappings
SELECT 
    tm.Module_ID AS Module_Id,
    STRING_AGG( S.Skill_Name,', ') as Skill_Names,
	STRING_AGG( S.Skill_Id,', ') as Skill_Ids
FROM #tmpModuleWithAllSkillsNormalised tm
JOIN Skills S ON S.Disprz_Skill_Id = tm.Skill_Id
GROUP BY tm.Module_Id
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
+ IIF(@isClassroomModulesExists = 1 AND ISNULL(@fetchIltDetails, 0) = 0, 'Module_Name + CASE WHEN (Batch_Name is not null) then ''-'' + Batch_Name else '''' end', 'Module_Name') + ' as ' + @aliasModuleName + ', ' 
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
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + 
IIF((@isMultiTaggedLxpClient = 1 AND ISNULL(@isReport,0) = 1),'ISNULL(tbmsm.Skill_Names,Skill_Name)','Skill_Name') +' as ' + @aliasSkillName  +
IIF((@isMultiTaggedLxpClient = 1 AND ISNULL(@isReport,0) = 0),',ISNULL(tbmsm.Skill_Names,Skill_Name) AS SkillNames,
ISNULL(tbmsm.Skill_Ids,Skills.Skill_Id) AS SkillIds','') +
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
' + IIF(@fetchIltDetails = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial + 
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner 
+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',', Instructors, InstructorIds as '+@aliasInstructorUserIds)
,'') + '
' + IIF(@fetchIltDetails = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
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

IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12', 'EncryptionTest','DisprzIndiaEncrypted')) and ISNULL(@isJourneyFlow, 0) = 0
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
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id '
+IIF((@isMultiTaggedLxpClient = 1),'
LEFT JOIN #tblModuleSkillMappings tbmsm ON tbmsm.Module_Id = Modules.Module_Id ','')+
'INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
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


---- End of Script 10


/****** Object:  UserDefinedFunction [dbo].[IsMultiSkillTaggingEnabledForLXP]    Script Date: 11-07-2025 09:30:12 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO

---- End of Script 2

CREATE OR ALTER  FUNCTION [dbo].[IsMultiSkillTaggingEnabledForLXP]()
RETURNS BIT
AS
BEGIN
    DECLARE @SETTINGS__SYSTEM_CONFIGURATION INT = 42
	DECLARE @isMultiSkillTagging BIT = 0
	SELECT 
		@isMultiSkillTagging = 1
	FROM Application_Settings
	WHERE Setting_Id = @SETTINGS__SYSTEM_CONFIGURATION AND 
	JSON_VALUE(Setting_Value,'$.lxpConfigurations.defaults.enableMultiSkilltagging') = CAST( 1 AS BIT);
	RETURN @isMultiSkillTagging
END
GO


---- End of Script 11


CREATE OR ALTER VIEW Modules_All_Skills_View AS 
SELECT
	m.Module_ID, 
	s.Skill_ID 
FROM Modules m
JOIN Skills s on ((s.Disprz_Skill_Id in (SELECT value FROM OPENJSON(m.All_Skill_Ids)) )
OR (m.Skill_id = s.Skill_id))
---- End of Script 12


CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsert_Leaderboard_Log] 
ON [dbo].[Leaderboard_Log]
FOR INSERT
AS  
BEGIN
    SET NOCOUNT ON;

    DECLARE @userId INT;  
    DECLARE @eventDate DATETIME;
    DECLARE @pointsEarned DECIMAL(18,2);
    DECLARE @skillId INT;

    DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR 
        SELECT User_Id, Points_Earned, Event_Date, Skill_Id FROM INSERTED;

    OPEN leaderboard_log_trg_cursor;  
    FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId, @pointsEarned, @eventDate, @skillId;

    -- Get timezone offset
    DECLARE @timezoneOffset BIGINT;
    DECLARE @TimezoneName VARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = 13);

    IF NOT EXISTS (SELECT 1 FROM SYS.time_zone_info WHERE name = @TimezoneName)
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE(), GETUTCDATE());
    ELSE 
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE() AT TIME ZONE @TimezoneName, GETUTCDATE());

    SET @eventDate = SWITCHOFFSET(@eventDate, @timezoneOffset);

    WHILE @@FETCH_STATUS = 0  
    BEGIN
        DECLARE @skillAggregatesJson VARCHAR(MAX);

        -- Try UPDATE first
        UPDATE Leaderboard_Monthly_Summary
        SET 
            Points_Earned = ISNULL(Points_Earned, 0.0) + ISNULL(@pointsEarned, 0.0),
            Updated_On = GETUTCDATE(),
            Skill_Aggregates = CASE 
                WHEN @skillId IS NOT NULL THEN
                    CASE 
                        WHEN Skill_Aggregates IS NULL THEN
                            (SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH)
                        WHEN EXISTS (
                            SELECT skillId 
                            FROM OPENJSON(Skill_Aggregates)
                            WITH (
                                skillId INT '$.skillId',
                                pointsEarned DECIMAL(18,2) '$.pointsEarned'
                            )
                            WHERE skillId = @skillId
                        ) THEN
                            (SELECT 
                                skillId,
                                CASE WHEN skillId = @skillId THEN ISNULL(pointsEarned,0.0) + ISNULL(@pointsEarned,0.0) 
                                     ELSE ISNULL(pointsEarned,0.0) 
                                END AS pointsEarned
                             FROM OPENJSON(Skill_Aggregates)
                             WITH (
                                skillId INT '$.skillId',
                                pointsEarned DECIMAL(18,2) '$.pointsEarned'
                             )
                             FOR JSON PATH)
                        ELSE
                            JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
                    END
                ELSE Skill_Aggregates
            END
        WHERE User_Id = @userId 
          AND Year = DATEPART(YEAR, @eventDate) 
          AND Month = DATEPART(MONTH, @eventDate);

        -- If no rows updated, INSERT new record
        IF @@ROWCOUNT = 0
        BEGIN
            BEGIN TRY
                IF @skillId IS NOT NULL
                BEGIN
                    SET @skillAggregatesJson = (SELECT @skillId AS skillId, ISNULL(@pointsEarned, 0.0) AS pointsEarned FOR JSON PATH);
                END

                INSERT INTO Leaderboard_Monthly_Summary (User_Id, Year, Month, Points_Earned, Skill_Aggregates, Updated_On)
                VALUES (@userId, DATEPART(YEAR, @eventDate), DATEPART(MONTH, @eventDate), 
                        ISNULL(@pointsEarned, 0.0), @skillAggregatesJson, GETUTCDATE());
            END TRY
            BEGIN CATCH
                -- If duplicate key error (2627), ignore it as another thread already inserted
                IF ERROR_NUMBER() = 2627
                BEGIN
                    -- Retry the UPDATE since the record now exists
                    UPDATE Leaderboard_Monthly_Summary
                    SET 
                        Points_Earned = ISNULL(Points_Earned, 0.0) + ISNULL(@pointsEarned, 0.0),
                        Updated_On = GETUTCDATE(),
                        Skill_Aggregates = CASE 
                            WHEN @skillId IS NOT NULL THEN
                                CASE 
                                    WHEN Skill_Aggregates IS NULL THEN
                                        (SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH)
                                    WHEN EXISTS (
                                        SELECT skillId 
                                        FROM OPENJSON(Skill_Aggregates)
                                        WITH (
                                            skillId INT '$.skillId',
                                            pointsEarned DECIMAL(18,2) '$.pointsEarned'
                                        )
                                        WHERE skillId = @skillId
                                    ) THEN
                                        (SELECT 
                                            skillId,
                                            CASE WHEN skillId = @skillId THEN ISNULL(pointsEarned,0.0) + ISNULL(@pointsEarned,0.0) 
                                                 ELSE ISNULL(pointsEarned,0.0) 
                                            END AS pointsEarned
                                         FROM OPENJSON(Skill_Aggregates)
                                         WITH (
                                            skillId INT '$.skillId',
                                            pointsEarned DECIMAL(18,2) '$.pointsEarned'
                                         )
                                         FOR JSON PATH)
                                    ELSE
                                        JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
                                END
                            ELSE Skill_Aggregates
                        END
                    WHERE User_Id = @userId 
                      AND Year = DATEPART(YEAR, @eventDate) 
                      AND Month = DATEPART(MONTH, @eventDate);
                END
                ELSE
                    THROW;
            END CATCH
        END

        FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId, @pointsEarned, @eventDate, @skillId;
    END

    CLOSE leaderboard_log_trg_cursor;  
    DEALLOCATE leaderboard_log_trg_cursor;
END
GO
---- End of Script 13


CREATE OR ALTER TRIGGER [dbo].[TrgAfterUpdate_Leaderboard_Log] 
ON [dbo].[Leaderboard_Log]
FOR UPDATE
AS  
BEGIN
    SET NOCOUNT ON;

    DECLARE @userId INT;  
    DECLARE @eventIdentifier NVARCHAR(400);
    DECLARE @eventDate DATETIME;
    DECLARE @eventDateForTempDeletedTable DATETIME;
    DECLARE @pointsEarned DECIMAL(18,2);
    DECLARE @eventEntityId INT;
    DECLARE @deletedPointsEarned DECIMAL(18,2);
    DECLARE @skillId INT;

    DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR 
        SELECT User_Id, Event_Identifier, Event_Date, Points_Earned, Event_Entity_Id, Skill_Id 
        FROM INSERTED;

    OPEN leaderboard_log_trg_cursor;  
    FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId, @eventIdentifier, @eventDate, @pointsEarned, @eventEntityId, @skillId;

    -- Get timezone offset
    DECLARE @timezoneOffset BIGINT;
    DECLARE @TimezoneName VARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = 13);

    IF NOT EXISTS (SELECT 1 FROM SYS.time_zone_info WHERE name = @TimezoneName)
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE(), GETUTCDATE());
    ELSE 
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE() AT TIME ZONE @TimezoneName, GETUTCDATE());

    SET @eventDateForTempDeletedTable = @eventDate;
    SET @eventDate = SWITCHOFFSET(@eventDate, @timezoneOffset);

    WHILE @@FETCH_STATUS = 0  
    BEGIN
        DECLARE @skillAggregatesJson VARCHAR(MAX);

        -- Try UPDATE first
        SET @deletedPointsEarned = (
            SELECT Points_Earned 
            FROM DELETED 
            WHERE User_Id = @userId 
              AND Event_Identifier = @eventIdentifier 
              AND Event_Date = @eventDateForTempDeletedTable 
              AND Event_Entity_Id = @eventEntityId
        );

        UPDATE Leaderboard_Monthly_Summary
        SET 
            Points_Earned = ISNULL(Points_Earned, 0.0) + (ISNULL(@pointsEarned, 0.0) - ISNULL(@deletedPointsEarned, 0.0)),
            Updated_On = GETUTCDATE(),
            Skill_Aggregates = CASE 
                WHEN @skillId IS NOT NULL THEN
                    CASE 
                        WHEN Skill_Aggregates IS NULL THEN
                            (SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH)
                        WHEN EXISTS (
                            SELECT skillId 
                            FROM OPENJSON(Skill_Aggregates)
                            WITH (
                                skillId INT '$.skillId',
                                pointsEarned DECIMAL(18,2) '$.pointsEarned'
                            )
                            WHERE skillId = @skillId
                        ) THEN
                            (SELECT 
                                skillId,
                                CASE WHEN skillId = @skillId THEN ISNULL(pointsEarned,0.0) + (ISNULL(@pointsEarned,0.0) - ISNULL(@deletedPointsEarned,0.0)) 
                                     ELSE ISNULL(pointsEarned,0.0) END AS pointsEarned
                             FROM OPENJSON(Skill_Aggregates)
                             WITH (
                                skillId INT '$.skillId',
                                pointsEarned DECIMAL(18,2) '$.pointsEarned'
                             )
                             FOR JSON PATH)
                        ELSE
                            JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
                    END
                ELSE Skill_Aggregates
            END
        WHERE User_Id = @userId 
          AND Year = DATEPART(YEAR, @eventDate) 
          AND Month = DATEPART(MONTH, @eventDate);

        -- If no rows updated, INSERT new record
        IF @@ROWCOUNT = 0
        BEGIN
            BEGIN TRY
                IF @skillId IS NOT NULL
                BEGIN
                    SET @skillAggregatesJson = (SELECT @skillId AS skillId, ISNULL(@pointsEarned, 0.0) AS pointsEarned FOR JSON PATH);
                END

                INSERT INTO Leaderboard_Monthly_Summary (User_Id, Year, Month, Points_Earned, Skill_Aggregates, Updated_On)
                VALUES (@userId, DATEPART(YEAR, @eventDate), DATEPART(MONTH, @eventDate), 
                        ISNULL(@pointsEarned, 0.0), @skillAggregatesJson, GETUTCDATE());
            END TRY
            BEGIN CATCH
                -- If duplicate key error (2627), ignore it as another thread already inserted
                IF ERROR_NUMBER() = 2627
                BEGIN
                    -- Retry the UPDATE since the record now exists
                    UPDATE Leaderboard_Monthly_Summary
                    SET 
                        Points_Earned = ISNULL(Points_Earned, 0.0) + (ISNULL(@pointsEarned, 0.0) - ISNULL(@deletedPointsEarned, 0.0)),
                        Updated_On = GETUTCDATE(),
                        Skill_Aggregates = CASE 
                            WHEN @skillId IS NOT NULL THEN
                                CASE 
                                    WHEN Skill_Aggregates IS NULL THEN
                                        (SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH)
                                    WHEN EXISTS (
                                        SELECT skillId 
                                        FROM OPENJSON(Skill_Aggregates)
                                        WITH (
                                            skillId INT '$.skillId',
                                            pointsEarned DECIMAL(18,2) '$.pointsEarned'
                                        )
                                        WHERE skillId = @skillId
                                    ) THEN
                                        (SELECT 
                                            skillId,
                                            CASE WHEN skillId = @skillId THEN ISNULL(pointsEarned,0.0) + (ISNULL(@pointsEarned,0.0) - ISNULL(@deletedPointsEarned,0.0)) 
                                                 ELSE ISNULL(pointsEarned,0.0) END AS pointsEarned
                                         FROM OPENJSON(Skill_Aggregates)
                                         WITH (
                                            skillId INT '$.skillId',
                                            pointsEarned DECIMAL(18,2) '$.pointsEarned'
                                         )
                                         FOR JSON PATH)
                                    ELSE
                                        JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((SELECT @skillId AS skillId, ISNULL(@pointsEarned,0.0) AS pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
                                END
                            ELSE Skill_Aggregates
                        END
                    WHERE User_Id = @userId 
                      AND Year = DATEPART(YEAR, @eventDate) 
                      AND Month = DATEPART(MONTH, @eventDate);
                END
                ELSE
                    THROW;
            END CATCH
        END

        FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId, @eventIdentifier, @eventDate, @pointsEarned, @eventEntityId, @skillId;
    END

    CLOSE leaderboard_log_trg_cursor;  
    DEALLOCATE leaderboard_log_trg_cursor;
END
GO
---- End of Script 14


CREATE OR ALTER   PROCEDURE [dbo].[FilterModuleIds]
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleType INT,
	@partnerId INT,
	@moduleIds VARCHAR(MAX),
	@journeyId INT,
	@journeyIds VARCHAR(MAX) = NULL,
	@primaryTags NVARCHAR(MAX) = NULL,
	@secondaryTags NVARCHAR(MAX) = NULL,
	@skillIds NVARCHAR(MAX) = NULL
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredModuleIds

	DECLARE @moocAggregatorRange INT = 10000 - 1;
	DECLARE @isMultiSkillTaggingEnabled BIT;
	SET @isMultiSkillTaggingEnabled = dbo.IsMultiSkillTaggingEnabledForLXP();

	-- If MultiSkillTagging is OFF and no skill is linked, proceed normally
	-- If MultiSkillTagging is ON, dynamic joins will use JSON skill mapping

	CREATE TABLE #tblFilteredModuleIds
	(
		Module_Id INT
	);

	DECLARE @Query AS NVARCHAR(MAX);

	SET @Query = N'
	INSERT INTO #tblFilteredModuleIds
	SELECT DISTINCT M.Module_Id
	FROM Modules M
	' + 
	IIF((ISNULL(@programId,0) > 0 AND @isMultiSkillTaggingEnabled = 0),
	   'INNER JOIN Skills ON M.Skill_Id = Skills.Skill_Id 
		INNER JOIN Programs ON Skills.Program_Id = Programs.Program_Id', '') + '
	' + 
	IIF((ISNULL(@programId,0) > 0 AND @isMultiSkillTaggingEnabled = 1),
	   'INNER JOIN Skills ON (
				Skills.Skill_Id IN (
					SELECT s2.Skill_Id 
					FROM OPENJSON(M.All_Skill_Ids)
					WITH (SkillId INT ''$'') AS js
					INNER JOIN Skills s2 ON js.SkillId = s2.Disprz_Skill_Id
					WHERE ISJSON(M.All_Skill_Ids) = 1
				)
				OR M.Skill_ID = Skills.Skill_Id
			)
		INNER JOIN Programs ON Skills.Program_Id = Programs.Program_Id', '') + '
	' + 
	IIF(ISNULL(@primaryTags,'') <> '', 
		'INNER JOIN Module_Tag_Mapping primaryTagMapping ON primaryTagMapping.Module_Id = M.Module_ID 
		 INNER JOIN Module_Tags primaryModuleTag ON primaryTagMapping.Tag_Id = primaryModuleTag.Tag_Id 
		 AND (
				primaryModuleTag.Tag_Name IN (SELECT TRIM(Value) FROM STRING_SPLIT(''' +  @primaryTags + ''',''|'')) 
				AND primaryModuleTag.Is_Primary = 1
			)', '') + ' 
	' + 
	IIF(ISNULL(@secondaryTags,'') <> '', 
		'INNER JOIN Module_Tag_Mapping secondaryTagMapping ON secondaryTagMapping.Module_Id = M.Module_ID 
		 INNER JOIN Module_Tags secondaryModuleTag ON secondaryTagMapping.Tag_Id = secondaryModuleTag.Tag_Id 
		 AND (
				secondaryModuleTag.Tag_Name IN (SELECT TRIM(Value) FROM STRING_SPLIT(''' +  @secondaryTags + ''',''|'')) 
				AND secondaryModuleTag.Is_Primary = 0
			)', '') + ' 
	' + 
	IIF((@skillIds IS NOT NULL AND @skillIds <> '' AND @isMultiSkillTaggingEnabled = 0), 
		'INNER JOIN (SELECT value FROM STRING_SPLIT('''+@skillIds+''', '','')) s ON s.value = M.Skill_Id', '') + '
	' + 
	IIF((@skillIds IS NOT NULL AND @skillIds <> '' AND @isMultiSkillTaggingEnabled = 1), 
		'INNER JOIN (SELECT CAST(value AS INT) AS SkillId FROM STRING_SPLIT(''' + @skillIds + ''', '','')) s 
			ON (
				s.SkillId IN (
					SELECT s2.Skill_Id 
					FROM OPENJSON(M.All_Skill_Ids)
					WITH (SkillId INT ''$'') AS js
					INNER JOIN Skills s2 ON js.SkillId = s2.Disprz_Skill_Id
					WHERE ISJSON(M.All_Skill_Ids) = 1
				)
				OR s.SkillId = M.Skill_Id
			)', '') + '
	' + 
	IIF(NULLIF(@partnerId, 0) IS NOT NULL, 
		'LEFT JOIN MOOC_Partners_View MPV 
			ON IIF(M.Module_Metadata = '''',0,CAST(JSON_VALUE(M.Module_Metadata,''$.moduleCourseType'') AS INT)) 
			BETWEEN MPV.id AND (MPV.id + '+CAST(@moocAggregatorRange AS VARCHAR)+') 
			AND MPV.id >= 20000 AND MPV.id = ' + CAST(@partnerId AS VARCHAR(10)), '') + '
	WHERE 
	(M.Module_State IN (2,4)  
		OR (M.Module_Type = 4 AND M.Module_State IN (2,3)) 
		OR (M.Module_Type = 2 AND M.Module_State = 1))
	' +
	IIF(@moduleId IS NOT NULL, ' AND M.Module_Id = ' + CAST(@moduleId AS VARCHAR(10)) ,'') +
	IIF(@skillId IS NOT NULL AND @isMultiSkillTaggingEnabled = 0, ' AND M.Skill_Id = ' + CAST(@skillId AS VARCHAR(10)) ,'') +
	IIF(@skillId IS NOT NULL AND @isMultiSkillTaggingEnabled = 1, 
	' AND (
			EXISTS (
				SELECT 1 
				FROM OPENJSON(M.All_Skill_Ids)
				WITH (SkillId INT ''$'') AS js
				INNER JOIN Skills s2 ON js.SkillId = s2.Disprz_Skill_Id
				WHERE ISJSON(M.All_Skill_Ids) = 1 AND s2.Skill_Id = ' + CAST(@skillId AS VARCHAR(10)) + '
			)
			OR M.Skill_Id = ' + CAST(@skillId AS VARCHAR(10)) + '
		)', '') +
	IIF(@programId IS NOT NULL, ' AND Programs.Program_Id = ' + CAST(@programId AS VARCHAR(10)) ,'') +
	IIF(@moduleType IS NOT NULL, ' AND M.Module_Type = ' + CAST(@moduleType AS VARCHAR(10)) ,'') +
	IIF(@moduleIds IS NOT NULL, ' AND M.Module_Id IN (SELECT value FROM STRING_SPLIT(''' +  @moduleIds + ''','',''))' ,'') + 
	CASE WHEN NULLIF(@partnerId, 0) IS NOT NULL THEN
	'
	AND
	(
		(
			M.Module_Type = 1
			AND (
				IIF(M.Module_Metadata = '''',0,CAST(JSON_VALUE(M.Module_Metadata,''$.moduleCourseType'') AS INT)) = ' + CAST(@partnerId AS VARCHAR(10)) + '
				OR MPV.id IS NOT NULL
			)
		)
		OR
		(
			M.Module_Type = 3
			AND EXISTS (
				SELECT 1
				FROM MOOC_Course_Catalog MCC
				INNER JOIN MOOC_PARTNERS MP ON MCC.Partner_Id = MP.Partner_Id
				WHERE M.Module_LessonId = MCC.MOOC_Course_ID 
				AND MCC.Partner_Id = ' + CAST(@partnerId AS VARCHAR(10)) + '
			)
		)
	)
	'
	ELSE
	''
	END;

	EXEC(@Query);

	IF @journeyId IS NOT NULL
	BEGIN
		DELETE F
		FROM #tblFilteredModuleIds F
		LEFT JOIN Journey_Mandatory_Learning JML 
			ON F.Module_Id = JML.Learning_Item_Id 
			AND JML.journey_id = @journeyId 
			AND JML.Order_No IS NOT NULL
		WHERE  JML.Learning_Item_Id IS NULL 
			OR JML.Learning_Item_Type != 1;
	END;

	IF @journeyIds IS NOT NULL
	BEGIN
		DELETE F
		FROM #tblFilteredModuleIds F
		LEFT JOIN Journey_Mandatory_Learning JML 
			ON F.Module_Id = JML.Learning_Item_Id 
			AND JML.journey_id IN (SELECT value FROM STRING_SPLIT(@journeyIds,',')) 
			AND JML.Order_No IS NOT NULL
		WHERE  JML.Learning_Item_Id IS NULL 
			OR JML.Learning_Item_Type != 1;
	END;

	SELECT * FROM #tblFilteredModuleIds;

END

GO
---- End of Script 15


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

	SET @searchTextList =  REPLACE(@searchTextList,'''','''''')


	SET @sqlquery = ''
        SET @searchCount = 0 
	SET @totalCount = 0 
	SET @relevantCount = 0 
	SET @othersCount = 0 
	SET @onlyMeCount = 0 

	DECLARE @isMultiSkillTaggingEnabled BIT;
	SET @isMultiSkillTaggingEnabled = dbo.IsMultiSkillTaggingEnabledForLXP()

	DECLARE @Disprz_Skill_Id INT;
	SELECT @Disprz_Skill_Id = Disprz_Skill_Id FROM Skills WHERE Skill_ID = @skillId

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
		SELECT 
			MAX(Module_Id) AS moduleId,
			Module_Name AS moduleName
		FROM Modules M
		WHERE 
			(
				@isMultiSkillTaggingEnabled = 1
				AND (
					EXISTS (
						SELECT 1 
						FROM OPENJSON(M.All_Skill_Ids) 
						WITH (SkillId INT '$')
						WHERE SkillId = @Disprz_Skill_Id
					)
					OR M.Skill_ID = @skillId
				)
			)
			OR 
			(
				@isMultiSkillTaggingEnabled = 0
				AND M.Skill_ID = @skillId
			)
		GROUP BY ISNULL(Parent_Module_Id, Module_Id), Module_Name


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

---- End of Script 16


/****** Object:  View [dbo].[Skill_Master_Modules_Accessibility_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[Skill_Master_Modules_Accessibility_View] AS
WITH 
cteTrainerUsers AS (
    SELECT user_Id 
    FROM Users 
    WHERE User_Contexts LIKE '%1%' -- SKILL_MASTER
),
cteSettings AS (
    SELECT dbo.IsMultiSkillTaggingEnabledForLXP() AS isMultiSkillTaggingEnabled
),
-- Produce one row per module per effective skill (each extra skill from JSON; if none, module's own skill)
cteModuleSkills AS (
    SELECT 
        M.Module_ID,
        ISNULL(sku.SkillId, S.Skill_ID) AS Skill_Effective_Id
    FROM Modules M
    INNER JOIN Skills S ON M.Skill_Id = S.Skill_Id
    CROSS JOIN cteSettings cs
    OUTER APPLY (
        SELECT s2.Skill_ID AS SkillId
        FROM OPENJSON(M.All_Skill_Ids) WITH (SkillId INT '$') AS bn
        INNER JOIN Skills s2 ON bn.SkillId = s2.Disprz_Skill_Id
		WHERE ISJSON(M.All_Skill_Ids) = 1
    ) AS sku
	WHERE EXISTS (
		SELECT 1 FROM cteSettings WHERE isMultiSkillTaggingEnabled = 1
	)
),
-- Precompute permission flags per user + skill to avoid repeatedly joining user_roles+skill_users_mapping
ctePermissions AS (
    SELECT 
        SU.User_Id,
        SU.Skill_ID,
        MAX(CASE WHEN UR.User_Role_Permission_Id IN (27,31) THEN 1 ELSE 0 END) AS Has_SelfPaced,   -- 27/31
        MAX(CASE WHEN UR.User_Role_Permission_Id = 2 THEN 1 ELSE 0 END) AS Has_Author_2,            -- 2
        MAX(CASE WHEN UR.User_Role_Permission_Id = 28 THEN 1 ELSE 0 END) AS Has_MOOC,              -- 28
        MAX(CASE WHEN UR.User_Role_Permission_Id = 16 THEN 1 ELSE 0 END) AS Has_MOOC_Author_16,    -- 16
        MAX(CASE WHEN UR.User_Role_Permission_Id = 29 THEN 1 ELSE 0 END) AS Has_Live_29,           -- 29
        MAX(CASE WHEN UR.User_Role_Permission_Id = 13 THEN 1 ELSE 0 END) AS Has_Live_13,           -- 13
        MAX(CASE WHEN UR.User_Role_Permission_Id = 14 THEN 1 ELSE 0 END) AS Has_Live_14,           -- 14
        MAX(CASE WHEN UR.User_Role_Permission_Id = 15 THEN 1 ELSE 0 END) AS Has_Live_15,           -- 15
        MAX(CASE WHEN UR.User_Role_Permission_Id IN (30,32,155,156) THEN 1 ELSE 0 END) AS Has_Classroom, -- 30,32,155,156
        MAX(CASE WHEN UR.User_Role_Permission_Id = 25 THEN 1 ELSE 0 END) AS Has_Classroom_25,      -- 25
        MAX(CASE WHEN UR.User_Role_Permission_Id = 26 THEN 1 ELSE 0 END) AS Has_Classroom_26       -- 26
    FROM user_roles UR
    INNER JOIN Skill_users_mapping SU ON UR.user_role_name = SU.skill_user_role_name
    GROUP BY SU.User_Id, SU.Skill_ID
)

-- ===========================
-- SELF PACED (Module_Type = 1)
-- ===========================
SELECT
    U.User_Id,
    ISNULL(MS.Skill_Effective_Id,M.Skill_ID) AS Skill_Id,
    M.Module_Id
FROM Modules M
LEFT JOIN cteModuleSkills MS ON MS.Module_ID = M.Module_ID
CROSS JOIN cteTrainerUsers U
CROSS JOIN cteSettings
LEFT JOIN ctePermissions P ON P.User_Id = U.User_Id AND P.Skill_ID = ISNULL(MS.Skill_Effective_Id,M.Skill_ID)
WHERE M.Module_Type = 1
  AND NOT EXISTS (
        SELECT 1
        FROM Module_Audiences MA
        JOIN Modules ON MA.Module_ID = Modules.Module_ID
        WHERE M.Module_ID = MA.Module_ID 
          AND MA.User_Id = U.User_Id
          AND Modules.Module_Author <> U.User_Id
    )
  AND (
        -- direct permission 27/31
        COALESCE(P.Has_SelfPaced, 0) = 1
        OR
        -- else: permission 2 + author/privateauthor fallback (matching original logic)
        (
            COALESCE(P.Has_SelfPaced, 0) = 0
            AND COALESCE(P.Has_Author_2, 0) = 1
            AND (
                M.Module_Author = U.User_Id
                OR NOT EXISTS (
                    SELECT 1 
                    FROM Module_Trainers_View MTV 
                    WHERE MTV.Trainer_Type = 'privateauthor' 
                      AND MTV.Module_ID = M.Module_ID
                )
            )
        )
    )

UNION ALL

-- ===========================
-- MOOC (Module_Type = 3)
-- ===========================
SELECT
    U.User_Id,
    ISNULL(MS.Skill_Effective_Id,M.Skill_ID) AS Skill_Id,
    M.Module_Id
FROM Modules M
LEFT JOIN cteModuleSkills MS ON MS.Module_ID = M.Module_ID
CROSS JOIN cteTrainerUsers U
CROSS JOIN cteSettings
LEFT JOIN ctePermissions P ON P.User_Id = U.User_Id AND P.Skill_ID = ISNULL(MS.Skill_Effective_Id,M.Skill_ID)
WHERE M.Module_Type = 3
  AND NOT EXISTS (
        SELECT 1
        FROM Module_Audiences MA 
        WHERE MA.Module_ID = M.Module_ID 
          AND MA.User_Id = U.User_Id
    )
  AND (
        -- direct permission 28
        COALESCE(P.Has_MOOC, 0) = 1
        OR
        -- else: permission 16 + author/privateauthor fallback
        (
            COALESCE(P.Has_MOOC, 0) = 0
            AND COALESCE(P.Has_MOOC_Author_16, 0) = 1
            AND (
                M.Module_Author = U.User_Id
                OR NOT EXISTS (
                    SELECT 1 
                    FROM Module_Trainers_View MTV 
                    WHERE MTV.Trainer_Type = 'privateauthor' 
                      AND MTV.Module_ID = M.Module_ID
                )
            )
        )
    )

UNION ALL

-- ===========================
-- LIVE (Module_Type = 2)
-- ===========================
SELECT
    U.User_Id,
    ISNULL(MS.Skill_Effective_Id,M.Skill_ID) AS Skill_Id,
    M.Module_Id
FROM Modules M
LEFT JOIN cteModuleSkills MS ON MS.Module_ID = M.Module_ID
CROSS JOIN cteTrainerUsers U
LEFT JOIN ctePermissions P ON P.User_Id = U.User_Id AND P.Skill_ID = ISNULL(MS.Skill_Effective_Id,M.Skill_ID)
WHERE M.Module_Type = 2
  AND NOT EXISTS (
        SELECT 1
        FROM Module_Audiences MA 
        WHERE MA.Module_ID = M.Module_ID 
          AND MA.User_Id = U.User_Id
    )
  AND (
        -- direct LIVE permission 29
        COALESCE(P.Has_Live_29, 0) = 1
        OR
        (
            COALESCE(P.Has_Live_29, 0) = 0
            AND (
                -- permission 13 + author/privateauthor
                (
                    COALESCE(P.Has_Live_13, 0) = 1
                    AND (M.Module_Author = U.User_Id OR NOT EXISTS (
                        SELECT 1 FROM Module_Trainers_View MTV 
                        WHERE MTV.Trainer_Type = 'privateauthor' 
                          AND MTV.Module_ID = M.Module_ID
                    ))
                )
                OR
                -- permission 14 + presenter
                (
                    COALESCE(P.Has_Live_14, 0) = 1
                    AND EXISTS (
                        SELECT 1 FROM Module_Trainers_View MTV2
                        WHERE MTV2.Trainer_Type = 'presenter' 
                          AND MTV2.Trainer_Id = U.User_Id 
                          AND MTV2.Module_Id = M.Module_ID
                    )
                )
                OR
                -- permission 15 + moderator
                (
                    COALESCE(P.Has_Live_15, 0) = 1
                    AND EXISTS (
                        SELECT 1 FROM Module_Trainers_View MTV3
                        WHERE MTV3.Trainer_Type = 'moderator' 
                          AND MTV3.Trainer_Id = U.User_Id 
                          AND MTV3.Module_Id = M.Module_ID
                    )
                )
            )
        )
    )

UNION ALL

-- ===========================
-- CLASSROOM (Module_Type = 4)
-- ===========================
SELECT
    U.User_Id,
    ISNULL(MS.Skill_Effective_Id,M.Skill_ID) AS Skill_Id,
    M.Module_Id
FROM Modules M
LEFT JOIN cteModuleSkills MS ON MS.Module_ID = M.Module_ID
CROSS JOIN cteTrainerUsers U
LEFT JOIN ctePermissions P ON P.User_Id = U.User_Id AND P.Skill_ID = ISNULL(MS.Skill_Effective_Id,M.Skill_ID)
WHERE M.Module_Type = 4
  AND NOT EXISTS (
        SELECT 1
        FROM Module_Audiences MA 
        WHERE MA.Module_ID = M.Module_ID 
          AND MA.User_Id = U.User_Id
    )
  AND (
        -- direct classroom perms (30/32/155/156)
        COALESCE(P.Has_Classroom, 0) = 1
        OR
        -- fallback permission 25 + author/privateauthor
        (
            COALESCE(P.Has_Classroom, 0) = 0
            AND COALESCE(P.Has_Classroom_25, 0) = 1
            AND (M.Module_Author = U.User_Id OR NOT EXISTS (
                    SELECT 1 FROM Module_Trainers_View MTV 
                    WHERE MTV.Trainer_Type = 'privateauthor' 
                      AND MTV.Module_ID = M.Module_ID
                ))
        )
        OR
        -- fallback permission 26 + Module_Batch_Instructors
        (
            COALESCE(P.Has_Classroom_26, 0) = 1
            AND EXISTS (
                SELECT 1 FROM Module_Batch_Instructors MBI
                WHERE MBI.Instructor_User_Id = U.User_Id
                  AND MBI.Module_Id = M.Module_ID
            )
        )
    )
GO
---- End of Script 17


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
DELETE FROM OJT_Responses_Histories where Evaluator_User_Id in (SELECT UserId FROM @tblUserIds) OR Evaluatee_User_Id in (SELECT UserId FROM @tblUserIds);  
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
---- End of Script 18


CREATE or Alter  PROCEDURE [dbo].[GetOrganisationReportByUser]  
 @managerId INT,  
 @managerTypeId INT,
 @params nvarchar(max)
AS  
BEGIN  
  
DECLARE @Query AS NVARCHAR(MAX) = null  
DECLARE @DynamicPivotQuery1 AS NVARCHAR(MAX) = null  
DECLARE @DynamicPivotQuery2 AS NVARCHAR(MAX) = null  
DECLARE @DynamicPivotQuery3 AS NVARCHAR(MAX) = null  
DECLARE @ColumnName AS NVARCHAR(MAX) = null  
DECLARE @TableColumns AS NVARCHAR(MAX) = null  
DECLARE @ColumnEncrytpionEnabled NVARCHAR(50) = null  


declare @moduleIds nvarchar(max) = null
declare @journeyIds nvarchar(max) = null
declare @skillIds nvarchar(max) = null
declare @fromTimePeriod nvarchar(max) = null
declare @toTimePeriod nvarchar(max) = null
declare @timePeriodType int = null
DECLARE @filterApplied BIT = 0
DECLARE @isLxpEssentialsClient BIT;
SET @moduleIds = (select JSON_VALUE(@params,'$.moduleIds'))
SET @journeyIds = (select JSON_VALUE(@params,'$.journeyIds'))
SET @skillIds = (select JSON_VALUE(@params,'$.skillIds'))
SET @fromTimePeriod = (select JSON_VALUE(@params,'$.fromTimePeriod'))
SET @toTimePeriod = (select JSON_VALUE(@params,'$.toTimePeriod'))
SET @timePeriodType = (select JSON_VALUE(@params,'$.timePeriodType'))
 
 DROP TABLE IF EXISTS #tblFilterModuleIds
  DROP TABLE IF EXISTS #tblFinalFilteredModuleIds
  
    DROP TABLE IF EXISTS  #tblUserIds
	 DROP TABLE IF EXISTS  #tblActivityScoresView
	  DROP TABLE IF EXISTS  #tblUdfDetails



CREATE TABLE #tblFilterModuleIds
(
	Module_Id INT,
	User_Id INT
)

CREATE TABLE #tblFinalFilteredModuleIds
(
	Module_Id INT,
	User_Id INT
)


SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)  
SET @isLxpEssentialsClient = (SELECT 1  FROM Application_Settings CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts') WHERE Setting_Id = 42 AND value = 'lxp')
SELECT @ColumnName= ISNULL(@ColumnName + ',','')   
       + QUOTENAME(Field_Id)  
FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
  
SELECT @TableColumns= ISNULL(@TableColumns + ',','')   
       + columnName  
FROM (SELECT DISTINCT QUOTENAME(Field_Id) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames  
ORDER BY Field_Id  
  
  
--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL  
--    DROP TABLE #tblUserIds  
  
--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL  
--    DROP TABLE #tblUdfDetails  
  
--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL  
--    DROP TABLE #tblActivityScoresView  
  
  
CREATE TABLE #tblUserIds  
(  
User_Id INT  
)  
  
CREATE TABLE #tblActivityScoresView  
(  
Activity_Id INT,  
User_Id INT,  
Activity_Score DECIMAL,  
Activity_Result NVARCHAR(10)  
)  
  
CREATE TABLE #tblUdfDetails  
(  
User_Id INT  
)  
  
  
SET @Query = 'ALTER TABLE #tblUdfDetails ADD ' + @TableColumns  
  
EXEC(@Query)  
  
insert into #tblUserIds  
select User_Managers.User_Id from User_Managers  
INNER JOIN Users on User_Managers.User_Id = Users.User_Id   
where manager_id = @managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)  
  

  
IF @moduleIds IS NOT NULL
BEGIN
	SET @Query = N'
	INSERT INTO #tblFilterModuleIds
	SELECT DISTINCT
	Module_Id,
	Module_Audiences.User_Id
	FROM
	OPENJSON(''' + @moduleIds + ''') moduleIds
	INNER JOIN Module_Audiences ON Module_Audiences.Module_Id = moduleIds.[value] 
	INNER JOIN #tblUserIds ON #tblUserIds.User_Id = Module_Audiences.User_Id
	'
	EXEC(@Query)
END
IF @skillIds IS NOT NULL
BEGIN
	SET @Query = N'
	INSERT INTO #tblFilterModuleIds
	SELECT DISTINCT
	Modules.Module_Id,
	Module_Audiences.User_Id
	FROM
	OPENJSON(''' + @skillIds + ''') skillIds
	INNER JOIN Modules ON Modules.Skill_ID = skillIds.[value]
	INNER JOIN Module_Audiences ON Module_Audiences.Module_Id = Modules.Module_Id 
	INNER JOIN #tblUserIds ON #tblUserIds.User_Id = Module_Audiences.User_Id
	'
	EXEC(@Query)
END
IF @journeyIds IS NOT NULL
BEGIN
	SET @Query = N'
	INSERT INTO #tblFilterModuleIds
	SELECT DISTINCT
	Learning_Item_Id,
	Journey_Users.User_Id
	FROM
	OPENJSON(''' + @journeyIds + ''') journeyIds
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id = journeyIds.[value] AND Learning_Item_Type = 1
	INNER JOIN Journey_Users ON journeyIds.[value] = Journey_Users.Journey_Id 
	INNER JOIN #tblUserIds ON #tblUserIds.User_Id = Journey_Users.User_Id'

	EXEC(@Query)
END
IF @fromTimePeriod IS NOT NULL AND @toTimePeriod IS NOT NULL
BEGIN
	SET @Query = N'
	INSERT INTO #tblFinalFilteredModuleIds
	SELECT DISTINCT
	Module_Audiences.Module_Id,
	Module_Audiences.User_Id
	FROM
	Module_Audiences
	' + IIF(@moduleIds IS NOT NULL OR @journeyIds IS NOT NULL OR @skillIds IS NOT NULL, 
			'INNER JOIN #tblFilterModuleIds ON #tblFilterModuleIds.Module_Id = Module_Audiences.Module_Id AND #tblFilterModuleIds.User_Id = Module_Audiences.User_Id ', '') + '
	INNER JOIN #tblUserIds ON #tblUserIds.User_Id = Module_Audiences.User_Id
	WHERE 1=1 AND
	' + IIF(@timePeriodType = 1, 'Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''', '') + '
	' + IIF(@timePeriodType = 2, 'Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''', '') + '
	' + IIF(ISNULL(@timePeriodType, 0) = 0, '((Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''') OR (Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''))', '') + '
	'
	EXEC(@Query)
END
ELSE
BEGIN
	SET @Query = N'
	INSERT INTO #tblFinalFilteredModuleIds
	SELECT DISTINCT
	Module_Id,
	User_Id
	FROM
	#tblFilterModuleIds
	'
	EXEC(@Query)
END

IF @skillIds IS NOT NULL OR @moduleIds IS NOT NULL OR @journeyIds IS NOT NULL OR @fromTimePeriod IS NOT NULL OR @toTimePeriod IS NOT NULL
BEGIN
	SET @filterApplied = 1
END




SET @Query =  
N'  
 insert into #tblUdfDetails  
 select * from  
 (  
  select Users.User_Id,  
  Organisation_Meta_Data_Definitions.Field_Id as fieldId,  
  case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue  
  from Users  
  left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id  
  left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id  
  left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))  
  where  User_Status in (1,3) and Users.User_Id in  
  (  
   select User_Id from #tblUserIds  
  )  
 ) as sourcetable  
 PIVOT   
 (  
  MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')  
 ) as PivotTable  
  
'  
EXEC(@Query)  
  
insert into #tblActivityScoresView  
select Activity_Id,User_id,Activity_Score,Activity_Result from Learner_Activity_Completion  
where User_Id in  
(  
 select User_Id from #tblUserIds  
) and Activity_Result IS NOT NULL AND Activity_Score > 0  
   

IF (@filterApplied = 0)
BEGIN

SET @Query='select Users.User_Id as UserId,  
Users.User_Name as UserName,  
Display_Name as UserFullName,  
(  
 select count(distinct Skill_Id) from Skill_Users_Mapping   
 where   
 User_Id = Users.User_Id AND User_Context_Id = 2  '+
                     CASE WHEN @isLxpEssentialsClient = 1 
                     THEN ' AND ISNULL(Is_Skill_Driven_Enrolment,1) = 1'
                     END
                     +'
) as SkillCount,  
(  
 select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID  
 where User_Id = Users.User_Id AND (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State in (1,2)))   
) as ModuleCount,  
(  
 select count(distinct Journey_Users.Journey_Id) from Journey_Users   
 INNER JOIN Learner_Journeys on Journey_Users.Journey_Id = Learner_Journeys.Journey_Id  
 where Learner_Journeys.Journey_Type = 1 AND User_Id = Users.User_Id   
) as JourneyCount,  
(  
 select COUNT(Module_ID) from  
 (   
  SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences  
  INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID  
  WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))  
  AND Modules.Module_Type IN (1,2,3)  
  AND Module_Audiences.Completion_Percentage > 0  
  AND User_Id = Users.User_Id   
  
  UNION  
  
  SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences  
  INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID  
  WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))  
  AND Modules.Module_Type = 4  
  AND Module_Audiences.Is_Complete = 1  
  AND User_Id = Users.User_Id   
 )a  
) as ParticipationCount,  
(  
 SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences  
 INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1  
 WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id = Users.User_Id   
) as CompletionCount,  
(  
 SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities   
 INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id  
 INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  
 INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID  
 where User_Id = Users.User_Id   
 and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))  
) as AssesmentCount,  
1 as AssesmentUserCount,  
ISNULL  
(  
(  
 SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences  
 INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID  
 INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID  
 INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.Activity_Id AND Module_Audiences.User_ID = #tblActivityScoresView.User_Id  
 WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Activity_Result = ''Pass''  
 AND Module_Audiences.User_Id = Users.User_Id   
),0) as PassCount,  
ISNULL  
(  
(  
 SELECT AVG(Activity_Score) FROM Module_Audiences  
 INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID  
 INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID  
 INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.Activity_Id AND Module_Audiences.User_ID = #tblActivityScoresView.User_Id  
 WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))   
 AND Module_Audiences.User_Id = Users.User_Id   
),0) as AverageScore,  
#tblUdfDetails.*,  
(  
 select Display_Name from Users where User_Id = User_Managers.Manager_Id  
) as ReporteeOf,  
Manager_Type_Name as ReporteeType,  
User_Managers.Manager_Type_Id as ManagerTypeId,  
cast  
(  
 (  
  case when exists(select user_Id from User_Managers where manager_id=Users.User_Id  and Manager_Type_Id = ' + cast(@managerTypeId as varchar(100)) + ')  
  then 1  
  else 0  
  end  
 )  
as bit) as HasReportees,  
(   
 select   
 distinct User_Managers.Manager_Type_Id as ManagerTypeId,  
 Manager_Type_Name as ManagerTypeName  
 from User_Managers  
 inner join Manager_Type_Definitions  
 on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id  
 where Manager_Id = Users.User_Id   
 FOR JSON PATH  
) as ManagerTypesEligible  
from Users  
left join #tblUdfDetails on Users.User_Id = #tblUdfDetails.User_Id  
left join User_Managers on Users.User_Id = User_Managers.User_Id  
left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id  
where Users.User_Id in  
(  
 select User_Id from #tblUserIds  
)  
and Manager_Id = ' + cast(@managerId as varchar(100)) + ' and User_Managers.Manager_Type_Id = ' + cast(@managerTypeId as varchar(100)) + ''  
  
SET @Query = @Query + IIF('true' = @ColumnEncrytpionEnabled, ' order by (Users.Updated_On)', ' order by (Display_Name)')  
EXEC(@Query)  
  
END  
  ELSE
BEGIN
SET @Query='select Users.User_Id as UserId,  
Users.User_Name as UserName,  
Display_Name as UserFullName,  
(  
 select count(distinct Skill_Users_Mapping.Skill_Id) from Skill_Users_Mapping 
 INNER JOIN Modules ON Modules.Skill_ID = Skill_Users_Mapping.Skill_Id
 INNER JOIN #tblFinalFilteredModuleIds on #tblFinalFilteredModuleIds.Module_Id  =  Modules.Module_ID AND  #tblFinalFilteredModuleIds.User_Id = Skill_Users_Mapping.User_Id
 where   
 Skill_Users_Mapping.User_Id = Users.User_Id AND User_Context_Id = 2  '+
                     CASE WHEN @isLxpEssentialsClient = 1 
                     THEN ' AND ISNULL(Is_Skill_Driven_Enrolment,1) = 1'
                     END
                     +'
) as SkillCount,  
(  
 select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN #tblFinalFilteredModuleIds on Module_Audiences.Module_ID = #tblFinalFilteredModuleIds.Module_ID   AND  #tblFinalFilteredModuleIds.User_Id = Module_Audiences.User_Id 
 INNER JOIN Modules on #tblFinalFilteredModuleIds.Module_Id  =  Modules.Module_ID 
 where Module_Audiences.User_Id = Users.User_Id AND (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State in (1,2)))   
) as ModuleCount,  
(  
 select count(distinct Journey_Users.Journey_Id) from Journey_Users   
 INNER JOIN Learner_Journeys on Journey_Users.Journey_Id = Learner_Journeys.Journey_Id  
 INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id = Learner_Journeys.Journey_Id
 INNER JOIN #tblFinalFilteredModuleIds ON #tblFinalFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id AND  #tblFinalFilteredModuleIds.User_Id = Journey_Users.User_Id AND Journey_Mandatory_Learning.Learning_Item_Type = 1
 where Learner_Journeys.Journey_Type = 1 AND Journey_Users.User_Id = Users.User_Id   
) as JourneyCount,  
(  
 select COUNT(Module_ID) from  
 (  
  
  SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences  
  INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 
  INNER JOIN #tblFinalFilteredModuleIds on #tblFinalFilteredModuleIds.Module_Id  =  Modules.Module_ID AND  #tblFinalFilteredModuleIds.User_Id = Module_Audiences.User_Id 
  WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))  
  AND Modules.Module_Type IN (1,2,3)  
  AND Module_Audiences.Completion_Percentage > 0  
  AND Module_Audiences.User_Id = Users.User_Id   
  
  UNION  
  
  SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences  
  INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
  INNER JOIN #tblFinalFilteredModuleIds on #tblFinalFilteredModuleIds.Module_Id  =  Modules.Module_ID AND  #tblFinalFilteredModuleIds.User_Id = Module_Audiences.User_Id
  WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))  
  AND Modules.Module_Type = 4  
  AND Module_Audiences.Is_Complete = 1  
  AND Module_Audiences.User_Id = Users.User_Id   
 )a  
) as ParticipationCount,  
(  
 SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences  
 INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1 
 INNER JOIN #tblFinalFilteredModuleIds on #tblFinalFilteredModuleIds.Module_Id  =  Modules.Module_ID  AND  #tblFinalFilteredModuleIds.User_Id = Module_Audiences.User_Id
 WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Module_Audiences.User_Id = Users.User_Id   
) as CompletionCount,  
(  
 SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities   
 INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id  
 INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  
 INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID  
 INNER JOIN #tblFinalFilteredModuleIds on #tblFinalFilteredModuleIds.Module_Id  =  Modules.Module_ID AND  #tblFinalFilteredModuleIds.User_Id = Module_Audiences.User_Id
 where Module_Audiences.User_Id = Users.User_Id   
 and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))  
) as AssesmentCount,  
1 as AssesmentUserCount,  
ISNULL  
(  
(  
 SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences  
 INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID  
 INNER JOIN #tblFinalFilteredModuleIds on #tblFinalFilteredModuleIds.Module_Id  =  Modules.Module_ID AND  #tblFinalFilteredModuleIds.User_Id = Module_Audiences.User_Id
 INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID  
 INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.Activity_Id AND Module_Audiences.User_ID = #tblActivityScoresView.User_Id  
 WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Activity_Result = ''Pass''  
 AND Module_Audiences.User_Id = Users.User_Id   
),0) as PassCount,  
ISNULL  
(  
(  
 SELECT AVG(Activity_Score) FROM Module_Audiences  
 INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID  
 INNER JOIN #tblFinalFilteredModuleIds on #tblFinalFilteredModuleIds.Module_Id  =  Modules.Module_ID AND  #tblFinalFilteredModuleIds.User_Id = Module_Audiences.User_Id
 INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID  
 INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.Activity_Id AND Module_Audiences.User_ID = #tblActivityScoresView.User_Id  
 WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))   
 AND Module_Audiences.User_Id = Users.User_Id   
),0) as AverageScore,  
#tblUdfDetails.*,  
(  
 select Display_Name from Users where User_Id = User_Managers.Manager_Id  
) as ReporteeOf,  
Manager_Type_Name as ReporteeType,  
User_Managers.Manager_Type_Id as ManagerTypeId,  
cast  
(  
 (  
  case when exists(select user_Id from User_Managers where manager_id=Users.User_Id  and Manager_Type_Id = ' + cast(@managerTypeId as varchar(100)) + ')  
  then 1  
  else 0  
  end  
 )  
as bit) as HasReportees,  
(   
 select   
 distinct User_Managers.Manager_Type_Id as ManagerTypeId,  
 Manager_Type_Name as ManagerTypeName  
 from User_Managers  
 inner join Manager_Type_Definitions  
 on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id  
 where Manager_Id = Users.User_Id   
 FOR JSON PATH  
) as ManagerTypesEligible  
from Users  
left join #tblUdfDetails on Users.User_Id = #tblUdfDetails.User_Id  
left join User_Managers on Users.User_Id = User_Managers.User_Id  
left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id  
where Users.User_Id in  
(  
 select User_Id from #tblUserIds  
)  
and Manager_Id = ' + cast(@managerId as varchar(100)) + ' and User_Managers.Manager_Type_Id = ' + cast(@managerTypeId as varchar(100)) + ''  
  
SET @Query = @Query + IIF('true' = @ColumnEncrytpionEnabled, ' order by (Users.Updated_On)', ' order by (Display_Name)')  
EXEC(@Query)  
  
END
END
GO
---- End of Script 19


IF(SELECT JSON_Value(setting_value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled') FROM application_settings WHERE setting_id = 44) IS NULL
BEGIN
	UPDATE application_settings 
		SET setting_value = JSON_MODIFY(setting_Value, '$.selfpacedModuleConfig.isNewTimeSpentReportEnabled', cast(0 as bit))
		WHERE setting_id = 44
END
GO
---- End of Script 20


BEGIN TRANSACTION;

BEGIN TRY
    -- Step 1: Check if there are any duplicates first
    DECLARE @DuplicateCount INT = (
        SELECT COUNT(*) FROM (
            SELECT User_Id, Year, Month
            FROM Leaderboard_Monthly_Summary
            GROUP BY User_Id, Year, Month
            HAVING COUNT(*) > 1
        ) duplicates
    );

    -- Early exit if no duplicates found
    IF @DuplicateCount = 0
    BEGIN
        PRINT 'No duplicate records found in Leaderboard_Monthly_Summary table. Nothing to fix.';
        COMMIT TRANSACTION;
        RETURN;
    END

    PRINT 'Found ' + CAST(@DuplicateCount AS VARCHAR) + ' user/month combinations with duplicates. Proceeding with fix...';

    -- Step 2: Get timezone offset
    DECLARE @timezoneOffset BIGINT;
    DECLARE @TimezoneName VARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = 13);

    IF NOT EXISTS (SELECT 1 FROM SYS.time_zone_info WHERE name = @TimezoneName)
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE(), GETUTCDATE());
    ELSE 
        SET @timezoneOffset = DATEDIFF(MINUTE, GETUTCDATE() AT TIME ZONE @TimezoneName, GETUTCDATE());

    -- Step 3: Create temp table with users who have duplicates
    SELECT DISTINCT User_Id, Year, Month
    INTO #DuplicateUserMonths
    FROM (
        SELECT User_Id, Year, Month, COUNT(*) as DuplicateCount
        FROM Leaderboard_Monthly_Summary
        GROUP BY User_Id, Year, Month
        HAVING COUNT(*) > 1
    ) duplicates;

    -- Step 4: Delete ALL duplicate records (we'll recreate them correctly)
    DELETE lms
    FROM Leaderboard_Monthly_Summary lms
    INNER JOIN #DuplicateUserMonths dum ON lms.User_Id = dum.User_Id 
        AND lms.Year = dum.Year 
        AND lms.Month = dum.Month;

    PRINT 'Deleted duplicate records';

    -- Step 5: Recompute and insert correct monthly summaries for affected users
    INSERT INTO Leaderboard_Monthly_Summary (User_Id, Year, Month, Points_Earned, Skill_Aggregates, Updated_On)
    SELECT 
        ll.User_Id,
        DATEPART(YEAR, SWITCHOFFSET(ll.Event_Date, @timezoneOffset)) as Year,
        DATEPART(MONTH, SWITCHOFFSET(ll.Event_Date, @timezoneOffset)) as Month,
        SUM(ll.Points_Earned) as Points_Earned,
        CASE 
            WHEN COUNT(CASE WHEN ll.Skill_Id IS NOT NULL THEN 1 END) > 0 THEN
                (SELECT 
                    Skill_Id as skillId,
                    SUM(Points_Earned) as pointsEarned
                 FROM Leaderboard_Log ll2
                 WHERE ll2.User_Id = ll.User_Id
                   AND DATEPART(YEAR, SWITCHOFFSET(ll2.Event_Date, @timezoneOffset)) = DATEPART(YEAR, SWITCHOFFSET(ll.Event_Date, @timezoneOffset))
                   AND DATEPART(MONTH, SWITCHOFFSET(ll2.Event_Date, @timezoneOffset)) = DATEPART(MONTH, SWITCHOFFSET(ll.Event_Date, @timezoneOffset))
                   AND ll2.Skill_Id IS NOT NULL
                 GROUP BY Skill_Id
                 FOR JSON PATH)
            ELSE NULL
        END as Skill_Aggregates,
        GETUTCDATE() as Updated_On
    FROM Leaderboard_Log ll
    INNER JOIN #DuplicateUserMonths dum ON dum.User_Id = ll.User_Id
        AND dum.Year = DATEPART(YEAR, SWITCHOFFSET(ll.Event_Date, @timezoneOffset))
        AND dum.Month = DATEPART(MONTH, SWITCHOFFSET(ll.Event_Date, @timezoneOffset))
    GROUP BY ll.User_Id, 
             DATEPART(YEAR, SWITCHOFFSET(ll.Event_Date, @timezoneOffset)), 
             DATEPART(MONTH, SWITCHOFFSET(ll.Event_Date, @timezoneOffset));

    PRINT 'Recomputed monthly summaries from log data';

    -- Step 6: Add unique constraint to prevent future duplicates
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UK_Leaderboard_Monthly_Summary_User_Year_Month')
    BEGIN
        ALTER TABLE Leaderboard_Monthly_Summary
        ADD CONSTRAINT UK_Leaderboard_Monthly_Summary_User_Year_Month 
        UNIQUE (User_Id, Year, Month);
        PRINT 'Added unique constraint';
    END
    ELSE
    BEGIN
        PRINT 'Unique constraint already exists';
    END

    -- Step 7: Final verification
    DECLARE @RemainingDuplicates INT = (
        SELECT COUNT(*) FROM (
            SELECT User_Id, Year, Month
            FROM Leaderboard_Monthly_Summary
            GROUP BY User_Id, Year, Month
            HAVING COUNT(*) > 1
        ) remaining_duplicates
    );
    
    IF @RemainingDuplicates = 0
        PRINT 'SUCCESS: All duplicates have been resolved!';
    ELSE
        PRINT 'WARNING: ' + CAST(@RemainingDuplicates AS VARCHAR) + ' duplicates still remain';

    -- Clean up temp table
    DROP TABLE #DuplicateUserMonths;

    PRINT 'Transaction completed successfully';
    COMMIT TRANSACTION;

END TRY
BEGIN CATCH
    PRINT 'Error occurred: ' + ERROR_MESSAGE();
    
    -- Clean up temp table if it exists
    IF OBJECT_ID('tempdb..#DuplicateUserMonths') IS NOT NULL
        DROP TABLE #DuplicateUserMonths;
    
    ROLLBACK TRANSACTION;
    THROW;
END CATCH
---- End of Script 21
