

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
        ' + IIF(@orderBy = 'duration' or @fetchType = 2,',DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date) as ' + @durationHeaderAlias,'') + '  
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',
				CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
						THEN cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2))
						WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
								THEN cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2)) + cast(SUM(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)) as decimal(18,2))
						WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null AND Session_Start_Date is not null AND Live_Session_Provider_Type = ' + CAST(@Gmeet AS nvarchar(1000)) +' AND ISJson(MP.Meta_Data) = 1 AND CAST(JSON_VALUE(MP.Meta_Data,''$.isBasicGmeet'') as bit) = 1
								THEN cast(SUM(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)) as decimal(18,2))
						WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
						THEN JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'')
				END
		timeSpent','') + '  
		' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,', CAST(
				CASE WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is null
						THEN cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2))
						WHEN Live_Session_To_Entity_Mappings.Entity_Id is null AND Session_Start_Date is not null
								THEN cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2)) + cast(SUM(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)) as decimal(18,2))
						WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null AND Session_Start_Date is not null AND Live_Session_Provider_Type = ' + CAST(@Gmeet AS nvarchar(1000)) +' AND ISJson(MP.Meta_Data) = 1 AND CAST(JSON_VALUE(MP.Meta_Data,''$.isBasicGmeet'') as bit) = 1
								THEN cast(SUM(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)) as decimal(18,2))
						WHEN Live_Session_To_Entity_Mappings.Entity_Id is not null
						THEN JSON_VALUE(Live_Session_To_Entity_Module_Audiences.Audience_Metadata,''$.sessionAttendedDuration'')
				END AS nvarchar(150)) [Time Spent (mins)]','') + '   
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
    and (Module_Audiences.Is_Complete = 1 OR Attendance_Status = ''present'') 
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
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
		Live_Session_To_Entity_Mappings.Entity_Id,
		Batch_Sessions.Session_Start_Date,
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
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Modules.Module_Est_Time/60.0 as decimal(18,2)) ' + @durationHeaderAlias,'') + '  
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
			INNER JOIN Constants_Artifact_Providers 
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

	INSERT INTO #allowedUserIds
		SELECT User_Id FROM GetAllowedUserIdsForAdminAccess(@userId)

	SET @allowedUserIdsForAdminAccessCount = (SELECT TOP 1 1 FROM #allowedUserIds)

	SET @Query = N'INSERT INTO #iltParticipants
                    SELECT u.user_Id as userId,
						b.batchId, 
						ma.Module_Id,
						m.module_Name as moduleName,
						m.module_Description as moduleDescription,
						ISNULL(ea.evaluation_status, 0) as isSurveyTaken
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
						INNER JOIN module_batches mb on mb.batch_Id = b.batchId and mb.module_ID = '+ cast(@moduleId as nvarchar(max)) 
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
						ORDER BY '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' +CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10)) + '
						OFFSET '+ CAST(ISNULL(@offset, 0) as nvarchar(10)) +' ROWS 
						FETCH NEXT '+ CAST(ISNULL(@fetchCount, '2000000000') as nvarchar(20))+' ROWS ONLY'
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
												JSON_VALUE(Audience_Metadata, ''$.batchId'') AS batchId
											UNION ALL
											SELECT
												batchId
												FROM OPENJSON (Audience_Metadata, ''$.additionalBatches'') WITH (batchId INT ''$.batchId'')
										) AS b
										INNER JOIN USERS u on u.user_id = ma.user_id '
										+ IIF(@allowedUserIdsForAdminAccessCount = 1, ' INNER JOIN #allowedUserIds au ON au.user_Id = u.user_Id', '') +'
										WHERE ma.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
										AND (b.batchId = ' + cast(@batchId as nvarchar(max)) + '
										OR ' + cast(@batchId as nvarchar(max)) + ' = 0))'
										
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
            ORDER BY '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' +CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10))
        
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
							AND 1 = (CASE WHEN MP.Partner_Id = @Gmeet  AND ISJson(MP.Meta_Data) = 1 AND CAST(JSON_VALUE(MP.Meta_Data,'$.isBasicGmeet') as bit) =1
									THEN 0
									ELSE 1 END)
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

---- End of Script 2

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
 removedOn DATETIME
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
 removedOn DATETIME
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
 removedOn DATETIME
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
 removedOn DATETIME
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
 removedOn DATETIME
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
 m.Removed_On as removedOn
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
 null AS removedOn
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
	m.Removed_On as removedOn
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 join Modules m on m.Module_ID = ma.Module_ID
 where  ma.User_Id = @userId
 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
  
