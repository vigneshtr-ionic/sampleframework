

CREATE OR ALTER PROCEDURE [dbo].[GetModuleActivityAnalytics]
(
    @moduleId INT
)
AS

BEGIN

    -- DROP TABLE IF EXISTS #tblActivityScore
    -- DROP TABLE IF EXISTS #tblActityGroup
    -- DROP TABLE IF EXISTS #tblFilterActivityGroup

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
		status nvarchar(50)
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
		Activity_Score,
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

  	DECLARE @totalTimeSpent As Nvarchar(max) = 'sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time))'

    
    INSERT INTO #tblActityGroup
		SELECT ma.User_Id, mam.Activity_Id,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId') as groupId,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as languageCode,
		CASE 
			WHEN lac.User_Id IS NOT NULL
				THEN 
				'Completed'
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL
				THEN 'In-Progress'
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL
				THEN 'Not Started' 
			end as status
		from Module_Audiences ma
		JOIN Module_Activities_Mapping mam on ma.Module_ID = mam.Module_ID
		LEFT JOIN Learner_Activity_Completion lac on mam.Activity_ID = lac.Activity_Id and ma.User_Id = lac.User_Id
		LEFT JOIN Learner_Activity_Analytics laa on mam.Activity_ID = laa.Activity_Id and ma.User_Id = laa.User_Id
		AND lac.User_Id IS NULL
		WHERE ma.Module_ID = @moduleId
		order by ma.User_Id

	INSERT INTO #tblFilterActivityGroup
		SELECT User_Id,groupId,
		CASE 
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
				THEN 'Completed'
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
				THEN 'In-Progress'
			ELSE 'Not started'
			END 
		as activityStatus,
		CASE
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
				THEN (select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
				THEN (select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
			ELSE (select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Not started')
			END 
		AS Activity_Id,
		CASE 
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
				THEN (select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
				THEN (select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
			ELSE (select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Not started')
			END 
		AS languageCode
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
        CONCAT(First_Name,'' '',Last_Name) as [userFullName],
        User_Name as [userName],
        Users.User_Id as [userId],
        Activity_Name as [activityName],
        Activity_Type_ID as [activityType],
        activityStatus as [status],
        Module_Activities_Mapping.Activity_Id,
        (
            select MIN(Start_Time)
            from Learner_Activity_Analytics 
            where Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Analytics.User_Id = Users.User_Id 
        ) as [startedon],
        Learner_Activity_Completion.Completed_On as [completedon],
        Learner_Activity_Completion.Is_Complete as [iscomplete],
        cast(Estimated_Duration / 60.0 as decimal(18,2)) as [activityDuration],
        (select cast(
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' != '''' and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        ) / 60.0
                    )
            when ' + @totalTimeSpent + ' != ''''
                then dbo.MinOfTwo(
                    ' + @totalTimeSpent + ', 
                    (2 * Estimated_Duration)
                ) / 60.0
            else
                null
            end
            as decimal(18,2)) from Learner_Activity_Analytics
            WHERE Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
            AND  Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id)  
        as timeSpent,
        JSON_VALUE(Mapping_Meta_Data,''$.contentLanguage'') as languageCode,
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
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max))+ ' order by [UserFullName], [activityName]'

    EXEC(@Query)

END
Go

---- End of Script 1


CREATE OR ALTER PROCEDURE [dbo].[GetModuleActivityAnalytics]
(
    @moduleId INT
)
AS

BEGIN

    -- DROP TABLE IF EXISTS #tblActivityScore
    -- DROP TABLE IF EXISTS #tblActityGroup
    -- DROP TABLE IF EXISTS #tblFilterActivityGroup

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
		status nvarchar(50)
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
		Activity_Score,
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

  	DECLARE @totalTimeSpent As Nvarchar(max) = 'sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time))'

    
    INSERT INTO #tblActityGroup
		SELECT ma.User_Id, mam.Activity_Id,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId') as groupId,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as languageCode,
		CASE 
			WHEN lac.User_Id IS NOT NULL
				THEN 
				'Completed'
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL
				THEN 'In-Progress'
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL
				THEN 'Not Started' 
			end as status
		from Module_Audiences ma
		JOIN Module_Activities_Mapping mam on ma.Module_ID = mam.Module_ID
		LEFT JOIN Learner_Activity_Completion lac on mam.Activity_ID = lac.Activity_Id and ma.User_Id = lac.User_Id
		LEFT JOIN Learner_Activity_Analytics laa on mam.Activity_ID = laa.Activity_Id and ma.User_Id = laa.User_Id
		AND lac.User_Id IS NULL
		WHERE ma.Module_ID = @moduleId
		order by ma.User_Id

	INSERT INTO #tblFilterActivityGroup
		SELECT User_Id,groupId,
		CASE 
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
				THEN 'Completed'
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
				THEN 'In-Progress'
			ELSE 'Not started'
			END 
		as activityStatus,
		CASE
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
				THEN (select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
				THEN (select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
			ELSE (select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Not started')
			END 
		AS Activity_Id,
		CASE 
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
				THEN (select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
				THEN (select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
			ELSE (select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Not started')
			END 
		AS languageCode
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
        CONCAT(First_Name,'' '',Last_Name) as [userFullName],
        User_Name as [userName],
        Users.User_Id as [userId],
        Activity_Name as [activityName],
        Activity_Type_ID as [activityType],
        activityStatus as [status],
        Module_Activities_Mapping.Activity_Id,
        (
            select MIN(Start_Time)
            from Learner_Activity_Analytics 
            where Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Analytics.User_Id = Users.User_Id 
        ) as [startedon],
        Learner_Activity_Completion.Completed_On as [completedon],
        Learner_Activity_Completion.Is_Complete as [iscomplete],
        cast(Estimated_Duration / 60.0 as decimal(18,2)) as [activityDuration],
        (select cast(
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' != '''' and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        ) / 60.0
                    )
            when ' + @totalTimeSpent + ' != ''''
                then dbo.MinOfTwo(
                    ' + @totalTimeSpent + ', 
                    (2 * Estimated_Duration)
                ) / 60.0
            else
                null
            end
            as decimal(18,2)) from Learner_Activity_Analytics
            WHERE Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
            AND  Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id)  
        as timeSpent,
        JSON_VALUE(Mapping_Meta_Data,''$.contentLanguage'') as languageCode,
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
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max))+ ' order by [UserFullName], [activityName]'

    EXEC(@Query)

END
Go

---- End of Script 2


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
			END
	END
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
		status nvarchar(50)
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
		Activity_Score,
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

  	DECLARE @totalTimeSpent As Nvarchar(max) = 'sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time))'

    
    INSERT INTO #tblActityGroup
		SELECT ma.User_Id, mam.Activity_Id,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId') as groupId,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as languageCode,
		CASE 
			WHEN lac.User_Id IS NOT NULL
				THEN 
				'Completed'
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL
				THEN 'In-Progress'
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL
				THEN 'Not Started' 
			end as status
		from Module_Audiences ma
		JOIN Module_Activities_Mapping mam on ma.Module_ID = mam.Module_ID
		LEFT JOIN Learner_Activity_Completion lac on mam.Activity_ID = lac.Activity_Id and ma.User_Id = lac.User_Id
		LEFT JOIN Learner_Activity_Analytics laa on mam.Activity_ID = laa.Activity_Id and ma.User_Id = laa.User_Id
		AND lac.User_Id IS NULL
		WHERE ma.Module_ID = @moduleId
		order by ma.User_Id

	INSERT INTO #tblFilterActivityGroup
		SELECT User_Id,groupId,
		CASE 
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
				THEN 'Completed'
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
				THEN 'In-Progress'
			ELSE 'Not started'
			END 
		as activityStatus,
		CASE
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
				THEN (select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
				THEN (select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
			ELSE (select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Not started')
			END 
		AS Activity_Id,
		CASE 
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
				THEN (select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Completed')
			WHEN exists(select 1 from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
				THEN (select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'In-Progress')
			ELSE (select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId and status = 'Not started')
			END 
		AS languageCode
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
        CONCAT(First_Name,'' '',Last_Name) as [userFullName],
        User_Name as [userName],
        Users.User_Id as [userId],
        Activity_Name as [activityName],
        Activity_Type_ID as [activityType],
        activityStatus as [status],
        Module_Activities_Mapping.Activity_Id,
        (
            select MIN(Start_Time)
            from Learner_Activity_Analytics 
            where Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Analytics.User_Id = Users.User_Id 
        ) as [startedon],
        Learner_Activity_Completion.Completed_On as [completedon],
        Learner_Activity_Completion.Is_Complete as [iscomplete],
        cast(Estimated_Duration / 60.0 as decimal(18,2)) as [activityDuration],
        (select cast(
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' != '''' and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        ) / 60.0
                    )
            when ' + @totalTimeSpent + ' != ''''
                then dbo.MinOfTwo(
                    ' + @totalTimeSpent + ', 
                    (2 * Estimated_Duration)
                ) / 60.0
            else
                null
            end
            as decimal(18,2)) from Learner_Activity_Analytics
            WHERE Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
            AND  Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id)  
        as timeSpent,
        JSON_VALUE(Mapping_Meta_Data,''$.contentLanguage'') as languageCode,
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
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max))+ ' order by [UserFullName], [activityName]'

    EXEC(@Query)

END
Go

---- End of Script 4


IF COL_LENGTH('User_Defined_Fields_Skills_Mapping', 'Mapping_Name')  IS NULL
BEGIN
	ALTER TABLE User_Defined_Fields_Skills_Mapping
		ADD Mapping_Name  NVARCHAR(200) NULL DEFAULT ''
END
GO

IF COL_LENGTH('User_Defined_Fields_Skills_Mapping_DELETED', 'Mapping_Name')  IS NULL
BEGIN
	ALTER TABLE User_Defined_Fields_Skills_Mapping_DELETED
		ADD Mapping_Name  NVARCHAR(200) NULL DEFAULT ''
END
GO

IF COL_LENGTH('User_Defined_Fields_Skills_Mapping', 'Is_System_Generated')  IS NULL
BEGIN
	ALTER TABLE User_Defined_Fields_Skills_Mapping
		ADD Is_System_Generated  BIT DEFAULT 0
END
GO

IF COL_LENGTH('User_Defined_Fields_Skills_Mapping_DELETED', 'Is_System_Generated') IS NULL
BEGIN
	ALTER TABLE User_Defined_Fields_Skills_Mapping_DELETED
		ADD Is_System_Generated  BIT DEFAULT 0
END
GO
---- End of Script 5


WITH
    cte
    AS
    (
        SELECT Mapping_Id,
            ROW_NUMBER() OVER (ORDER BY [Mapping_Id] ASC) AS id
        FROM User_Defined_Fields_Skills_Mapping
    )
UPDATE User_Defined_Fields_Skills_Mapping SET Mapping_Name = 'Mapping ' + CAST(id AS NVARCHAR(10))
FROM User_Defined_Fields_Skills_Mapping
    INNER JOIN cte ON User_Defined_Fields_Skills_Mapping.Mapping_Id = cte.Mapping_Id
WHERE User_Defined_Fields_Skills_Mapping.Mapping_Name = '' OR User_Defined_Fields_Skills_Mapping.Mapping_Name IS NULL
GO
---- End of Script 6


UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.toShowNewDefaultSkillMapping', CAST(0 AS BIT)) 
WHERE Setting_Id = 33
GO
---- End of Script 7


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
@programs NVARCHAR(MAX) = null,
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0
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
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn  
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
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
---- End of Script 8



/****** Object:  Table [dbo].[Journals]    Script Date: 11/15/2021 12:11:48 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journals', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journals](
	[Journal_Id] [int] IDENTITY(1,1) NOT NULL,
	[Journal_Name] [nvarchar](max) NOT NULL,
	[Journal_Description] [nvarchar](max) NULL,
	[Journal_Type] [int] NOT NULL,
	[Journal_Category] [int] NOT NULL,
	[Journal_Meta_Data] [nvarchar](max) NULL,
	[Created_On] [datetime] NULL,
	[Updated_On] [datetime] NULL,
 CONSTRAINT [PK_Journals] PRIMARY KEY CLUSTERED 
(
	[Journal_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

END

GO
---- End of Script 9


/****** Object:  Table [dbo].[Journal_Questions]    Script Date: 11/15/2021 12:12:18 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journal_Questions', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journal_Questions](
	[Question_Id] [int] IDENTITY(1,1) NOT NULL,
	[Journal_Category] [int] NOT NULL,
	[Question] [nvarchar](max) NULL,
	[Is_Deleted] [bit] NOT NULL,
	[Skill_Id] [int] NULL,
 CONSTRAINT [PK_Journal_Questions] PRIMARY KEY CLUSTERED 
(
	[Question_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

END

GO
---- End of Script 10


/****** Object:  Table [dbo].[Journal_Responses]    Script Date: 11/15/2021 12:12:34 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journal_Responses', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journal_Responses](
	[Question_Id] [int] NOT NULL,
	[Journal_Id] [int] NOT NULL,
	[Response] [nvarchar](max) NULL,
	[Responded_On] [datetime] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Journal_Response_Id] [int] IDENTITY(1,1) NOT NULL,
 CONSTRAINT [PK_Journal_Responses] PRIMARY KEY CLUSTERED 
(
	[Journal_Response_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

ALTER TABLE [dbo].[Journal_Responses]  WITH CHECK ADD  CONSTRAINT [FK_Journal_Responses_Journal_Questions] FOREIGN KEY([Question_Id])
REFERENCES [dbo].[Journal_Questions] ([Question_Id])

ALTER TABLE [dbo].[Journal_Responses] CHECK CONSTRAINT [FK_Journal_Responses_Journal_Questions]

END

GO
---- End of Script 11


/****** Object:  Table [dbo].[Journal_Edit_History]    Script Date: 11/15/2021 12:13:00 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journal_Edit_History', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journal_Edit_History](
	[Log_Id] [int] IDENTITY(1,1) NOT NULL,
	[Journal_Response_Id] [int] NOT NULL,
	[Response] [nvarchar](max) NULL,
	[Edited_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Journal_Edit_History] PRIMARY KEY CLUSTERED 
(
	[Log_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

ALTER TABLE [dbo].[Journal_Edit_History]  WITH CHECK ADD  CONSTRAINT [FK_Journal_Edit_History_Journal_Responses] FOREIGN KEY([Journal_Response_Id])
REFERENCES [dbo].[Journal_Responses] ([Journal_Response_Id])


ALTER TABLE [dbo].[Journal_Edit_History] CHECK CONSTRAINT [FK_Journal_Edit_History_Journal_Responses]

END

GO
---- End of Script 12

IF NOT EXISTS (
select [isNumeric],otpLength,otpExpirySecs,emailOtp from Application_Settings 
		CROSS APPLY 
		(
			select [isNumeric],otpLength,otpExpirySecs,emailOtp
			from OPENJSON(Setting_Value,'$.smsProviderConfiguration.otpConfig')
			WITH 
			(
				[isNumeric] bit '$.isNumeric',
				otpLength int '$.otpLength',
				otpExpirySecs int '$.otpExpirySecs',
				emailOtp bit '$.emailOtp'
			)
		)temp
		where Setting_Id = 42
)
BEGIN

DECLARE @otpCofig NVARCHAR(max) = N'{"isNumeric":true,"otpLength":6,"otpExpirySecs":120,"emailOtp":false}';

Update Application_Settings
set 
Setting_Value = JSON_MODIFY(Setting_Value,'$.smsProviderConfiguration.otpConfig',JSON_QUERY(@otpCofig))
where Setting_Id = 42
END
Go
---- End of Script 13


CREATE OR ALTER         PROCEDURE [dbo].[GetDetailedQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@searchText NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@identityResultType INT = 0,
    @assessmentResultType INT = 0
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblFilterQuizUserIds
--DROP TABLE IF EXISTS #tblIltBatchDetails

CREATE TABLE #tblQuizIds
(
	quizId int
);
if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

DECLARE @isIltQuizActivity AS INT


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);


CREATE TABLE #tblFilterQuizUserIds
(
	quizId INT,
	userId INT
);

CREATE TABLE #tblIltBatchDetails
(
	UserId int,
	batchName nvarchar(30),
	instructorName nvarchar(max)
);

IF EXISTS(select Mapping_Type from #tblQuizIds qid	join Module_Activities_Mapping mam on mam.Activity_ID = qid.quizId and Mapping_Type in (1,2,3))
	BEGIN
		SET @isIltQuizActivity = 1
		insert into #tblIltBatchDetails
			select cmu.User_Id,Batch_Name,
			STRING_AGG(u.First_Name +' '+ u.Last_Name,', ') as instructorName
			from #tblQuizIds qid
			join Module_Activities_Mapping mam on mam.Activity_ID = qid.quizId
			join Module_Batches mb on mb.Module_Id = mam.Module_ID
			join Classroom_Module_Users cmu on cmu.Batch_Id = mb.Batch_Id
			join Module_Batch_Instructors mbi on mbi.Module_Id = mb.Module_Id and mbi.Batch_Id = mb.Batch_Id
			join Users u on u.User_Id = mbi.Instructor_User_Id
			group by cmu.User_Id,mb.Batch_Id,Batch_Name
	END


INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
	 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
END

if @isUDFFilterToBeApplied = 1 and (@udfFilterJson is not null or @searchText is not null)
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson, null, null, null, null, @adminUserId, null, null, null, null, null, null, null, null, @searchText, null
SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'
SET @totalUserCount = (select COUNT(Participant_User_Id) from Quiz_Participants 
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2)
END

DECLARE @IdentityResultRange AS NVARCHAR(MAX) = ''
DECLARE @AssessmentResultRange AS NVARCHAR(MAX) = ''

IF (@identityResultType = 1)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score >= 0.7 '
	END
ELSE IF (@identityResultType = 2)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 '
	END
ELSE IF (@identityResultType = 3)
	BEGIN
		SET @IdentityResultRange =
				' WHERE qp.Identity_Result_Score < 0.5 '
	END

IF (@assessmentResultType = 1)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) '
	END
ELSE IF (@assessmentResultType = 2)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) '
	END
ELSE IF (@assessmentResultType = 3)
	BEGIN
		SET @AssessmentResultRange =
				' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) '
	END

IF (@identityResultType != 0 and @assessmentResultType !=0)
BEGIN
	SET @Query = 'insert into #tblFilterQuizUserIds
		select Quiz_ID, Participant_User_Id from Quiz_Participants as qp
		join #tblQuizIds on #tblQuizIds.quizId = qp.Quiz_id
		join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id'
		+ @IdentityResultRange + @AssessmentResultRange
		EXEC(@Query)
END
SET @Query =
N'
insert into #tblUserDetails
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status
from Users
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants 
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
)'+@FilterQuery+'
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''
EXEC(@Query)

SET @Query = 
N'
select 
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qp.Identity_Result_Score as identityResultScore,
qp.Identity_Result as identityResult,
u.First_Name + u.Last_Name as identityFullName,
qp.Identity_Updated_On as identityUpdatedOn,
qp.Modified_Result as modifiedResult,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
CASE WHEN qsv.AttemptNumber = 0
THEN
(
select top 1 Number from 
Numbers_View
left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
JOIN #tblAllowedUserIds on Participant_User_Id = #tblAllowedUserIds.userId
where Attempt_Number is null 
) ELSE
qsv.AttemptNumber
END as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
+ IIF(ISNULL(@isIltQuizActivity,0) = 0,
   '', 'instructorName, batchName,')
+ @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_Attempts_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join 
(
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants
	' +IIF(@identityResultType != 0 and @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants.Participant_User_Id', '')+ '
	UNION
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants_Past_Attempts
	' +IIF(@identityResultType != 0 and @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants_Past_Attempts.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants_Past_Attempts.Participant_User_Id', '')+ '
) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
'+ IIF(ISNULL(@isIltQuizActivity,0) = 0,'','join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') +'
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
where qp.Participant_Status = 2 
order by us.user_name,attemptCount
'
EXEC(@Query)
END

GO
---- End of Script 14


CREATE OR ALTER       PROCEDURE [dbo].[GetQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@searchText NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds
    --DROP TABLE IF EXISTS #tblAllowedUserIds
	--DROP TABLE IF EXISTS #tblIltBatchDetails

CREATE TABLE #tblQuizIds
(
	quizId int
);

    CREATE TABLE #tblIltBatchDetails
	(
		UserId int,
		batchName nvarchar(30),
		instructorName nvarchar(max)
	);

if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

    DECLARE @isIltQuizActivity AS INT


    IF EXISTS(select Mapping_Type from #tblQuizIds qid	join Module_Activities_Mapping mam on mam.Activity_ID = qid.quizId and Mapping_Type in (1,2,3))
		BEGIN
			SET @isIltQuizActivity = 1
			insert into #tblIltBatchDetails
				select cmu.User_Id,Batch_Name,
				STRING_AGG(u.First_Name +' '+ u.Last_Name,', ') as instructorName
				from #tblQuizIds qid
				join Module_Activities_Mapping mam on mam.Activity_ID = qid.quizId
				join Module_Batches mb on mb.Module_Id = mam.Module_ID
				join Classroom_Module_Users cmu on cmu.Batch_Id = mb.Batch_Id
				join Module_Batch_Instructors mbi on mbi.Module_Id = mb.Module_Id and mbi.Batch_Id = mb.Batch_Id
				join Users u on u.User_Id = mbi.Instructor_User_Id
				group by cmu.User_Id,mb.Batch_Id,Batch_Name
		END

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)




CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
	 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
END


    if (@isUDFFilterToBeApplied = 1 and @udfFilterJson is not null) or @searchText is not null
        BEGIN
            CREATE TABLE #tblFilteredUserIds
            (
                User_Id INT
            )
            insert into #tblFilteredUserIds
                exec FilterUserIds @udfFilterJson, null, null, null, null, @adminUserId, null, null, null, null, null,
                     null, null, null, @searchText, null

SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'


SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
 JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
 JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
where  Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
where Participant_Status = 2)
END

SET @Query =
N'
insert into #tblUserDetails
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status
from Users
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2
)'+@FilterQuery+'
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''

EXEC(@Query)

SET @Query = 
N'
select 
qsv.ActivityId as quizId,
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
(
select count(1)+1 from Quiz_Participants_Past_Attempts
JOIN #tblQuizIds on Quiz_Participants_Past_Attempts.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_User_Id = us.user_id
) as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
                + IIF(ISNULL(@isIltQuizActivity,0) = 0,
                    '', 'instructorName, batchName,')
+  @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
'+ IIF(ISNULL(@isIltQuizActivity,0) = 0,'','join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') +'
where qp.Participant_Status = 2 
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)
END
GO
---- End of Script 15


CREATE OR ALTER PROCEDURE [dbo].[GetSkillsForUserAndProgram]
    @userId INT,
    @programId INT,
    @programCategoryId INT = NULL
AS
BEGIN

    CREATE TABLE #tblExplorableModuleIds (Skill_Id INT NULL DEFAULT 0, Module_Id INT NOT NULL);
    INSERT INTO #tblExplorableModuleIds (Module_Id)
    EXEC [AssessModuleAccessibilityForLearners] null, @userId,@programId;

    UPDATE #tblExplorableModuleIds  
 SET    #tblExplorableModuleIds.Skill_Id = Modules.Skill_ID  
 FROM   #tblExplorableModuleIds
        INNER JOIN Modules ON #tblExplorableModuleIds.Module_Id = Modules.Module_ID;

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
        (SELECT COUNT(Module_Id) FROM #tblExplorableModuleIds Where Skill_Id = Skill_Users_Mapping.Skill_Id) as explorableModulesCount
    from Skill_Users_Mapping
        inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
        inner join Programs on Skills.Program_Id = Programs.Program_Id
        left join Program_Categories on Program_Categories.Category_Id = Programs.Program_Category_Id
    where User_Id = @userId
        and User_Context_Id = 2
        and Programs.Program_Id = ISNULL(@programId,Programs.Program_Id)
        and ( @programCategoryId IS NULL or Program_Categories.Category_Id = @programCategoryId )
        
END 
GO
---- End of Script 16


/****** Object:  Table [dbo].[Journal_Edit_History]    Script Date: 11/15/2021 12:13:00 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journal_Edit_History', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journal_Edit_History](
	[Log_Id] [int] IDENTITY(1,1) NOT NULL,
	[Journal_Response_Id] [int] NOT NULL,
	[Response] [nvarchar](max) NULL,
	[Edited_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Journal_Edit_History] PRIMARY KEY CLUSTERED 
(
	[Log_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

ALTER TABLE [dbo].[Journal_Edit_History]  WITH CHECK ADD  CONSTRAINT [FK_Journal_Edit_History_Journal_Responses] FOREIGN KEY([Journal_Response_Id])
REFERENCES [dbo].[Journal_Responses] ([Journal_Response_Id])


ALTER TABLE [dbo].[Journal_Edit_History] CHECK CONSTRAINT [FK_Journal_Edit_History_Journal_Responses]

END

GO
---- End of Script 17


/****** Object:  Table [dbo].[Journal_Questions]    Script Date: 11/15/2021 12:12:18 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journal_Questions', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journal_Questions](
	[Question_Id] [int] IDENTITY(1,1) NOT NULL,
	[Journal_Category] [int] NOT NULL,
	[Question] [nvarchar](max) NULL,
	[Is_Deleted] [bit] NOT NULL,
	[Skill_Id] [int] NULL,
 CONSTRAINT [PK_Journal_Questions] PRIMARY KEY CLUSTERED 
(
	[Question_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

END

GO
---- End of Script 18


/****** Object:  Table [dbo].[Journal_Responses]    Script Date: 11/15/2021 12:12:34 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journal_Responses', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journal_Responses](
	[Question_Id] [int] NOT NULL,
	[Journal_Id] [int] NOT NULL,
	[Response] [nvarchar](max) NULL,
	[Responded_On] [datetime] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Journal_Response_Id] [int] IDENTITY(1,1) NOT NULL,
 CONSTRAINT [PK_Journal_Responses] PRIMARY KEY CLUSTERED 
(
	[Journal_Response_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

ALTER TABLE [dbo].[Journal_Responses]  WITH CHECK ADD  CONSTRAINT [FK_Journal_Responses_Journal_Questions] FOREIGN KEY([Question_Id])
REFERENCES [dbo].[Journal_Questions] ([Question_Id])

ALTER TABLE [dbo].[Journal_Responses] CHECK CONSTRAINT [FK_Journal_Responses_Journal_Questions]

END

GO
---- End of Script 19


/****** Object:  Table [dbo].[Journals]    Script Date: 11/15/2021 12:11:48 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journals', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journals](
	[Journal_Id] [int] IDENTITY(1,1) NOT NULL,
	[Journal_Name] [nvarchar](max) NOT NULL,
	[Journal_Description] [nvarchar](max) NULL,
	[Journal_Type] [int] NOT NULL,
	[Journal_Category] [int] NOT NULL,
	[Journal_Meta_Data] [nvarchar](max) NULL,
	[Created_On] [datetime] NULL,
	[Updated_On] [datetime] NULL,
 CONSTRAINT [PK_Journals] PRIMARY KEY CLUSTERED 
(
	[Journal_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

END

GO
---- End of Script 20
