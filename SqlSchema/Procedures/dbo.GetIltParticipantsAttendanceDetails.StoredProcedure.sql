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
    DECLARE @clientTimeZoneSetting INT = 13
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

    CREATE TABLE #iltBuzzDetails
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
                                    FROM Application_Settings
                                    WHERE Setting_Id = @securitySettingId);

    SET @timeZone = (select Setting_Value from Application_Settings where Setting_Id = @clientTimeZoneSetting)
    SET @isStrictSchedule = (select JSON_VALUE(Setting_Value, '$.clientDefaults.isStrictSchedule') FROM Application_Settings WHERE setting_ID = @systemConfig)

    DECLARE @sessionFilterQuery AS NVARCHAR(max);
    DECLARE @batchFilterQuery AS NVARCHAR(max);

    DECLARE @filter NVARCHAR(MAX) = (CASE WHEN @filterValue = @unMarked THEN @unMarked ELSE @marked END);
    DECLARE @ComparisonSymbol NVARCHAR(MAX) = (CASE WHEN @filterValue = @unMarked THEN '=' ELSE ' <= ' END);

    -- Updated session filter query to use normalized tables
    SET @sessionFilterQuery = ' AND (EXISTS (
                                 SELECT 1 
                                 FROM Module_Session_Participation_Log mspl 
                                 WHERE mspl.Module_Id = iltp.module_Id 
                                 AND mspl.User_Id = iltp.user_Id 
                                 AND mspl.Batch_Id = iltp.batch_Id
                                 AND mspl.Session_Id = ' + CAST(@sessionId AS NVARCHAR(MAX)) + '
                                 AND mspl.Attendance ' + @ComparisonSymbol + @filter + '
                                ) OR (mpl.Attendance ' + @ComparisonSymbol + @filter + ' AND 
                                     NOT EXISTS (
                                         SELECT 1 FROM Module_Session_Participation_Log mspl2
                                         WHERE mspl2.Module_Id = iltp.module_Id 
                                         AND mspl2.User_Id = iltp.user_Id 
                                         AND mspl2.Batch_Id = iltp.batch_Id
                                         AND mspl2.Session_Id = ' + CAST(@sessionId AS NVARCHAR(MAX)) + '
                                     )))';

    SET @batchFilterQuery = ' AND mpl.Attendance ' + @ComparisonSymbol + @filter + '';

    INSERT INTO #allowedUserIds
    SELECT User_Id FROM GetAllowedUserIdsForAdminAccess(@userId)

    SET @allowedUserIdsForAdminAccessCount = (SELECT TOP 1 1 FROM #allowedUserIds)

    SET @Query = N'INSERT INTO #iltParticipants
                SELECT u.user_Id as userId,
                    mam.Batch_Id as batchId,
                    ma.Module_Id,
                    m.module_Name as moduleName,
                    m.module_Description as moduleDescription,
                    ISNULL(MAX(ea.evaluation_status), 0) as isSurveyTaken
                FROM Module_Audiences ma
                INNER JOIN Module_Audience_Metadata mam ON ma.Module_Id = mam.Module_Id AND ma.User_Id = mam.User_Id
                INNER JOIN USERS u on u.user_id = ma.user_id
                INNER JOIN Modules m on m.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
                INNER JOIN module_batches mb on mb.batch_Id = mam.Batch_Id and mb.Batch_Status <> 1 and mb.module_ID = ' + cast(@moduleId as nvarchar(max))
                + IIF(@allowedUserIdsForAdminAccessCount = 1, ' INNER JOIN #allowedUserIds au ON au.user_Id = u.user_Id', '') + '
                LEFT JOIN Evaluations e ON e.Evaluation_Entity_Id = ' + cast(@moduleId as nvarchar(max)) + ' and Evaluation_Type = 1
                LEFT JOIN Evaluation_Runs er ON er.evaluation_run_entity_Id = mam.Batch_Id and e.Evaluation_Id = er.Evaluation_Id
                LEFT JOIN Evaluation_Audiences ea ON ea.evaluation_Id = er.evaluation_Id AND ea.evaluation_run_Id = er.evaluation_run_Id AND ea.Evaluatee_User_Id = ma.user_Id
                WHERE ma.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
                AND ISJSON(mb.Batch_metaData) = 1
                AND CAST(ISNULL(JSON_VALUE(mb.Batch_metaData, ''$.isNominationBatch''), 0) AS BIT) = 0
                AND mam.Participant_Mode = 1
                AND (mam.Batch_Id = ' + cast(@batchId as nvarchar(max)) + '
                OR ' + cast(@batchId as nvarchar(max)) + ' = 0)
                GROUP BY u.user_Id, mam.Batch_Id, ma.Module_Id, m.Module_Name, m.Module_Description, ' + CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + '
                ORDER BY ' + CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' + CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10));

    IF @filterValue IS NULL
    BEGIN
        SET @Query = @Query + '
                    OFFSET ' + CAST(ISNULL(@offset, 0) as nvarchar(10)) + ' ROWS
                     FETCH NEXT ' + CAST(ISNULL(@fetchCount, '2000000000') as nvarchar(20)) + ' ROWS ONLY'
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
            LEFT JOIN Learner_Activity_Completion lac ON lac.user_id = iltp.user_Id AND mam.activity_Id = lac.activity_Id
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

    -- Updated to use normalized tables for participation logs
    INSERT INTO #iltParticipantLogs
    SELECT iltp.user_ID, iltp.batch_Id,
        (SELECT
            mam.Enrollment_Type as enrollmentType,
            mam.Participant_Mode as participantMode,
            mam.Batch_Id as batchId,
            NULL as viewSource -- Not available in Module_Audience_Metadata table 
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
        ) AS metaInfo,
        (SELECT
            mpl.Batch_Id as batchId,
            mpl.Attendance as attendance,
            mpl.Comments as comments,
           JSON_QUERY(COALESCE((
                SELECT 
                    mspl.Session_Id as sessionId,
                    mpl.Join_Url as joinUrl,
                    mspl.Attendance as attendance,
                    mspl.Comments as comments,
                    JSON_QUERY('[]') as sessionParticipationLog,
                    ISNULL(mspl.Is_By_QR_Code, 0) as isByQrCode,
                    mspl.Scanned_On as scannedOn
                FROM Module_Session_Participation_Log mspl 
                WHERE mspl.Module_Id = iltp.module_Id 
                  AND mspl.User_Id = iltp.user_Id 
                  AND mspl.Batch_Id = iltp.batch_Id
                FOR JSON PATH, INCLUDE_NULL_VALUES
            ), '[]')) as sessionParticipationLog,
            ISNULL(mpl.Is_By_QR_Code, 0) as isByQrCode,
            mpl.Scanned_On as scannedOn
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
        ) AS participationLog,
        null, null
    FROM #iltParticipants iltp
    LEFT JOIN Module_Audience_Metadata mam ON iltp.user_Id = mam.User_Id AND iltp.module_Id = mam.Module_Id AND iltp.batch_Id = mam.Batch_Id
    LEFT JOIN Module_Participation_Log mpl ON iltp.user_Id = mpl.User_Id AND iltp.module_Id = mpl.Module_Id AND iltp.batch_Id = mpl.Batch_Id

    IF @isReport = 0
    BEGIN
        IF @offset = 0
        BEGIN
            SET @Query = N'SET @totalCount = (
                        SELECT count(1)
                        FROM Module_Audiences ma
                        INNER JOIN Module_Audience_Metadata mam ON ma.Module_Id = mam.Module_Id AND ma.User_Id = mam.User_Id
                        INNER JOIN USERS u on u.user_id = ma.user_id '
                        + IIF(@filterValue >= 0, ' JOIN #iltParticipants iltp ON ma.user_Id = iltp.user_Id and ma.module_Id = iltp.module_Id
                        LEFT JOIN Module_Participation_Log mpl ON iltp.user_Id = mpl.User_Id and mpl.Module_Id = iltp.module_Id and mpl.Batch_Id = iltp.batch_Id', '') +
                         + IIF(@allowedUserIdsForAdminAccessCount = 1, ' INNER JOIN #allowedUserIds au ON au.user_Id = u.user_Id', '') + '
                        WHERE ma.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
                        AND (mam.Batch_Id = ' + cast(@batchId as nvarchar(max)) + '
                        AND mam.Participant_Mode = 1
                        OR ' + cast(@batchId as nvarchar(max)) + ' = 0)'

            IF @filterValue IS NOT NULL
            BEGIN
                IF @sessionId > 0
                BEGIN
                    SET @Query = @Query + @sessionFilterQuery;
                END
                ELSE
                BEGIN
                    SET @Query = @Query + @batchFilterQuery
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
            LEFT JOIN Module_Participation_Log mpl ON iltp.user_Id = mpl.User_Id and mpl.Module_Id = iltp.module_Id and mpl.Batch_Id = iltp.batch_Id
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
                SET @Query = @Query + @batchFilterQuery
            END
        END

        SET @Query = @Query + ' ORDER BY ' + CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' + CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10));

        IF @filterValue IS NOT NULL
            SET @Query = @Query + ' OFFSET ' + CAST(ISNULL(@offset, 0) as nvarchar(10)) + ' ROWS
                         FETCH NEXT ' + CAST(ISNULL(@fetchCount, '2000000000') as nvarchar(20)) + ' ROWS ONLY'

        EXEC(@Query)
    END
    ELSE
    BEGIN

        SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','')
                 + columnName
        FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  REPLACE(Field_Name,' ','_') + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

        SELECT @ModuleAttributeColumns   =  COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
                                                FROM
                                                    (SELECT DISTINCT mad.Attribute_Name
                                                     FROM Module_Attribute_Definitions AS mad
                                                      JOIN Module_Attribute_Values AS mav
                                                      ON mad.Attribute_Id = mav.Attribute_Id
                                                     WHERE mav.Module_Id = @moduleId
                                                    ) AS mod_attributes

        IF @ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL
        BEGIN
            SELECT @TableAttributeColumns = ISNULL(@TableAttributeColumns + ', ','') + columnName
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
                mspl.Attendance as attendance,
                mspl.Comments as comments,
                mspl.Scanned_On as scannedOn
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
            ) as participationLog
        FROM #iltParticipants iltp
        JOIN Batch_Sessions bs on iltp.batch_Id = bs.batch_Id and iltp.module_Id = bs.module_Id
        LEFT JOIN Module_Session_Participation_Log mspl ON iltp.user_Id = mspl.User_Id 
            AND iltp.batch_Id = mspl.Batch_Id 
            AND bs.Module_SessionRecord_Id = mspl.Session_Id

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
                AND NOT EXISTS(SELECT 1 FROM Module_Session_Participation_Log mspl 
                              WHERE mspl.User_Id = iltpl.user_Id AND mspl.Batch_Id = iltpl.batch_Id)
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
                WHEN mpl.Attendance = 0 AND ' + cast(ISNULL(@isSessionAvailable, 0) as nvarchar(10)) + ' = 1
                    THEN cast(dbo.GetCumulativeTimeSpentForClassroom(iltp.module_Id, iltp.batch_Id, iltp.user_Id,''' + @timeZone+''', ' +CAST(@fullDayHours as nvarchar(10))+',iltpl.session_start, iltpl.session_end,1,1) as nvarchar(10))
                WHEN mpl.Attendance = 0
                    THEN cast(dbo.GetCumulativeTimeSpentForClassroom(iltp.module_Id, iltp.batch_Id, iltp.user_Id,''' + @timeZone+''', ' +CAST(@fullDayHours as nvarchar(10))+',bd.start_Date, bd.end_date,1,1) as nvarchar(10))
                ELSE ''-'' END AS [Time Spent (mins)],
            CASE WHEN mpl.Attendance = 0 THEN ''Present''
                 WHEN mpl.Attendance = 1 THEN ''Absent''
                 ELSE ''Unmarked''
             END AS [Attendance],
            mpl.Comments AS [Comments],
            mpl.Scanned_On AS [QR Code Scanned On],'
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
             LEFT JOIN Module_Participation_Log mpl ON iltp.user_Id = mpl.User_Id AND mpl.Module_Id = iltp.module_Id AND mpl.Batch_Id = iltp.batch_Id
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