Insert Into #tblILTModules 
select Module_Id,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn from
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
 removedOn DATETIME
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
 removedOn DATETIME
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
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules order by lastAccessedOn DESC, enrolledOn DESC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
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
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn)  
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
 Removed_On AS removedOn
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

---- End of Script 3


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
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
				case when Session_Start_Date is null
					then cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2))
					else cast(SUM(DATEDIFF(MINUTE, Batch_Start_Date, Batch_End_Date)) as decimal(18,2)) + cast(SUM(DATEDIFF(MINUTE, Session_Start_Date, Session_End_Date)) as decimal(18,2))
				end timeSpent,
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
            and (Module_Audiences.Is_Complete = 1 OR Attendance_Status = ''present'')
            group by Modules.Module_Id, Module_Audiences.User_Id, Session_Start_Date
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
			CASE WHEN (MOOC_Partners.Partner_Id = 50005 AND ISJSON(MOOC_Partners.Meta_Data) = 1 AND CAST(JSON_VALUE(MOOC_Partners.Meta_Data,''$.isBasicGmeet'') as bit) = 1)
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
            and (Module_Audiences.Is_Complete = 1 OR Attendance_Status = ''present'')
			GROUP BY MOOC_Partners.Meta_Data , MOOC_Partners.Partner_Id,Live_Session_To_Entity_Module_Audiences.Audience_Metadata,Module_Audiences.User_Id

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
            ' inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
            left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.Meta_Data <> ''''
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

---- End of Script 4


 WITH cte AS (
    SELECT *
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') s
    WHERE Setting_Id = 34
    AND JSON_VALUE(s.value, '$.componentId')= 'pendingEvaluations'
	AND JSON_VALUE(s.value, '$.title') = 'Survey and Evaluations'
	
)
UPDATE cte
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets[' + cte.[key] + '].title', 'Action Center')
GO
---- End of Script 5


IF COL_LENGTH('Evaluation_Audiences', 'Started_On') IS NULL
BEGIN
   ALTER TABLE Evaluation_Audiences ADD Started_On DateTime;
END

IF COL_LENGTH('Evaluation_Audiences_Deleted', 'Started_On') IS NULL
BEGIN
   ALTER TABLE Evaluation_Audiences_Deleted ADD Started_On DateTime;
END

Go

BEGIN 
    WITH MinUpdatedDates AS (
        SELECT
            ea.Evaluation_Id,
            ea.Evaluation_Run_Id,
            ea.Evaluator_User_Id,
            ea.Evaluation_Category,
            e.Evaluation_Type,
            MIN(er.Updated_On) AS MinUpdatedDate
        FROM
            Evaluation_Audiences ea
            LEFT JOIN Evaluation_Questions eq on ea.Evaluation_Id = eq.Evaluation_Id
            INNER JOIN Evaluations e on e.Evaluation_Id = ea.Evaluation_Id
        INNER JOIN
            Evaluation_Responses er ON
                ea.Evaluation_Id = er.Evaluation_Id
                AND ea.Evaluation_Run_Id = er.Evaluation_Run_Id
                AND ea.Evaluator_User_Id = er.Evaluator_User_Id
		WHERE 
		    (e.Evaluation_Type = 3
            or 
            (e.Evaluation_Type <> 3 AND ea.Evaluation_Category = eq.Evaluation_Category))
        GROUP BY
            ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluation_category,e.Evaluation_Type, ea.Evaluator_User_Id
    )
    UPDATE ea
	SET Started_On = mud.MinUpdatedDate
    FROM
        Evaluation_Audiences ea
        INNER JOIN Evaluations e on ea.Evaluation_Id = e.Evaluation_Id
    INNER JOIN
        MinUpdatedDates mud ON
            ea.Evaluation_Id = mud.Evaluation_Id
            AND ea.Evaluation_Run_Id = mud.Evaluation_Run_Id
            AND ea.Evaluator_User_Id = mud.Evaluator_User_Id
            AND ea.Evaluation_Category = mud.Evaluation_Category
	  Where  ea.Started_On IS NULL
    AND ea.Evaluation_Status = 1;
END
Go
---- End of Script 6



GO
update MOOC_Partners set Meta_Data = JSON_Modify(Meta_Data,'$.isBasicGmeet',CAST(0 AS BIT))
WHERE Partner_Id = 50005
GO
---- End of Script 7


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 14 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(14,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'رمز التحقق الخاص بك',N'عزيزي / عزيزتي ؛ {{firstName}} {{lastName}}<br /><br />يرجى العثور على رمز التحقق الخاص بك أدناه :<br /><br /><b>{{verificationCode}}</b><br/><br/>الرجاء نسخ هذا الرمز ولصقه في صفحة التسجيل الخاصة بك.',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 18 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(18,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'اسم المستخدم الخاص بك',N'عزيزي/ عزيزتي {{firstName}} {{lastName}}<br /><br />لقد طلبت إعادة إرسال بيانات تسجيلك عبر البريد الإلكتروني. ستجد أدناه اسم المستخدم الخاص بك للدخول:<br /><br /> اسم المستخدم : {{userName}} ',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 19 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(19,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/PasswordResetLinkEmail.html',
	N'إعادة تعيين كلمة السر الخاصة بك',N'عزيزي/ عزيزتي {{firstName}} {{lastName}}<br /><br />هل نسيت كلمة المرور ؟ اضغط على الرابط لإنشاء كلمة مرور جديدة. اضغط <a href="{{passwordResetLink}}">هنا<a/><br /><br /> يرجى الانتباه بأن صلاحية الرابط ستنتهي خلال 30 دقيقة. إذا لم تتمكن من فتح الرابط , انسخه ثم الصقه في علامة تبويب جديدة .',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 75 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(75,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'تم اصدارهوية مستخدم جديدة لك على المنصة',N'عزيزي/ عزيزتي {{FirstName}} {{LastName}}<br/><br/> قام مسؤول منصَة التعليم الخاصة بك بإصدار هوية مستخدم جديدة لك .<br/><br/> اسم المستخدم الجديد الخاص بك: {{newUserName}}<br/><br/>نتمنى منك الاستمرار في التعلم عبر المنصة باستخدام المستخدم الجديد الخاص بك {{newUserName}} وكلمة المرور الحالية. اسم المستخدم السابق لم يعد فعال على المنصة. إذا واجهتك مشكلة او كان لديك استفسار، نرجو التواصل مع مسئول المنصة.',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 88 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(88,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'لا تفوت فرصة التعلم!',N'عزيزي/ عزيزتي {{firstName}} {{lastName}} <br/><br/>لم تقم بالدخول الى المنصة بعد. يوجد حاليا {{activeUserCount}} مستخدم نشط يستفيد من هذه المنصة التعليمية. تحتوي المنصة على العديد من المميزات الجديدة التي ستساعدك على زيادة التعلم وابقائك على تواصل مع فريقك و رؤسائك . لا تفوت متعة التعلم ! 
يمكنك تحديث صورة ملفك الشخصي الخاص بك بالنقر على اسمك الشخصى في الشريط العلوي في أي وقت<br/><br/>اسم المستخدم الخاصة بك على المنصة هو : {{userName}}<br/><br/>اولا، يرجى تعيين كلمة مرور عن طريق الدخول على هذا <a href="{{firstTimePasswordResetLink}}">الرابط<a/> <br/><br/>ملاحظة :ستنتهي صلاحية الرابط خلال 24 ساعة .يمكن استخدام الرابط مرة واحدة فقط<br/><br/>يمكن تنزيل تطبيق الهاتف المحمول الخاص بالمنصة من خلال  
<a href="{{clientAndroidAppUrl}}">( جوجل بلاي )<a/>',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO
---- End of Script 8


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 3 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(3,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInvite.html',
	N'لقد تمت دعوتك إلى {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/> يرجى الملاحظة أنه  تمت جدولة وحدة مباشرة لك ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 4 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(4,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleStartNotification.html',
	N'لقد تم إبتداء {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>تم الإبتداء {{moduleTerminology}} "{{liveModuleName}}" ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 20 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(20,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/PresenterLiveModuleInvite.html',
	N'لقد تم إختيارك لتقديم {{moduleTerminology}} :{{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم جدولة وحدة مباشرة لك للتقديم ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 21 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(21,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ModeratorLiveModuleInvite.html',
	N'لقد تم إختيارك لإشراف {{moduleTerminology}} :{{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم جدولة وحدة مباشرة لك للإشراف ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 37 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(37,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInvite.html',
	N'لقد تم تحديث {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم تحديث وحدة مباشرة ضمن {{courseTypeName}} {{skillName}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 38 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(38,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/PresenterLiveModuleInvite.html',
	N'لقد تم تحديث {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم تحديث وحدة مباشرة ضمن {{courseTypeName}} {{skillName}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 39 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(39,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ModeratorLiveModuleInvite.html',
	N'لقد تم تحديث {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم تحديث وحدة مباشرة ضمن {{courseTypeName}} {{skillName}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 40 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(40,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInviteCancellation.html',
	N'لقد تم إلغاء {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة ان الوحدة المباشرة التي تمت الدعوة إليها قد تم إلغائها ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 41 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(41,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInviteCancellation.html',
	N'لقد تم إلغاء {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة ان الوحدة المباشرة التي تمت الدعوة إليها للتقديم قد تم إلغائها ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 42 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(42,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInviteCancellation.html',
	N'لقد تم إلغاء {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة ان الوحدة المباشرة التي تمت الدعوة إليها للإشراف قد تم إلغائها ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 53 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(53,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInviteCancellation.html',
	N'لقد تمت إزالتك من {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تمت إزالتك من الوحدة المباشرة التي تمت الدعوة إليها  {{participationMode}}, ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 32 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(32,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ReminderEmailTemplateToUserGrid.html',
	N'تذكير للدورات غير المكتملة\القادمة',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>نود تذكيرك بأنه تم تعيين الدورات التالية لك والمقرر إكمالها قبل التواريخ المذكورة أدناه .',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 33 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(33,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ModuleSummary.html',
	N'ملخص الدورات غير مكتملة الخاص بك  {{emailDate}}',N'مرحباً {{learnerName}}،<br/><br/>نأمل أنك تستمتع بتجربتك ممتعة على المنصَة وتتعلم أشياء جديدة كل يوم !<br/>يوجد أدناه تعريف بسيط يبين المقارنة بين نشاطاتك التدريبية ونشاطات المستخدمين الآخرين على المنصة .<br/><br/>تم توجيه هذه لك من قبل المدربين. نوصي بأن تكملها في أقرب وقت ممكن. تلك المميزة باللون الأحمر لديها موعد نهائي صارم، مما يعني أن الدورة ستغلق بعد تاريخ الاستحقاق.<br/><br/>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 1 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(1,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SkillAssignmentNotification.html',
	N'لقد تم إضافتك إلى {{skillName}} {{skillTerminology}}',N'لقد تمت إضافتك إلى : {{skillTerminology}}  بعنوان <b>{{skillName}}</b>.<br/><br/>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 82 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(82,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'لقد تم  تغيير معايير نجاحك للتقييم',N'عزيزي/ عزيزتي {{userFullName}},<br/><br/>تم تعديل معايير النجاح للتقييم أدناه من قبل {{trainerTerminology}} وبالتالي تم تغيير نتيجتك :<br/><br/><b>{{moduleTerminology}} إسم:</b> {{moduleName}} <br/><b>{{skillTerminology}} إسم: </b> {{skillName}} <br/><b> تم الإكتمال في:</b> {{completedOn}} <br/><br/><br/><br/>النتيجة السابقة : </b> {{oldResult}}<br/>النتيجة الحالية : </b> {{newResult}} <br/><br/>لعرض النتائج الجديدة <a href="{{moduleUrl}}">  اضغط هنا </a> للوصول الى الدورة .<br/>ننصحك بإعادة الإختبار{{#if isFailed}} {{#if isReattemptAllowed}}. يمكنك الاتصال بمديرك للحصول على مزيد من المعلومات بالنسبة هذا التغيير.{{#else}}يمكنك الاتصال بمديرك للحصول على مزيد من المعلومات بالنسبة هذا التغيير.{{/if}}{{#else}}تهانينا على نجاح هذا التقييم. يمكنك الاتصال بمديرك للحصول على مزيد من المعلومات بالنسبة هذا التغيير.{{/if}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 51 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(51,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/MoocModuleAssignmentNotification.html',
	N'تم تعيين دورة {{moocCourseProviderName}} الخاصة بك',N'عزيزي/ عزيزتي {{learnerName}},<br/><br/>يرجى ملاحظة أنه تم تخصيص وحدة <b>{{moocCourseProviderName}}</b> بعنوان <b>{{selfpacedModuleName}}</b> لك، ضمن {{courseTypeName}} <b>{{skillName}}</b>.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 76 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(76,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SelfPacedModuleAssignmentNotification.html',
	N'تذكير لإكمال {{moduleTypeName}}',N'عزيزي/ عزيزتي {{learnerFirstName}} {{learnerLastName}}<br/><br/>هذه الرسالة الإلكترونية تذكرك بأن {{moduleTypeName}} المذكور أدناه من المقرر إكماله بواسطتك:<br/><br/>اسم {{moduleTypeName}}: <b>{{moduleName}}</b><br/><br/>الموفر: <b>{{providerName}}</b><br/><br/>يرجى إكمال {{moduleTypeName}} في أقرب وقت ممكن.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO



---- End of Script 9


IF NOT EXISTS (
    SELECT 1
FROM Application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.webEntitlements'))
WHERE setting_id = 33 AND [key] = 'enableContentRetirementView')
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.enableContentRetirementView', CAST(0 AS BIT))
    WHERE setting_id = 33
END 
GO
---- End of Script 10



UPDATE Constants_Notification_Types
SET Notification_Text = 'You have been chosen to respond to the survey ''{0}''',
	Locale_Settings = JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد اخترت الرد على الاستبيان {0}')
