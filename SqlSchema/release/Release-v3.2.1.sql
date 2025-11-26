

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
	
	IF(@sessionCount>0)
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
---- End of Script 1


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
 User_Id = Users.User_Id AND User_Context_Id = 2  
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
 Skill_Users_Mapping.User_Id = Users.User_Id AND User_Context_Id = 2  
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
---- End of Script 2


CREATE OR ALTER FUNCTION [dbo].[GetEstimatedDurationForClassroom](@Module_Id int,@Batch_Id int,@timeZone varchar(50),@fullDayHours DECIMAL)
RETURNS INT
AS BEGIN
	DECLARE @timeSpent INT=0;
	DECLARE @sessionCount INT=0;
	DECLARE @daysDiff INT=0;
	

	SELECT @sessionCount=COUNT(*) FROM Batch_Sessions WHERE Batch_id=@Batch_Id and Module_Id=@Module_Id;
	SELECT @daysDiff = (DATEDIFF(DAY,CAST(SWITCHOFFSET(Batch_Start_Date,datepart(tz,Batch_Start_Date  AT TIME ZONE @timeZone)) as DATETIME),CAST(SWITCHOFFSET(Batch_End_Date,datepart(tz,Batch_End_Date  AT TIME ZONE @timeZone)) as DATETIME))) FROM  Module_Batches where Module_Id =  @Module_Id and Batch_id=@Batch_Id;

	IF(@sessionCount>0)
	BEGIN
		SELECT @timeSpent=COALESCE(SUM(DATEDIFF(MINUTE,Session_Start_Date,Session_End_Date)),0) FROM Batch_Sessions as bs
		WHERE Module_Id=@Module_Id and Batch_Id=@Batch_Id
		GROUP BY Module_Id,Batch_Id;
	END
	ELSE
		BEGIN
			IF(@daysDiff=0)
				BEGIN
					SELECT @timeSpent=COALESCE(DATEDIFF(MINUTE,Batch_Start_Date,Batch_End_Date),0) FROM Module_Batches
					WHERE Module_Id=@Module_Id and Batch_Id=@Batch_Id;
				END
			ELSE
				BEGIN
					SET @timeSpent=(@daysDiff + 1) * @fullDayHours * 60;
				END
		END
	RETURN @timeSpent;
END


