

/****** Object:  StoredProcedure [dbo].[GetOrganisationReportAggregateCounts]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetOrganisationReportAggregateCounts]
GO
/****** Object:  StoredProcedure [dbo].[GetOrganisationReportAggregateCounts]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE PROCEDURE [dbo].[GetOrganisationReportAggregateCounts]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT
AS
BEGIN

--IF OBJECT_ID('tempdb..#cteUserManager') IS NOT NULL
--    DROP TABLE #cteUserManager

--IF OBJECT_ID('tempdb..#cteModuleEngagementDetails') IS NOT NULL
--    DROP TABLE #cteModuleEngagementDetails

--IF OBJECT_ID('tempdb..#cteAssesmentEngagementDetails') IS NOT NULL
--    DROP TABLE #cteAssesmentEngagementDetails

CREATE TABLE #cteUserManager
(
User_Id INT
)

CREATE TABLE #cteModuleEngagementDetails
(
Module_Id INT,
UserCount INT,
ParticipationPercentage DECIMAL(5,2),
CompletionPercentage  DECIMAL(5,2)
)


CREATE TABLE #cteAssesmentEngagementDetails
(
Activity_ID INT,
UserCount INT,
PassPercentage DECIMAL(5,2),
AverageScore  DECIMAL(5,2)
);


WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
)
insert into #cteUserManager

select * from cteUserManager



insert into #cteModuleEngagementDetails

select 
Module_Id,
(
	SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
) as UserCount,
(
	case when outerModules.Module_Type = 1 then 
		cast(
				(
					SELECT COUNT(DISTINCT Module_Audiences.User_Id) 
					FROM Module_Audiences
					INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
					INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
					INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
					AND Modules.Module_Type = 1 and Module_Audiences.User_Id in
					(
						SELECT User_Id FROM #cteUserManager
					) 
				)
		as decimal(5,2))
		/
		ISNULL
		(
			(
				NULLIF
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						)
					)
				,0)
			)
		,1) * 100
	when outerModules.Module_Type = 2 or outerModules.Module_Type = 3 then 
		cast(
				(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
						AND Modules.Module_Type IN (2,3)
						AND Module_Audiences.Completion_Percentage > 0
						AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						) 
				)
		as decimal(5,2))
		/
		ISNULL
		(
			(
				NULLIF
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						)
					)
				,0)
			)
		,1) * 100
	when outerModules.Module_Type = 4 then 
		cast(
				(
					SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
					INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
					AND Modules.Module_Type= 4
					AND Module_Audiences.Is_Complete = 1
					AND User_Id in
					(
						SELECT User_Id FROM #cteUserManager
					) 
				)
		as decimal(5,2))
		/
		ISNULL
		(
			(
				NULLIF
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						)
					)
				,0)
			)
		,1) * 100
	end
) as ParticipationPercentage,
(
	cast
	(
		(
			SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_Id = outerModules.Module_Id and  (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND Is_Complete = 1 AND User_Id in
			(
				SELECT User_Id FROM #cteUserManager
			) 
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
					INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
					(
						SELECT User_Id FROM #cteUserManager
					)
				)
			,0)
		)
	,1)  * 100
) as CompletionPercentage
from Modules outerModules where Module_Id in
(
	SELECT Module_Id FROM Module_Audiences where User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
) and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))

insert into #cteAssesmentEngagementDetails

select
Activity_ID,
(
	SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
	Learner_Activity_Analytics
	where Activity_Id = outerActivities.Activity_Id and
	User_Id IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as UserCount,
(
	cast
	(
		(
			select COUNT(UserId)
			from ActivityScores_View
			where activityId = outerActivities.Activity_Id and Result = 'Pass' and
			UserId IN
			(
				SELECT User_Id FROM #cteUserManager
			)
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
					Learner_Activity_Analytics
					where Activity_Id = outerActivities.Activity_Id and
					User_Id IN
					(
						SELECT User_Id FROM #cteUserManager
					)
				)
			,0)
		)
	,1) * 100
) as PassPercentage,
(
	select AVG(UserScorePercentage)
	from ActivityScores_View
	where activityId = outerActivities.Activity_Id and
	UserId IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as AverageScore
from Activities outerActivities
where Activity_ID in
(
	select
	Activity_ID
	FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	WHERE (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND Module_Audiences.User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
)
AND ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(outerActivities.Activity_Id) = 1) or Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) 



select
(
	SELECT COUNT(DISTINCT Skill_ID) FROM Skill_Users_Mapping
	WHERE User_ID IN
	(
		SELECT User_Id FROM #cteUserManager
	) AND EXISTS
	(
		SELECT Module_Id FROM Modules
		WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) 
	)
) as SkillCount,
(
	SELECT COUNT(DISTINCT Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	WHERE (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_ID IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as ModuleCount,
(
	SELECT COUNT(DISTINCT Journey_Users.Journey_Id) FROM Journey_Users
	INNER JOIN Learner_Journeys on Journey_Users.Journey_Id = Learner_Journeys.Journey_Id
	WHERE Learner_Journeys.Journey_Type = 1 AND User_ID IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as JourneyCount,
(
	SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	WHERE (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
) as ModuleUsersCount,
ISNULL
(
	(
		select cast(SUM(UserCount * ParticipationPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from #cteModuleEngagementDetails
	) 
,0) as ModuleParticipationPercentage,
ISNULL
(
	(
		select cast(SUM(UserCount * CompletionPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from #cteModuleEngagementDetails
	) 
,0) as ModuleCompletionPercentage,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND 
	((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) AND
	User_Id IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as AssesmentCount,
ISNULL((
	select COUNT(User_Id) from 
	(
		SELECT DISTINCT Module_Audiences.User_Id FROM Activities 
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND 
		((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3)) AND
		Module_Audiences.User_Id IN
		(
			SELECT User_Id FROM #cteUserManager
		)

		UNION

		SELECT DISTINCT Module_Audiences.User_Id FROM Activities 
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND 
		(Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%') AND
		Module_Audiences.User_Id IN
		(
			SELECT User_Id FROM #cteUserManager
		)
	)a
),0) as AssesmentUserCount,
ISNULL
(
	(
		select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from #cteAssesmentEngagementDetails
	)
,0) as AssesmentPassPercentage,
ISNULL
(
	(
		select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from #cteAssesmentEngagementDetails
	)
,0) as AssesmentAverageScore


END


GO
---- End of Script 1


CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByUDF]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@fieldId INT
AS
BEGIN
	
--DROP TABLE IF EXISTS #cteUserManager
--DROP TABLE IF EXISTS #cteUserMetaDataUsers
--DROP TABLE IF EXISTS #cteUserDefinedFields
--DROP TABLE IF EXISTS #cteUserDefinedFieldsWithUserIds
--DROP TABLE IF EXISTS #cteModuleIdsForUserDefinedFields
--DROP TABLE IF EXISTS #cteModuleEngagementDetails
--DROP TABLE IF EXISTS #cteAssesmentEngagementDetails
--DROP TABLE IF EXISTS #cteActivityIdsForUserDefinedFields
--DROP TABLE IF EXISTS #cteModuleCountsForUserDefinedFields
	

CREATE TABLE #cteUserManager
(
User_Id INT
)

CREATE TABLE #cteUserMetaDataUsers
(
User_Id INT,
Field_Id INT,
Field_Value NVARCHAR(300)
)

CREATE TABLE #cteUserDefinedFields
(
FieldId INT,
FieldName NVARCHAR(300),
FieldType NVARCHAR(100),
ListId INT,
FieldValue NVARCHAR(300)
)

CREATE TABLE #cteUserDefinedFieldsWithUserIds
(
FieldId INT,
FieldName NVARCHAR(300),
FieldType NVARCHAR(100),
ListId INT,
FieldValue NVARCHAR(300),
UserIds NVARCHAR(MAX)
)

CREATE TABLE #cteModuleIdsForUserDefinedFields
(
Module_Id INT,
FieldId INT,
UserIds NVARCHAR(MAX),
FieldValue NVARCHAR(300)
)

CREATE TABLE #cteModuleCountsForUserDefinedFields
(
Module_Id INT,
FieldId INT,
FieldValue NVARCHAR(300),
UserCount INT,
ParticipationCount decimal(5,2),
CompletionCount decimal(5,2)
)

CREATE TABLE #cteModuleEngagementDetails
(
Module_Id INT,
FieldId INT,
FieldValue NVARCHAR(300),
UserCount INT,
ParticipationPercentage DECIMAL(5,2),
CompletionPercentage  DECIMAL(5,2)
)


CREATE TABLE #cteAssesmentEngagementDetails
(
Activity_ID INT,
FieldId INT,
FieldValue NVARCHAR(300),
UserCount INT,
PassPercentage DECIMAL(5,2),
AverageScore  DECIMAL(5,2)
)

CREATE TABLE #cteActivityIdsForUserDefinedFields
(
Activity_ID INT,
FieldId INT,
UserIds NVARCHAR(MAX),
FieldValue NVARCHAR(300)
);


WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
)
insert into #cteUserManager

select * from cteUserManager

insert into #cteUserMetaDataUsers

select User_Id,Field_Id,Field_Value from User_Meta_Data where user_id in 
(
	select User_Id from #cteUserManager
) and Field_Id = @fieldId




insert into #cteUserDefinedFields

select distinct #cteUserMetaDataUsers.Field_Id as FieldId,
Organisation_Meta_Data_Definitions.Field_Name as FieldName,
Organisation_Meta_Data_Definitions.Field_Type as FieldType,
null as ListId,
#cteUserMetaDataUsers.Field_Value as FieldValue
from Organisation_Meta_Data_Definitions 
inner join #cteUserMetaDataUsers on Organisation_Meta_Data_Definitions.Field_Id = #cteUserMetaDataUsers.Field_Id
where lower(Field_Type) = 'string'

Union 

select distinct Organisation_Meta_Data_Definitions.Field_Id,
Organisation_Meta_Data_Definitions.Field_Name as FieldName,
Organisation_Meta_Data_Definitions.Field_Type as FieldType,
User_Defined_Fields_List_Master.List_Item_Id as ListId,
List_Item_Value as Field_Value
from Organisation_Meta_Data_Definitions 
inner join #cteUserMetaDataUsers on Organisation_Meta_Data_Definitions.Field_Id = #cteUserMetaDataUsers.Field_Id
inner join User_Defined_Fields_List_Master on #cteUserMetaDataUsers.Field_Id = User_Defined_Fields_List_Master.Field_Id and #cteUserMetaDataUsers.Field_Value = cast(List_Item_Id as nvarchar(300))

insert into #cteUserDefinedFieldsWithUserIds

select 
FieldId,
FieldName,
FieldType,
ListId,
FieldValue,
(
STUFF((SELECT distinct ',' + cast(User_Id as varchar(50))
FROM #cteUserMetaDataUsers
WHERE Field_Id = #cteUserDefinedFields.FieldId and
Field_Value = (case when lower(#cteUserDefinedFields.FieldType) = 'string' then #cteUserDefinedFields.FieldValue else cast(#cteUserDefinedFields.ListId as nvarchar(300)) end)

FOR XML PATH('')
), 1, 1, '')
) as UserIds
from #cteUserDefinedFields


insert into #cteModuleIdsForUserDefinedFields

select distinct Module_Id,FieldId,UserIds,FieldValue 
from #cteUserDefinedFieldsWithUserIds 
CROSS APPLY
(
	SELECT Module_Id,value 
	FROM 
	STRING_SPLIT(UserIds,',') inner join Module_Audiences on value = User_Id
)a


insert into #cteModuleCountsForUserDefinedFields
select 
#cteModuleIdsForUserDefinedFields.Module_Id,
FieldId,
FieldValue,
(
	SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as UserCount,
(
	case when outerModules.Module_Type = 1 then 	
		cast(
				(
					SELECT COUNT(DISTINCT Module_Audiences.User_Id) 
					FROM Module_Audiences
					INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
					INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
					INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
					AND Modules.Module_Type = 1 and Module_Audiences.User_Id in
					(
						SELECT value FROM STRING_SPLIT(UserIds,',')
					)
				)
		as decimal(5,2))
	when outerModules.Module_Type = 2 or outerModules.Module_Type = 3 then 
		cast(
				(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
						AND Modules.Module_Type IN (2,3)
						AND Module_Audiences.Completion_Percentage > 0
						AND User_Id in
						(
							SELECT value FROM STRING_SPLIT(UserIds,',')
						)
				)
		as decimal(5,2))
				
	when outerModules.Module_Type = 4 then 
		cast(
				(
					SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
					INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
					AND Modules.Module_Type= 4
					AND Module_Audiences.Is_Complete = 1
					AND User_Id in
					(
						SELECT value FROM STRING_SPLIT(UserIds,',')
					)
				)
		as decimal(5,2))
				
	end
) as ParticipationCount,
cast
(
	(
		SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Modules.Module_Id = outerModules.Module_Id and  (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Is_Complete = 1 AND User_Id in
		(
			SELECT value FROM STRING_SPLIT(UserIds,',')
		)
	)
as decimal(5,2)) as CompletionCount
from #cteModuleIdsForUserDefinedFields 
INNER JOIN Modules outerModules on #cteModuleIdsForUserDefinedFields.Module_Id = outerModules.Module_Id
where (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))	

insert into #cteModuleEngagementDetails

select 
#cteModuleCountsForUserDefinedFields.Module_Id,
FieldId,
FieldValue,
UserCount,
ParticipationCount / ISNULL(UserCount,1) * 100 as ParticipationPercentage,
CompletionCount / ISNULL(UserCount,1) * 100 as CompletionPercentage
from #cteModuleCountsForUserDefinedFields 



insert into #cteActivityIdsForUserDefinedFields
select
DISTINCT Activities.Activity_ID,FieldId,UserIds,FieldValue  from #cteModuleIdsForUserDefinedFields
INNER JOIN Modules on #cteModuleIdsForUserDefinedFields.Module_Id = Modules.Module_Id
INNER JOIN Module_Activities_Mapping ON #cteModuleIdsForUserDefinedFields.Module_ID = Module_Activities_Mapping.Module_ID
INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
where ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) 
and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))	

insert into #cteAssesmentEngagementDetails

select
Activity_ID,
FieldId,
FieldValue,
(
	SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
	Learner_Activity_Analytics
	where Activity_Id = outerActivities.Activity_Id and
	User_Id IN
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as UserCount,
(
	cast
	(
		(
			select COUNT(UserId)
			from ActivityScores_View
			where activityId = outerActivities.Activity_Id and Result = 'Pass' and
			UserId IN
			(
				SELECT value FROM STRING_SPLIT(UserIds,',')
			)
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
					Learner_Activity_Analytics
					where Activity_Id = outerActivities.Activity_Id and
					User_Id IN
					(
						SELECT value FROM STRING_SPLIT(UserIds,',')
					)
				)
			,0)
		)
	,1) * 100
) as PassPercentage,
(
	select AVG(UserScorePercentage)
	from ActivityScores_View
	where activityId = outerActivities.Activity_Id and
	UserId IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as AverageScore
from #cteActivityIdsForUserDefinedFields outerActivities

select
FieldName,
FieldValue,
ListId,
(
	SELECT count(distinct Item) FROM UTIL_SplitString(UserIds,',')
) as UserCount,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	) 
	AND EXISTS
	(
		SELECT Module_Id FROM Modules
		WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Modules.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as ModuleCount,
(
	select count(distinct Journey_Users.Journey_Id) from Journey_Users 
	INNER JOIN Learner_Journeys on Journey_Users.Journey_Id = Learner_Journeys.Journey_Id
	where Learner_Journeys.Journey_Type = 1 AND User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as JourneyCount,
ISNULL
(
	(
		select cast(SUM(UserCount * ParticipationPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteModuleEngagementDetails
		where #cteModuleEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteModuleEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	) 
,0) as ParticipationPercentage,
ISNULL
(
	(
		select cast(SUM(UserCount * CompletionPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteModuleEngagementDetails
		where #cteModuleEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteModuleEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	) 
,0) as CompletionPercentage,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
	and User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as AssesmentCount,
ISNULL
(
(
	select COUNT(User_Id) from 
	(
		SELECT DISTINCT Module_Audiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
		and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3))
		and Module_Audiences.User_Id in
		(
			SELECT value FROM STRING_SPLIT(UserIds,',')
		)
			
		UNION

		SELECT DISTINCT Module_Audiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
		and (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')
		and Module_Audiences.User_Id in
		(
			SELECT value FROM STRING_SPLIT(UserIds,',')
		)
	)a
),0) as AssesmentUserCount,
ISNULL
(
(
	(
		select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where #cteAssesmentEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteAssesmentEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	)
),0) as PassPercentage,
ISNULL
(
(
	(
		select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where #cteAssesmentEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteAssesmentEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	)
),0) as AverageScore
from
#cteUserDefinedFieldsWithUserIds
order by FieldValue

END

GO
---- End of Script 2


CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByUser]
	@managerId INT,
	@managerTypeId INT
AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery1 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery2 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery3 AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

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
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL,
Result NVARCHAR(10)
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
select * from ActivityScores_View
where UserId in
(
	select User_Id from #tblUserIds
)



select Users.User_Id as UserId,
Users.User_Name as UserName,
(First_Name + ' ' + Last_Name) as UserFullName,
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
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id = Users.User_Id 
			
		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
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
	and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Result = 'Pass'
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(UserScorePercentage) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as AverageScore,
#tblUdfDetails.*,
(
	select First_Name + ' ' + Last_Name from Users where User_Id = User_Managers.Manager_Id
) as ReporteeOf,
Manager_Type_Name as ReporteeType,
User_Managers.Manager_Type_Id as ManagerTypeId,
cast
(
	(
		case when exists(select user_Id from User_Managers where manager_id=Users.User_Id  and Manager_Type_Id = @managerTypeId)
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
and Manager_Id = @managerId and User_Managers.Manager_Type_Id = @managerTypeId
order by (First_Name + ' ' + Last_Name) 

END


GO
---- End of Script 3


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
	@additionalFilterQuery NVARCHAR(MAX) = null
AS
BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @UdfFilterQuery AS NVARCHAR(MAX)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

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
	WHERE  journey_users.User_Id is null
END

IF @journeyIds IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
	WHERE  journey_users.User_Id is null
END

select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where (User_Status != 2 or ISNULL(@includeInActiveUsers,0) = 1)

END

GO

---- End of Script 4


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null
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
 enrolledOn DATETIME  
);  

CREATE TABLE #tblSPModules 
(  
 moduleId INT,
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
); 

CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME, 
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

CREATE TABLE #tblILTModules  
( 
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);

CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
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
 last_accessed_on
 AS lastAccessedOn,
 ma.Published_On as enrolledOn
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where 
 ma.User_Id = @userId AND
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
 ma.Published_On as enrolledOn  
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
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
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 where  
  ma.User_Id = @userId
  
Insert Into #tblILTModules 
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
        mb.Batch_Start_Date as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  where 
     ma.User_Id = @userId AND  
     (  
	  --Draft and Completed
	(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
      (  
       cmu.isSurveyAvailable = 1 AND 
       cmu.isSurveyAttended = 0 AND  
       cmu.Attendance_status = 'present'  
      ) 
     )

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME 
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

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

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@tmpCount>0)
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
IF(@tmpCount>0)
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

--Module types
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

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
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);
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
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from #allModulesToFilter as m inner join Modules as mod on mod.Module_ID=m.moduleId 
														inner join Skills as s on mod.Skill_ID=s.Skill_ID
														AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	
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
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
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
  Select * from #tblILTModules  Order By dueDate,modulePriority ASC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn ASC ;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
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
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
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
 Module_Image_URL as imageUrl  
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
from #tblFinalResult ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 5


CREATE OR ALTER        PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@fetchJourneySpecificDetails BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes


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
DECLARE @ModuleAttributes AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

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
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END


CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B

DECLARE @TableColumns NVARCHAR(MAX);

SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> ''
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

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Modules.Module_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Modules.Module_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId
END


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
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ','
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,'Journey_Name as ' + @aliasJourneyName+',','') +
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ',' + 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Module_AccessDetails_View.Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Module_AccessDetails_View.Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',CostPerLearner as '+ @aliasCostPerLearner +',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@isReport = 1 AND @ModuleAttributeColumns <> '', ',' + @ModuleAttributeColumns,'') + '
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
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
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
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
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
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join Module_Audiences on Module_Audiences.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = Module_Audiences.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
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
		AVG(UserScorePercentage) as AverageScore
		' 
		+
			case when @fetchAssesmentResult = 1 then
			',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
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
SET @SelectColumns = REPLACE(@SelectColumns,'Module_AccessDetails_View.Started_On','CAST(SWITCHOFFSET(Module_AccessDetails_View.Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')

SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
' + case when @fetchAssesmentDetail = 1 then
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
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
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



set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 


EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO
---- End of Script 6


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
				and Module_Due_Date is not null and DATEDIFF(day,Module_Due_Date,GETUTCDATE()) > 0
			then 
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
					or
					(Module_State = 1 and DATEDIFF(minute,GETUTCDATE(),cast(JSON_VALUE(Module_Metadata,'$.scheduledDate') as datetime)) < 60) -- when a trainer has forgot to start the session with-in an hour from scheduled time it should get rescheduled. From learner pperspective this will be a missed module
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

---- End of Script 7


--Adding My people widget in Corporate Landing Page

IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
	AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') LIKE '%myReportees%')
BEGIN
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgets', 
			JSON_QUERY('{ "componentId": "myReportees", "title": "My people" }')
		) 
	where Setting_Id = 34
END
GO
---- End of Script 8
 

CREATE OR ALTER PROCEDURE GetTopSkillsByEngagement
	@startTime DATETIME,
	@endTime DATETIME
AS
BEGIN

DECLARE @inputStartTime DATETIME = @startTime
DECLARE @inputEndTime DATETIME = @endTime

--DROP TABLE IF EXISTS #tblSkillDetails
--DROP TABLE IF EXISTS #tblSelfPacedModuleDetails
--DROP TABLE IF EXISTS #tblClassroomModuleDetails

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

CREATE TABLE #tblClassroomModuleDetails
(
Skill_Id INT,
Module_Id NVARCHAR(150),
User_Id INT,
Time_Spent INT
)

insert into #tblSelfPacedModuleDetails
select
Skill_Id,
Module_Audiences.Module_Id,
User_Id,
SUM(Cumulative_Time_Spent) as TimeSpent
from 
Module_Audiences
INNER JOIN Modules on  Module_Audiences.Module_ID = Modules.Module_ID
where
Module_Type = 1 and Started_On >= @inputStartTime and Started_On <= @inputEndTime
group by Skill_Id,Module_Audiences.Module_Id,User_Id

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
Module_Type = 2 and Is_Complete = 1 and Completed_On >= @inputStartTime and Completed_On <= @inputEndTime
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
Module_Type = 3 and Module_Audiences.Updated_On >= @inputStartTime and Module_Audiences.Updated_On <= @inputEndTime
group by Skills.Skill_Id,Skill_Name

-- Get TimeSpent for Classroom modules aggregated to the Skills
insert into #tblClassroomModuleDetails
select
Skills.Skill_Id,
Modules.Module_Id,
Module_Audiences.User_Id,
NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int),Module_Audiences.User_Id,@timeZone,@fullDayHours,@inputStartTime,@inputEndTime),0)
from Skills
INNER JOIN Modules on Skills.Skill_Id = Modules.Skill_Id
INNER JOIN Module_Audiences on Modules.Module_Id = Module_Audiences.Module_Id
INNER JOIN Module_Batches on Modules.Module_Id = Module_Batches.Module_Id and cast(ISNULL(JSON_VALUE(Audience_Metadata,'$.batchId'),0) as int) = Module_Batches.Batch_Id
where
Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1
and Batch_Start_Date >= @inputStartTime and Batch_Start_Date <= @inputEndTime

insert into #tblSkillDetails
select
Skills.Skill_Id,
Skill_Name,
AVG
(
Time_Spent
) as TimeSpent
from Skills
INNER JOIN #tblClassroomModuleDetails on Skills.Skill_Id = #tblClassroomModuleDetails.Skill_Id
group by Skills.Skill_Id,Skill_Name


select TOP 3 Skill_Id as skillId,Skill_Name as name,AVG(Time_Spent) as countValue
from #tblSkillDetails
group by Skill_Id,Skill_Name order by AVG(Time_Spent) desc

END

GO

---- End of Script 10