WHERE Notification_Type_Id = 48
GO
---- End of Script 11


DECLARE @arabicTranslatedRecommendationText NVARCHAR(MAX) = N'
[
    {
        "id": 1,
        "headerLbl": "التوصيات من البحث الخاص بك",
        "subHeaderLbl": "أعلى التوصيات بناء على بحثك"
    },
    {
        "id": 2,
        "headerLbl": "قم بتعزيز معرفتك حول الموضوع المفضل لديك",
        "subHeaderLbl": "أعلى التوصيات بناء على المواضيع التي تعجبك"
    },
    {
        "id": 4,
        "headerLbl": "الوحدات الشائعة في {term_skill_short_n}",
        "subHeaderLbl": "أعلى التوصيات بناءً على ما هو شائع في {term_skill_short_n}"
    },
    {
        "id": 5,
        "headerLbl": "قم بإستكشاف أحدث المحتوى التعليمي",
        "subHeaderLbl": "أعلى التوصيات بناءً على ما تمت إضافته حديثًا في {term_skill_short_n}"
    },
    {
        "id": 6,
        "headerLbl": "تعلم مع مديرك",
        "subHeaderLbl": "أعلى التوصيات بناء على ما يحب مديرك"
    },
    { 
        "id": 8,
        "headerLbl": "الوحدات الشائعة في {term_skill_short_n}",
        "subHeaderLbl": "أعلى التوصيات بناءً على ما هو شائع في {term_skill_short_n}"
    }
]';