GO
---- End of Script 3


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
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0 and  value is not null and value <> '' and ISJSON(value) > 0  and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(value,'$.id') like '%_0_0')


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
---- End of Script 4


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE GetScormReportByUser
(
    @activityIds NVARCHAR(MAX),
	@adminUserId INT,
	@offSet INT = 0,
	@fetchCount INT = 10,
	@isReport BIT = 0,
	@orderBy NVARCHAR(100) = 'userDisplayName',
	@orderType NVARCHAR(10) = 'ASC',
	@userName NVARCHAR(150) = NULL,
	@firstName NVARCHAR(150) = NULL,
	@lastName NVARCHAR(150) = NULL,
	@email NVARCHAR(150) = NULL,
	@userNameEncrypted NVARCHAR(150) = NULL,
	@emailEncrypted NVARCHAR(150) = NULL,
	@udfFilterJson NVARCHAR(MAX) = NULL,
	@searchText NVARCHAR(MAX) = NULL,
	@userStatus INT,
	@batchIdsJson NVARCHAR(MAX) = NULL,
	@completionStatus INT = NULL,
	@totalCount INT OUTPUT
)
AS
BEGIN

	DECLARE @aliasUserName NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'userName','[User Id]')
	DECLARE @aliasUserStatus NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'userStatus','[User Status]')
	DECLARE @aliasUserDisplayName NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'userDisplayName','[User Name]')
	DECLARE @aliasStartDate NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'startDate','[Start Date]')
	DECLARE @aliasEndDate NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'endDate','[End Date]')
	DECLARE @aliasLanguage NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'Language','[Language]')
	DECLARE @aliasQuizResult NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'quizResult','[Quiz Result]')
	DECLARE @aliasIsCompleted NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'isCompleted','[Is Completed]')
	DECLARE @aliasScore NVARCHAR(150) = IIF(ISNULL(@isReport,0) = 0,'score','[Score]')

	IF @orderBy is not null and @orderBy in ('[quizResult]','[score]')
		BEGIN
			SET @orderBy = 'cast(left(' + @orderBy + ',charindex(''/'', ' + @orderBy + ')-1 ) as decimal)'
		END
		ELSE
		BEGIN
			SET @orderBy = @orderBy
		END

	DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
	DECLARE @moduleId INT
	DECLARE @ColumnEncrytpionEnabled BIT
		SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

	--DROP TABLE IF EXISTS #tblActivityIds
	--DROP TABLE IF EXISTS #tblFilteredUserIds
	--DROP TABLE IF EXISTS #tblScormDetails
	--DROP TABLE IF EXISTS #tblQuestionInteractions
	--DROP TABLE IF EXISTS #tblActivityUserIds
	--DROP TABLE IF EXISTS #tblModuleUserIds
	--DROP TABLE IF EXISTS #tblInputBatchIds
	--DROP TABLE IF EXISTS #tempUserIds

    CREATE TABLE #tblActivityIds
	(
		activityId INT
	)
	
	CREATE TABLE #tblFilteredUserIds
	(
		User_Id INT
	)
	CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);

	CREATE TABLE #tblScormDetails
	(
		User_Id INT,
		activityId INT,
		CompletionStatus nvarchar(50),
		SuccessStatus nvarchar(50),
		RawScore DECIMAL(5,2),
		MaxScore DECIMAL(5,2),
		StartTime DATETIME,
		EndTime DATETIME,
		contentLanguage nvarchar(50)
	)
	CREATE TABLE #tblQuestionInteractions
	(
		User_Id INT,
		Activity_Id INT,
		Question_Id nvarchar(MAX),
		Result nvarchar(50)
	)
	CREATE TABLE #tblActivityUserIds
	(
		User_Id INT,
		Activity_Id INT
	)
	CREATE TABLE #tblInputBatchIds
	(
		batchId INT
	)
	
	CREATE TABLE #tblModuleUserIds
	(
		User_Id INT
	)

	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
			+ columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	INSERT INTO #tblActivityIds
		SELECT value FROM openjson(@activityIds)

	SET @moduleId = (SELECT TOP 1 Module_Id from Module_Activities_Mapping MAM
					 JOIN #tblActivityIds on MAM.Activity_ID = #tblActivityIds.activityId)

    DECLARE @isUserFilterApplied BIT = 0;
	IF(@udfFilterJson IS NOT NULL OR  @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userName IS NOT NULL OR @email IS NOT NULL OR @userStatus IS NOT NULL OR @searchText IS NOT NULL)
	BEGIN
		SET @isUserFilterApplied = 1;
	END

	if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
			EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameEncrypted,@emailEncrypted,null,@userStatus,null,1,@searchText,null,null,null
	END
	ELSE
	BEGIN
		INSERT INTO #tblFilteredUserIds
			EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,@userStatus,null,1,@searchText,null,null,null
	END

	

	IF(0 = (SELECT COUNT(1) FROM #tblFilteredUserIds) AND @isUserFilterApplied = 0)
		BEGIN
			INSERT INTO #tblFilteredUserIds
				SELECT User_Id FROM Module_Audiences WHERE Module_Id = @moduleId
		END
	ELSE IF(0 < (SELECT COUNT(1) FROM #tblFilteredUserIds))
		BEGIN
			CREATE TABLE #tempUserIds
			(
				User_Id INT
			)
			INSERT INTO #tempUserIds
				SELECT Module_Audiences.User_Id FROM Module_Audiences
				JOIN #tblFilteredUserIds on #tblFilteredUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Id = @moduleId
			DELETE #tblFilteredUserIds
			INSERT INTO #tblFilteredUserIds
				SELECT * FROM #tempUserIds
		END

	IF(@batchIdsJson IS NULL)
		BEGIN
			INSERT INTO #tblModuleUserIds
				SELECT tu.User_Id FROM #tblFilteredUserIds tu
				JOIN  Module_Audiences ma on ma.User_Id = tu.User_Id
				WHERE Module_Id = @moduleId
		END
	ELSE
		BEGIN
			INSERT INTO #tblInputBatchIds
				SELECT value FROM OPENJSON(@batchIdsJson)

			INSERT INTO #tblModuleUserIds
				SELECT tu.User_Id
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
				JOIN #tblFilteredUserIds tu on Module_Audiences.User_Id = tu.User_Id
				WHERE  Module_ID = @moduleId
		END


	INSERT INTO #tblActivityUserIds
		SELECT 
		 DISTINCT laa.User_Id,
		#tblActivityIds.activityId
		FROM Learner_Activity_Analytics laa 
		JOIN #tblActivityIds ON laa.Activity_Id = #tblActivityIds.activityId
		JOIN #tblFilteredUserIds ON laa.User_Id = #tblFilteredUserIds.User_Id
	
	INSERT INTO #tblScormDetails 
		SELECT
		tfu.User_Id,
		ta.activityId,
		JSON_VALUE(laa.Meta_Data,'$.cmi.completion_status') AS completionstatus,
		JSON_VALUE(laa.Meta_Data,'$.cmi.success_status') AS successStatus,
		JSON_VALUE(laa.Meta_Data,'$.cmi.score.raw') AS rawScore,
		JSON_VALUE(laa.Meta_Data,'$.cmi.score.max') AS maxScore,
		laa.Start_Time,
		laa.End_Time,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') AS contentLanguage
		FROM #tblFilteredUserIds tfu
		JOIN Learner_Activity_Analytics laa ON tfu.User_Id = laa.User_Id
		JOIN #tblActivityIds ta ON laa.Activity_Id = ta.activityId
		INNER JOIN Module_Activities_Mapping AS mam ON laa.Activity_Id = mam.Activity_ID
		WHERE laa.Meta_Data is not null and laa.Meta_Data <> '' and ISJSON(laa.Meta_Data) > 0

	INSERT INTO #tblQuestionInteractions 
		SELECT 
		laa.User_Id,
		ActivitY_ID,
		CASE WHEN ISJSON(value) > 0 THEN JSON_VALUE(value,'$.id') END AS id,
		CASE WHEN ISJSON(value) > 0 THEN JSON_VALUE(value,'$.result') END AS result
		FROM #tblFilteredUserIds tfu
		JOIN Learner_Activity_Analytics laa ON tfu.User_Id = laa.User_Id
		JOIN #tblActivityIds ta ON laa.Activity_Id = ta.activityId
		CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
		WHERE Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0
		and value is not null and value <> '' and ISJSON(value) > 0
		and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or CASE WHEN ISJSON(value) > 0 THEN JSON_VALUE(value,'$.id') END like '%_0_0')

	DECLARE @ColumnQuery NVARCHAR(MAX) = '*' 

	DECLARE @FromQuery NVARCHAR(MAX) ='from (SELECT
					'
					+ CASE WHEN @isReport = 0
					THEN
					'distinct Users.User_Id AS userId,'
					ELSE
					''
					END
					+
					'User_Name AS ' + @aliasUserName +
					CASE WHEN @isReport = 0
					THEN
					', Users.User_Status AS userStatus'
					ELSE
					',CASE WHEN Users.User_Status = 1 THEN ''Active'' WHEN Users.User_Status = 2 THEN ''Inactive'' WHEN Users.User_Status = 3 THEN ''Locked'' ELSE ''Active'' END AS '+ @aliasUserStatus
					END
					+ ',
					Display_Name AS ' +  @aliasUserDisplayName + ',
					(
						SELECT MIN(StartTime) FROM #tblScormDetails 
						WHERE User_Id = Users.User_Id AND activityId = laa.activity_id
					) AS ' + @aliasStartDate + ',
					(
						select top(1) contentLanguage from #tblScormDetails 
						where User_Id = Users.User_Id  and activityId = laa.activity_id
					) as [Language],
					(
						case when exists
						(
							select Completed_On from Learner_Activity_Completion 
							JOIN #tblActivityIds on Learner_Activity_Completion.Activity_Id = #tblActivityIds.activityId
							where User_Id = Users.User_Id and Learner_Activity_Completion.Activity_Id = laa.activity_id
						)
						then
						(
							select MAX(Completed_On) from Learner_Activity_Completion 
							JOIN #tblActivityIds on Learner_Activity_Completion.Activity_Id = #tblActivityIds.activityId
							where User_Id = Users.User_Id and Learner_Activity_Completion.Activity_Id = laa.activity_id
						)
						else
						(
							select MAX(EndTime) from #tblScormDetails 
							where User_Id = Users.User_Id  and activityId = laa.activity_id
						)
						end
					) as ' + @aliasEndDate + ',
					(

				(
					select
					cast(COUNT(distinct Question_Id) as varchar(10))
					from #tblQuestionInteractions where User_Id = Users.User_Id and result = ''correct''  and Activity_Id = laa.activity_id
				)
				+ ''/''
				+ 
				(
					select
					cast(COUNT(distinct Question_Id) as varchar(10))
					from #tblQuestionInteractions where User_Id = Users.User_Id  and Activity_Id = laa.activity_id
				)
	
			) as ' + @aliasQuizResult + ',
			(
				case when exists
				(
					select User_Id from #tblScormDetails where User_Id = Users.User_Id and 
					(CompletionStatus in(''completed'',''passed'') or SuccessStatus in(''completed'',''passed'')) and activityId = laa.activity_id
				)
				then
				cast(1 as bit)
				else
				cast(0 as bit)
				end
			) as ' + @aliasIsCompleted + ',
			(
				case when ISNULL
				(
					(
						select top 1 RTRIM(REPLACE(maxScore, ''.00'','' '')) from #tblScormDetails 
						where User_Id = Users.User_Id and activityId = laa.activity_id
						order by StartTime desc
					)
				,''0'') > 0 then
					(
						ISNULL
						(
							(
								select top 1 RTRIM(REPLACE(rawScore, ''.00'','' '')) from #tblScormDetails 
								where User_Id = Users.User_Id and activityId = laa.activity_id
								order by StartTime desc
							)
						,''0'')
						+ ''/''
						+
						ISNULL
						(
							(
								select top 1 RTRIM(REPLACE(maxScore, ''.00'','' '')) from #tblScormDetails 
								where User_Id = Users.User_Id and activityId = laa.activity_id
								order by StartTime desc
							)
						,''0'')
					)
				else
					(
						ISNULL
						(
							(
								select top 1 RTRIM(REPLACE(rawScore, ''.00'','' '')) from #tblScormDetails 
								where User_Id = Users.User_Id and activityId = laa.activity_id
								order by StartTime desc
							)
						,''0'')
					)
				end
			) as '+ @aliasScore + ','
			+ @UdfSummaryColumnName + '
			from 
			Users 
			INNER JOIN #tblModuleUserIds ma on ma.User_Id =  Users.User_Id 
			LEFT JOIN #tblActivityUserIds laa on ma.User_Id = laa.User_Id
			LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ) as innerTable'

	DECLARE @WhereQuery NVARCHAR(MAX) = IIF(@completionStatus is null, '', ' where ' + @aliasIsCompleted +' = '+CAST(@completionStatus as varchar(20)))

	DECLARE @orderQuery NVARCHAR(MAX) = ' ORDER BY ' + IIF('true' = @ColumnEncrytpionEnabled,' [Score]', 
										case when @isReport = 0 then 
											ISNULL(@orderBy,'[userDisplayName]') 
											else '[User Name]' end  ) 
											+ ' '  + 
										case when @isReport = 0 then ISNULL(@orderType,'ASC') else 'ASC' end
						
	DECLARE @fetchQuery NVARCHAR(MAX) = case when @isReport = 0 
										then
										'
										OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
										FETCH NEXT ' + ISNULL(cast(@fetchCount as varchar(20)),'2000000000') + ' ROWS ONLY'
										else
										''
										end
	
	DECLARE @Query NVARCHAR(MAX)= 'SELECT '+@ColumnQuery + @FromQuery + @WhereQuery + @orderQuery + @fetchQuery
	DECLARE @CountQuery NVARCHAR(MAX)= 'SELECT @totalCount = COUNT(1)'+ @FromQuery + @WhereQuery 

	EXEC sp_Executesql @CountQuery, N'@totalCount INT OUTPUT', @totalCount OUTPUT
	EXEC(@Query)

END
GO
---- End of Script 5


 CREATE OR ALTER PROCEDURE UpdateSessionsParticipationLogs
	@moduleId INT,
	@sessionIds NVARCHAR(MAX)
AS 
BEGIN
		-- drop table if exists #tblSessionIds
		-- drop table if exists #tblAddtionalBatchLogs
		CREATE TABLE #tblAddtionalBatchLogs
		(
			userId INT,
			batchId INT,
			attendance int, 
			comments NVARCHAR(MAX), 
			isByQrCode BIT,
			scannedOn DATETIME,
			sessionParticipationLog NVARCHAR(MAX)
		)

		CREATE TABLE #tblSessionIds
		(
			sessionId INT
		)

		INSERT INTO #tblSessionIds
			SELECT value from openjson(@sessionIds)

		INSERT INTO #tblAddtionalBatchLogs
			select  
				User_Id as userId,batchId,attendance,comments,isByQrCode,scannedOn,sessionParticipationLog
				from Module_Audiences
				cross apply OPENJSON(Participation_Log,'$.additionalParticipationLogs') 
				with 
				( 
					attendance int '$.attendance', 
					comments NVARCHAR(MAX) '$.comments', 
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,  
					batchId int '$.batchId' 
				)a   Where Module_ID = @moduleId 


		Update adLog set sessionParticipationLog =
				(
				select
				a.sessionId,
				a.attendance,
				a.comments,
				a.isByQrCode,
				a.scannedOn,
				a.sessionParticipationLog
				from openjson(sessionParticipationLog,'$')
				with
				(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments', 
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' as json
				)a
				where a.sessionId NOT IN  (select sessionId from #tblSessionIds) and batchId = adLog.batchId
		FOR JSON PATH
		) from #tblAddtionalBatchLogs adLog


		-- Updating Additional participation log with Temp table 
		Update ma SET Participation_Log = 
		JSON_MODIFY(Participation_Log,'$.additionalParticipationLogs',
		(
			select 
			adLog.batchId,
			adLog.attendance,
			adLog.comments,
			adLog.isByQrCode,
			adLog.scannedOn,
			json_query(adLog.sessionParticipationLog) as sessionParticipationLog
			for json path
		)
		) from Module_Audiences ma
		JOIN #tblAddtionalBatchLogs adLog on adLog.userId = User_Id
		Where Module_ID = @moduleId

		-- Updating participation log
		Update ma SET Participation_Log = 
		JSON_MODIFY(Participation_Log,'$.sessionParticipationLog',
		(
			select
			sessionId,
			attendance,
			comments,
			isByQrCode,
			scannedOn,
			sessionParticipationLog
			from
			openjson(participation_log,'$.sessionParticipationLog')
			with
			(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments', 
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog'
			)a
			where a.sessionId NOT IN  (select sessionId from #tblSessionIds)
			FOR JSON PATH
		)
		) from Module_Audiences ma Where Module_ID = @moduleId

END

GO
---- End of Script 6


/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 10/15/2022 8:57:29 AM ******/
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

--drop table if exists #tmpJourneyElement  
--drop table if exists #tmpJourneyEvaluationInfo  
--drop table if exists #tmpUserIds  
--drop table if exists #tmpJourneySummary  
--drop table if exists #tblJourneyDates


CREATE TABLE #tmpJourneyElement  
(  
 elementId INT,  
 isComplete BIT,  
 userId INT  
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
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 1 )  
 BEGIN  
  INSERT INTO #tmpJourneyElement  
  Select distinct
  jm.Learning_Item_Id,  
  ma.Is_Complete,  
  ma.User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID  
  INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1  
 END  
  
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 2 )  
 BEGIN  
  INSERT INTO #tmpJourneyElement  
  Select distinct
  jm.Learning_Item_Id,  
  aa.Is_Complete,  
  aa.User_Id  
  From  
  Journey_Mandatory_Learning jm  
  INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id  
  INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id  
  INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2  
 END  
  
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
  Where jm.Journey_Id = @journeyId
  GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
  
  INSERT INTO #tmpJourneyElement  
  Select
  ea.Evaluation_Id,  
  case when AVG(ea.Evaluation_Status) = 1 then 1 else 0 end,  
  ea.Evaluatee_User_Id  
  From  
  Journey_Mandatory_Learning jm  
  LEFT JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id  
  LEFT JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id  
  INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId  
  WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4  
  GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id  
 END  
  
 CREATE TABLE #tmpJourneySummary  
 (  
	Journey_Id INT,  
	User_Id INT,  
	Learning_Items_Assigned INT,  
	Learning_Items_Completed INT,  
	Learning_Items_Count INT,  
	Is_Complete INT  
 )  
  
 INSERT INTO #tmpJourneySummary  
  SELECT   
  @journeyId,  
  userId,  
  (SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,@elementCount  
  ,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  FROM #tmpUserIds  
  
 --Update Start Date and End for the Journey Users 
	SET @Query = N'
		INSERT INTO #tblJourneyDates
		Select
		a.User_Id,
		MIN(Start_Date),
		MAX(End_Date)
		from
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
	Completed_On = CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END
	FROM Journey_User_Summary  
	JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id  
	JOIN #tblJourneyDates on #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
	WHERE Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(10)) + ''

EXEC (@updateQuery)
   
 --Inserting records if not already present in the table  
 INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete,Started_On,Completed_On)  
 SELECT   
 #tmpJourneySummary.Journey_Id,  
 #tmpJourneySummary.User_Id,  
 #tmpJourneySummary.Learning_Items_Assigned,  
 #tmpJourneySummary.Learning_Items_Completed,  
 #tmpJourneySummary.Learning_Items_Count,  
 #tmpJourneySummary.Is_Complete,
 #tblJourneyDates.Start_Date,
 CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END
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
  Completed_On = null
  FROM Journey_User_Summary  
  JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId  
  WHERE Journey_User_Summary.Journey_Id = @journeyId  
 END  
END

GO
 
---- End of Script 7


CREATE OR ALTER  PROCEDURE [dbo].[UpdateLeaderboardPointsFromSettings]
AS
BEGIN

-- Disabling trigger since trigger update is taking long time.
ALTER TABLE Leaderboard_Log DISABLE TRIGGER TrgAfterUpdate_Leaderboard_Log

-- updating Leaderboard_Log with the latest configured points.
UPDATE Leaderboard_Log SET
Points_Earned = 
ISNULL
(
(
	select 
	cast(value as DECIMAL(18,2))
	from Application_Settings 
	CROSS APPLY
	OPENJSON(Setting_Value,'$.pointsTable')
	where Setting_Id = 18 and
	CASE
	WHEN [key] =  'login' THEN 'onUserLogin'
	WHEN [key] =  'selfPacedModuleCompletion' THEN 'onSelfPacedModuleCompleted'
	WHEN [key] =  'earlySelfPacedModuleCompletion' THEN 'onearlySelfPacedModuleCompletion'
	WHEN [key] =  'maxScoreCredit' THEN 'onMaxScoreCredit'
	WHEN [key] =  'selfPacedModuleActivityCompletion' THEN 'onSelfPacedModuleActivityCompleted'
	WHEN [key] =  'classroomModuleCompletion' THEN 'onClassroomModuleCompletion'
	WHEN [key] =  'buzzPostCreation' THEN 'onBuzzPostCreated'
	WHEN [key] =  'firstLogin' THEN 'onUserFirstLogin'
	WHEN [key] =  'buzzPostCommentCreation' THEN 'onBuzzPostCommentCreated'
	WHEN [key] =  'documentActivityCompletion' THEN 'onDocumentActivityCompleted'
	WHEN [key] =  'assignmentActivityCompletion' THEN 'onAssignmentActivityCompleted'
	WHEN [key] =  'quizActivityPassCompletion' THEN 'onQuizActivityPassCompleted'
	WHEN [key] =  'quizActivityFailCompletion' THEN 'onQuizActivityFailCompleted'
	WHEN [key] =  'webLinkActivityCompletion' THEN 'onWebLinkActivityCompleted'
	WHEN [key] =  'videoActivityCompletion' THEN 'onVideoActivityCompleted'
	WHEN [key] =  'interactiveActivityCompletion' THEN 'onInteractiveActivityCompleted'
	WHEN [key] =  'youTubeActivityCompletion' THEN 'onYouTubeActivityCompleted'
	WHEN [key] =  'flashCardActivityCompletion' THEN 'onFlashCardActivityCompleted'
	WHEN [key] =  'attendLiveClass' THEN 'onAttendLiveClass'
	WHEN [key] =  'watchRecordingReplay' THEN 'onWatchRecordingReplay'
	WHEN [key] =  'attendLiveClassAndWatchRecordingReplay' THEN 'onAttendLiveClassAndWatchRecordingReplay'
	WHEN [key] =  'selfPacedModuleSurveySubmission' THEN 'onSelfPacedModuleSurveySubmitted'
	WHEN [key] =  'classroomModuleSurveySubmission' THEN 'onClassroomSurveySubmitted'
	WHEN [key] =  'artifactArticleCompletion' THEN 'onArtifactArticleCompleted'
	WHEN [key] =  'artifactVideoCompletion' THEN 'onArtifactVideoCompleted'
	WHEN [key] =  'artifactPodcastCompletion' THEN 'onArtifactPodcastCompleted'
	WHEN [Key] =  'journeyCompletion' THEN 'onJourneyCompleted'
	END
	= Event_Identifier
)
,Points_Earned)

-- Enabling the trigger back
ALTER TABLE Leaderboard_Log ENABLE TRIGGER TrgAfterUpdate_Leaderboard_Log


-- Updating Leaderboard_Monthly_Summary table with the latest leaderboard log values
UPDATE Leaderboard_Monthly_Summary SET
Points_Earned = 
(
	select 
	SUM(Points_Earned) 
	from 
	Leaderboard_Log 
	where
	DATEPART(YEAR, Event_Date) = Year
	and DATEPART(MONTH, Event_Date) = Month
	and User_Id = Leaderboard_Monthly_Summary.User_Id
),
Skill_Aggregates = 
(
	select 
	Skill_Id as skillId,
	SUM(Points_Earned) as pointsEarned
	from 
	Leaderboard_Log 
	where
	DATEPART(YEAR, Event_Date) = Year
	and DATEPART(MONTH, Event_Date) = Month
	and User_Id = Leaderboard_Monthly_Summary.User_Id
	and Skill_Id is not null
	group by Skill_Id
	FOR JSON PATH
)

-- Updating Leaderboard table with the latest leaderboard log values
UPDATE Leaderboard SET 
Score = 
ISNULL
(
(
	select SUM(Points_Earned) from Leaderboard_Log
	where User_Id = Leaderboard.User_Id
)
,0)

END

GO
---- End of Script 8


-- Adding Module_Id,User_Id as Unique key
ALTER TABLE Module_Audiences
  ADD CONSTRAINT UQ_Module_Audiences UNIQUE(Module_Id, User_Id);
GO
---- End of Script 9


UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.skillAssessmentConfiguration', JSON_QUERY(N'{"isEnabled": false}'))
WHERE Setting_Id = 42
GO


DROP TABLE IF EXISTS #tblSkills

CREATE TABLE #tblSkills 
(
    rowNumber INT IDENTITY(1,1),
    skillId INT
)

INSERT INTO #tblSkills (skillId)
SELECT DISTINCT Skill_Id
FROM Skill_Assessments

DECLARE @totalSkillsCount INT = (SELECT COUNT(1) FROM #tblSkills)
DECLARE @updatedSkillsRow INT = 1

BEGIN TRAN [SkillAssessmentUpdateTrans];

BEGIN TRY

    WHILE @updatedSkillsRow <= @totalSkillsCount
    BEGIN
        DECLARE @currentSkillId int = (SELECT SkillId FROM #tblSkills WHERE rowNumber = @updatedSkillsRow)
        DECLARE @assessmentType int, @assessmentConfig NVARCHAR(max);

        SELECT 
            TOP 1
            @assessmentType = Assessment_Type,
            @assessmentConfig = Assessment_Config
        FROM Skill_Assessments
        WHERE Skill_Id = @currentSkillId AND Target_Proficiency IS NULL

        DECLARE @targetProficiency INT = 1
        WHILE @targetProficiency <= 5 AND @assessmentType IS NOT NULL
        BEGIN

            IF NOT EXISTS (SELECT 1 FROM Skill_Assessments WHERE Skill_Id = @currentSkillId AND Target_Proficiency = @targetProficiency) 
            BEGIN
                INSERT INTO Skill_Assessments 
                    (Skill_Id, Assessment_Type, Assessment_Config,Target_Proficiency,Created_On,Updated_On)
                VALUES(@currentSkillId, @assessmentType, @assessmentConfig, @targetProficiency, GETUTCDATE(), GETUTCDATE())
            END

            SET @targetProficiency = @targetProficiency + 1
        END

        DELETE FROM Skill_Assessments
        WHERE Skill_Id = @currentSkillId AND Target_Proficiency IS NULL

        SET @updatedSkillsRow = @updatedSkillsRow + 1
    END

    COMMIT TRANSACTION [SkillAssessmentUpdateTrans]
    PRINT('Skill Assessments table updated successfully')

END TRY

BEGIN CATCH
    ROLLBACK TRANSACTION [SkillAssessmentUpdateTrans]
    PRINT('Skill Assessments table update failed')
END CATCH

DROP TABLE IF EXISTS #tblSkills
GO
---- End of Script 10


UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.journeyCompletion',cast(0 as INT))
WHERE Setting_Id = 18
GO

SET IDENTITY_INSERT Constants_Notification_Types ON
IF NOT EXISTS (SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 74)
BEGIN
    INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES
    (
        74,
        'JOURNEY_COMPLETE',
        'Congratulations! You have successfully completed the {term_journey_1} titled ''{0}''. Click here to see the points you have earned!',
        NULL,
        NULL,
        1,
        'When users complete an Journey'
    )
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO

SET IDENTITY_INSERT Constants_Leaderboard_Point_Definitions ON
IF NOT EXISTS(SELECT 1 FROM Constants_Leaderboard_Point_Definitions WHERE Event_Id = 30 AND Category = 'Learning')
BEGIN
    INSERT INTO Constants_Leaderboard_Point_Definitions(Event_Id,Event_Name,Description,Category,Locale_Settings)
    VALUES
    (
        30,
        'journeyCompletion',
        'Completion of a Standard {term_journey_1} by a {term_learner_1}',
        'Learning',
        NULL
    )
END
SET IDENTITY_INSERT Constants_Leaderboard_Point_Definitions OFF
GO

SET IDENTITY_INSERT Constants_Notification_Types ON
IF NOT EXISTS(SELECT 1 FROM Constants_Notification_Types WHERE Notification_Type_Id = 75)
BEGIN
	INSERT INTO Constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
	VALUES
	(
		75,
		'JOURNEY_REVOKE_POINTS',
		'One of {term_journey_1}''s leaderboard points have been revoked',
		NULL,
		NULL,
		1,
		'When journey user state becomes Inprogress'
	)
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO

IF NOT EXISTS(SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 94)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		94,
		'One of your {term_journey_1}''s leaderboard points have been revoked',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
		'learnerName,journeyName',
		'One of your {{journeyTerminology}}''s leaderboard points have been revoked',
		'Dear {{learnerName}},<br/><br/>Some changes have been made to the content within the Journey, {{journeyName}}, that you had earlier completed. Complete these to win back the revoked points.',
		'<br/><br/>Happy Learning!',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		'{}',
		NULL
	)
END
GO

ALTER TABLE Scorecard_Container_Component DROP CONSTRAINT PK_ScoreCard_Custom_Component_Definitions
GO
ALTER TABLE Scorecard_Container_Component ADD CONSTRAINT PK_ScoreCard_Custom_Component_Definitions PRIMARY KEY (Global_Row_Id)
GO

INSERT INTO Leaderboard_Log(User_Id,Event_Identifier,Event_Date,Event_Entity_Id,Points_Earned,Points_MetaData,Updated_On,Skill_Id)
SELECT Journey_User_Summary.User_ID,'onJourneyCompleted',GETUTCDATE(),Journey_Id,0,'',GETUTCDATE(),NULL
FROM Journey_User_Summary
INNER JOIN Users ON Users.User_Id = Journey_User_Summary.User_Id
WHERE Is_Complete = 1 AND NOT EXISTS (
        SELECT 1
        FROM Leaderboard_Log
        WHERE Leaderboard_Log.User_Id = Journey_User_Summary.User_Id
        AND Leaderboard_Log.Event_Entity_Id = Journey_User_Summary.Journey_Id
        AND Leaderboard_Log.Event_Identifier = 'onJourneyCompleted'
    )
GO

Update Constants_Email_Types Set Email_Type_Description = 'An element has been unlocked on a Drip {term_journey_1}'
where Email_Type_Id = 92
GO
---- End of Script 11


UPDATE Constants_Email_Types
SET Email_Type_Description = 'An element has been unlocked on a Drip {{journeyTerminology}}',
Email_Subject = 'An element has been unlocked on a Drip {{journeyTerminology}}'
WHERE Email_Type_Id = 92
GO
---- End of Script 12



IF COL_LENGTH('User_FacialImage', 'Reject_Reason') IS NULL
BEGIN
    ALTER TABLE User_FacialImage
    ADD Reject_Reason nvarchar(1000) NULL

END

GO
---- End of Script 13


IF NOT EXISTS (SELECT 1 FROM Constants_Language WHERE Disprz_Language_Code = 'pt-br')
BEGIN
	PRINT N'Adding Brazilian Portuguese as a new language on Disprz'
	INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES ('pt-br', N'Português do Brasil')
END
ELSE
	PRINT N'Brazilian Portuguese ALREADY ADDED as a language on Disprz'
GO
---- End of Script 14