DECLARE @LANDINGPAGE_CONFIG INT = 34; 

DECLARE @newRecommendationCategories NVARCHAR(MAX) = (
    SELECT 
        recoEngText.*,
        JSON_QUERY(CONCAT(N'{"ar":"', STRING_ESCAPE(JSON_QUERY(CONCAT(N'{"headerLbl":"', recoArbText.headerLbl, N'","subHeaderLbl":"', recoArbText.subHeaderLbl, N'"}')), 'json'), N'"}')) AS locale
    FROM Application_Settings AS appSet
    CROSS APPLY OPENJSON(JSON_VALUE(Setting_Value, '$.learnerLandingPage.default.recommendationCategories'))
    With(  
        id INT '$.id',
        [value] NVARCHAR(MAX) '$.value',
        iconCls NVARCHAR(MAX) '$.iconCls',
        headerLbl NVARCHAR(MAX) '$.headerLbl',
        subHeaderLbl NVARCHAR(MAX) '$.subHeaderLbl'
    ) AS recoEngText
    LEFT JOIN OPENJSON(@arabicTranslatedRecommendationText)
    WITH(
        id INT '$.id',
        headerLbl NVARCHAR(MAX) '$.headerLbl',
        subHeaderLbl NVARCHAR(MAX) '$.subHeaderLbl'
    ) AS recoArbText ON recoArbText.Id = recoEngText.id
    WHERE Setting_Id = @LANDINGPAGE_CONFIG
    FOR JSON PATH
);

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.recommendationCategories', @newRecommendationCategories)
WHERE Setting_Id = @LANDINGPAGE_CONFIG 

GO

DECLARE @PERSONALISED_RECO_EMAIL_TYPE_ID INT = 57;

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = @PERSONALISED_RECO_EMAIL_TYPE_ID and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(@PERSONALISED_RECO_EMAIL_TYPE_ID,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/CorpLearnerRecommendationEmail.html',
	N'توصيات التعلم الشخصية الخاصة بك',N'<table><tbody><tr><td style="font-weight:bold;padding-bottom:20px;font-size:16px;">مرحبًا {{learnerFirstName}} {{learnerLastName}}! هل كنت تعلم؟</td></tr><tr><td>نحن نلاحظ باستمرار اهتماماتك وبعد تفكير متأني، نقدم لك توصياتنا.</td></tr></tbody></table>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END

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
	@isExternalApi bit = 0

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
SET @displayProgramCategory = 0
SET @isClassroomModulesExists = 0;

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
+IIF(ISNULL(@isReport,0) = 0,'Modules.Module_Cost as '+ @aliasModuleCost + ', ' , '')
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
	ELSE Completion_Percentage END) as ','Completion_Percentage as ')  + @aliasCompletionPercentage + ', ','') + '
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

---- End of Script 13
