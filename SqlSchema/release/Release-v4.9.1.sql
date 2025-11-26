

/****** Object:  StoredProcedure [dbo].[GetUserDetailsForBulkImport]    Script Date: 24-07-2022 11:05:16 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForInput]
(
    @userIds NVARCHAR(MAX),
	@adminUserId INT,
	@excludedUserStatus NVARCHAR(100) = '[2]',
	@filteredUdf NVARCHAR(MAX) = null -- [1,2]
)
AS
BEGIN
	DECLARE @udfSummaryColumnWithAlias NVARCHAR(MAX);
	DECLARE @query NVARCHAR(MAX);
	DECLARE @allowedUserIdsForAdminAccessCount INT;
	
	CREATE TABLE #tblUserStatus
	(
	  userStatus int
	);
	INSERT INTO #tblUserStatus (userStatus) SELECT VALUE FROM OPENJSON(@excludedUserStatus)
    
	CREATE TABLE #tblUserDetails 
	(
	  userId INT
	);
	
	INSERT INTO #tblUserDetails 
		SELECT value from string_split(@userIds, ',')

	CREATE TABLE #tblUserList
	(
		user_Id INT
	);

	SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) FROM GetAllowedUserIdsForAdminAccess(@adminUserId));

	SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
	FROM (SELECT Field_Id, CASE WHEN Field_Type = 'String' THEN 'Field_Value_' 
	+ cast(Field_ID AS VARCHAR(10)) ELSE 'List_Item_Value_' + cast(Field_ID AS VARCHAR(10)) END 
	+ ' as [' + REPLACE(Field_Name,' ','_') + ']' 
	AS columnName 
	FROM Organisation_Meta_Data_Definitions omdd
	LEFT JOIN OPENJSON(@filteredUdf) u on u.value = omdd.Field_ID 
	WHERE (@filteredUdf is null OR u.value is not null)
	AND (ISJSON(@filteredUdf) = 1 OR @filteredUdf is null)) AS columnNames

	INSERT INTO #tblUserList
	SELECT DISTINCT u.user_Id
	FROM users u
	JOIN #tblUserDetails ON user_Id = #tblUserDetails.userId
	LEFT JOIN #tblUserStatus us ON u.User_Status = us.userStatus
	WHERE us.userStatus IS NULL AND CHARINDEX('2',User_Contexts) > 0
	AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))
		
	SET @query = N'SELECT #tblUserList.user_ID AS userId, Users.User_Name as userName, Users.Display_Name as userFullName, Users.Email as email, Users.User_Status as userStatus' + 
	+ iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '')
	+' from #tblUserList INNER JOIN Users ON Users.User_Id = #tblUserList.User_Id LEFT JOIN UDF_Summary on #tblUserList.user_ID = UDF_Summary.User_Id';

	EXEC(@query)
END
GO
---- End of Script 1


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetTargetProficiencyOfSkillsForUser]
    @userId INT,  
    @skillIdsJson NVARCHAR(MAX) = NULL,  
    @includeOnlyDefaultSkillMapping BIT = 0
AS  
BEGIN   

    DROP TABLE IF EXISTS #tblMappingIds;

    DECLARE @USER_CONTEXT__LEARNER INT = 2;

    SELECT 
        CAST(Mapping_Id AS NVARCHAR(MAX)) AS Mapping_ID
    INTO #tblMappingIds
    FROM Udfs_mapping_Field_Value_Associations AS UMFVA
    INNER JOIN user_meta_data AS UMD 
        ON UMD.Field_id = UMFVA.Field_Id AND 
            TRY_CAST(UMD.Field_Value as INT) IS NOT NULL AND 
            UMD.Field_Value = UMFVA.List_Item_Id AND 
            UMD.User_Id = @userId
    GROUP BY Mapping_Id
    HAVING (Count(DISTINCT UMFVA.Field_Id)) = 
            (SELECT Count(DISTINCT UMFVA1.Field_Id) FROM Udfs_mapping_Field_Value_Associations AS UMFVA1 WHERE UMFVA1.Mapping_Id = UMFVA.Mapping_Id)
    AND (STRING_AGG(CONCAT(CAST(UMFVA.Field_Id AS NVARCHAR(50)), ':', CAST(UMFVA.List_Item_Id AS NVARCHAR(50))), '#') WITHIN GROUP (ORDER BY UMFVA.Field_Id, UMFVA.List_Item_Id)) =
        (STRING_AGG(CONCAT(CAST(UMD.Field_Id AS NVARCHAR(50)), ':', CAST(UMD.Field_Value AS NVARCHAR(50))), '#') WITHIN GROUP (ORDER BY UMFVA.Field_Id, UMFVA.List_Item_Id))

    DECLARE @applySkillFilter BIT = (
        CASE 
            WHEN EXISTS (SELECT 1 FROM OPENJSON(ISNULL(@skillIdsJson, '[]')))
                THEN 1
            ELSE 0
        END
    );

    DECLARE @query NVARCHAR(MAX) = N'SELECT 
        Result.Skill_Id AS SkillId,
        Result.Mapping_Id AS MappingId,
        Result.Target_Competency_Level AS [TargetProficiencyLevel]
    FROM (
        SELECT 
            Skill_Id,
            Mapping_Id,
            Target_Competency_Level,
            Is_Default_Skill_Mapping,
            ROW_NUMBER() OVER (PARTITION BY Skill_ID ORDER BY Is_Default_Skill_Mapping ASC, Updated_On DESC) AS rankMo
        FROM (
            SELECT
                UMSA.Skill_Id,
                UMSA.Mapping_Id,
                IIF(SUM.IS_User_Self_Enrolled = 0, Target_Competency_Level, NULL) AS Target_Competency_Level,
                UMSA.Updated_On,
                1 AS Is_Default_Skill_Mapping
            FROM UDFS_Mapping_Skill_Associations AS UMSA
            INNER JOIN #tblMappingIds AS M 
                ON M.Mapping_ID = UMSA.Mapping_Id
            INNER JOIN Skill_Users_Mapping AS [SUM] 
                ON [SUM].Skill_Id = UMSA.Skill_Id AND 
                    [SUM].User_Id = @userId AND 
                    [SUM].User_Context_Id = @USER_CONTEXT__LEARNER
            '+ IIF(@applySkillFilter = 1, '
                INNER JOIN OPENJSON(@skillIdsJson) 
                WITH (
                    Skill_Id INT ''$''
                ) AS SI ON SI.Skill_Id = UMSA.Skill_Id
            ', '') +'

            '+ IIF(@includeOnlyDefaultSkillMapping = 0, '
                UNION ALL 

                SELECT 
                    [SUMM].Skill_Id,
                    NULL AS Mapping_Id,
                    Target_Proficiency_Level,
                    GETUTCDATE() AS Updated_On,
                    0 AS Is_Default_Skill_Mapping
                FROM Skill_Users_Mapping [SUMM]
                '+ IIF(@applySkillFilter = 1, '
                    INNER JOIN OPENJSON(@skillIdsJson)
                    WITH (
                        Skill_Id INT ''$''
                    ) AS SI ON SI.Skill_Id = [SUMM].Skill_Id
                ', '') +'
                WHERE 
                    User_Id = @userId AND 
                    User_Context_Id = @USER_CONTEXT__LEARNER AND 
                    ISNULL(Target_Proficiency_Level, 0) > 0
            ', '') +'
        ) AS Result
    ) AS Result
    WHERE Result.rankMo = 1';

    EXEC sp_executesql @query, N'
    @userId INT,
    @skillIdsJson NVARCHAR(MAX),
	@USER_CONTEXT__LEARNER INT', 
    @userId,
    @skillIdsJson,
	@USER_CONTEXT__LEARNER;

    DROP TABLE IF EXISTS #tblMappingIds;
END
GO
---- End of Script 2


CREATE OR ALTER PROCEDURE [dbo].[MapSkillToUsers]  
 @userIds NVARCHAR(max),  
 @skillId NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(200),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT,
 @metaData NVARCHAR(MAX) = NULL,
 @usersToTargetProficiencyLevelMap NVARCHAR(max) = NULL
AS  
BEGIN   
  
  CREATE TABLE #tblUserIds
  (
	User_Id INT
  );
  
  INSERT INTO #tblUserIds 
	SELECT CAST(value AS INT) FROM string_split(@userIds,',')
  
  CREATE TABLE #tblUserIdsToInsert
  (
	User_Id INT,
  Target_Proficiency_Level INT
  );

  INSERT INTO #tblUserIdsToInsert
	SELECT #tblUserIds.User_Id, UTTP.[value] from #tblUserIds
	LEFT JOIN Skill_Users_Mapping on #tblUserIds.User_Id = Skill_Users_Mapping.User_Id AND Skill_Users_Mapping.Skill_ID = @skillId AND Skill_Users_Mapping.User_Context_Id = @userContext
  LEFT JOIN OPENJSON(ISNULL(@usersToTargetProficiencyLevelMap, '{}')) UTTP ON UTTP.[Key] = #tblUserIds.User_Id
	WHERE Skill_Users_Mapping.User_Id IS NULL


  INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level,Meta_Data, Target_Proficiency_Level)
    Select @skillId,User_Id,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel,@metaData,Target_Proficiency_Level from #tblUserIdsToInsert
  IF(@userContext = 2) -- 2 - Learner
  BEGIN
		UPDATE Skills set Skill_Learners_Count = (Skill_Learners_Count + (Select count(*) from #tblUserIdsToInsert)),Updated_On = GETUTCDATE() WHERE Skill_ID = @skillId
  END

  Select User_Id from #tblUserIdsToInsert
END  

GO
---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentParticipantIdsForStatus]
	@assignmentId INT,
	@adminUserId INT,
	@participantStatus INT,
	@offset INT,
	@fetchCount INT
AS

BEGIN

--DROP TABLE IF EXISTS #tblAssignmentParticipantStatus
--DROP TABLE IF EXISTS #tblUserIdList
--DROP TABLE IF EXISTS #tblManagerEvaluators

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @moduleId INT 
SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
						WHERE Activity_ID = @assignmentId);

DECLARE @moduleAuthorId INT = (SELECT 
								TOP 1 Module_Author 
                               FROM Modules 
                               WHERE Module_ID = @moduleId);

DECLARE @isModuleAuthor BIT = CASE  WHEN @moduleAuthorId = @adminUserId THEN CAST (1 AS BIT)
									ELSE CAST(0 AS BIT)
							  END;


DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
							 FROM Assignments WHERE Assignment_Id  = @assignmentId 
							 AND ISJSON(Grading_Settings) = 1);
							
DECLARE @evaluatorType INT = (SELECT 
								JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType')
							  FROM Activities a
							  WHERE ISJSON(a.Activity_Meta_Information) = 1
							  AND a.Activity_Id = @assignmentId);


DECLARE @isAdditionalEvaluator BIT = CASE WHEN EXISTS(
	SELECT 1 FROM Assignment_participants 
	CROSS APPLY OPENJSON(Participant_Metadata)
	WITH (evaluatorId INT) e
	WHERE Assignment_Id = @assignmentId
	AND e.evaluatorId = @adminUserId
) THEN 1 ELSE 0 END


CREATE TABLE #tblManagerEvaluators
(
	evaluatorId INT,
	participantUserId INT
);

CREATE TABLE #tblAssignmentParticipantStatus
(
	assignmentId INT,
	ParticipantUserId INT,
	participantStatus INT
);

CREATE TABLE #tblUserIdList ( 
	UserId INT 
);

/*Get all assignment evaluators to check whether the current user is evaluator or not.
Hence to update the participant status*/

IF @isModuleAuthor = 0 AND @allowGrading = 1
BEGIN
	IF @evaluatorType > 0
		BEGIN
			INSERT INTO #tblManagerEvaluators
				SELECT 
					 e.evaluatorId,
					ap.Participant_User_Id
				FROM Assignment_Participants ap 
				CROSS APPLY OPENJSON(Participant_Metadata)
				WITH (evaluatorId INT) e
				WHERE
				ap.Assignment_Id = @assignmentId
				AND e.evaluatorId =  @adminUserId
		END
END

DECLARE @isEvaluator BIT = (SELECT CASE WHEN @isAdditionalEvaluator = 1 OR EXISTS (SELECT 1 FROM #tblManagerEvaluators WHERE evaluatorId = @adminUserId) THEN 1 ELSE 0 END);
/*Handling subadmin case*/
INSERT INTO #tblUserIdList  
	SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId
	and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  
  
	IF NOT EXISTS (SELECT 1 FROM #tblUserIdList)  
	BEGIN  
		INSERT INTO #tblUserIdList  
		SELECT User_Id FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
	END

IF (@isEvaluator = 1 AND @evaluatorType = 0) OR @isModuleAuthor = 1
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		Assignment_Id,
		Participant_User_Id,
		(CASE  WHEN Participant_Status = 1 THEN 1  
			   WHEN @allowGrading = 1 AND isEvaluated IS NOT  NULL AND Participant_Status > 1
					THEN 
						CASE WHEN isEvaluated = 1 
								THEN 4 
								ELSE 3 
						END -- 3 - Submitted and not graded, 4 - Submitted and graded
					ELSE  
						CASE WHEN Participant_Status = 4
								THEN 6 
								ELSE 5
						END -- 5 - Submitted and not viewed, 6 - Submitted and viewed
		END) AS participantStatus
	FROM Assignment_participants 
	OUTER APPLY OPENJSON(participant_metadata)
	WITH (
		evaluatorId INT,
		isEvaluated BIT
	)
	WHERE Assignment_Id=@assignmentId
	AND (evaluatorId = @adminUserId  OR evaluatorId IS NULL)
	AND ( @allowGrading = 0 
          OR (
            @allowGrading = 1 
            AND (
			Participant_Status = 1 
			OR
			(Participant_Status > 1 AND
              participant_metadata IS NOT NULL 
              AND ISJSON(participant_metadata) = 1) 
            )
        ))
END
ELSE IF @isEvaluator = 1 AND @evaluatorType > 0
BEGIN 
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		ap.Assignment_Id,
		ap.Participant_User_Id,
		(CASE  WHEN ap.Participant_Status = 1 THEN 1  -- 1 - Inprogress
			   WHEN ap.Participant_Status = 7 AND tme.evaluatorId = @adminUserId THEN 4  --4 - Submitted and graded
			   ELSE 3
		END) AS participantStatus
	FROM Assignment_participants ap
	LEFT JOIN #tblManagerEvaluators tme ON tme.participantUserId = ap.Participant_User_Id
	WHERE Assignment_Id=@assignmentId
END
ELSE
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT
		Assignment_Id,
		Participant_User_Id,
		CASE WHEN Participant_Status = 1 THEN 1 -- 1 - Inprogress
			 WHEN @allowGrading = 0 THEN 5 -- 5 - Submitted and not viewed
			 ELSE 3 -- 3 - Submitted and not graded
		END AS participantStatus 
	FROM Assignment_Participants
	WHERE Assignment_Id=@assignmentId
END

DECLARE @Query NVARCHAR(MAX) = N'SELECT
	ma.User_Id
FROM
Module_Audiences ma 
JOIN Users on ma.User_Id = Users.User_Id 
JOIN Module_activities_mapping mam ON mam.Module_Id=ma.Module_Id
LEFT JOIN #tblAssignmentParticipantStatus ap ON mam.Activity_Id=ap.assignmentId AND ma.user_Id=ap.ParticipantUserId
JOIN #tblUserIdList USER_IDS ON USER_IDS.UserId = ma.User_Id
WHERE mam.Activity_Id = '+ CAST(@assignmentId AS NVARCHAR(20)) +'
AND ISNULL(participantStatus,0) = '+ CAST(@participantStatus AS NVARCHAR(20)) +'
ORDER BY '+IIF( ISNULL(@ColumnEncrytpionEnabled,0) = 1,'Users.UPDATED_ON',' Users.Display_Name') +'
OFFSET '+ CAST(@offset AS NVARCHAR(20)) +' ROWS   
FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(20)) +' ROWS ONLY'

	EXEC(@Query)
END


GO
---- End of Script 4


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentSubmissionsCount]
	@assignmentId INT,
	@adminUserId INT
AS

BEGIN

-- DROP TABLE IF EXISTS #tblAssignmentParticipantStatus
-- DROP TABLE IF EXISTS #tblManagerEvaluators
-- DROP TABLE IF EXISTS #tblUserIds

DECLARE @moduleId INT = (SELECT 
							TOP 1 Module_Id 
						 FROM Module_Activities_Mapping
						 WHERE Activity_ID = @assignmentId);

DECLARE @moduleAuthorId INT = (SELECT 
								TOP 1 Module_Author 
                               FROM Modules 
                               WHERE Module_ID = @moduleId);

DECLARE @isModuleAuthor BIT = CASE  WHEN @moduleAuthorId = @adminUserId THEN CAST (1 AS BIT)
									ELSE CAST(0 AS BIT)
							  END;

DECLARE @evaluatorType INT = (SELECT 
								JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType')
							  FROM Activities a
							  WHERE ISJSON(a.Activity_Meta_Information) = 1
							  AND a.Activity_Id = @assignmentId);

DECLARE @attachmentCount INT = (SELECT COUNT(1) FROM Question_Collection qc
							    JOIN File_Attachments fa ON qc.Question_Id = fa.Attachment_Context_Id
								WHERE 
								Question_Context_Type = 2 
								and Attachment_Context_Type = 4 and qc.Question_Context_Id = @assignmentId);

DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
							 FROM Assignments WHERE Assignment_Id  = @assignmentId 
							 AND ISJSON(Grading_Settings) = 1);

DECLARE @isAdditionalEvaluator BIT = CASE WHEN EXISTS(
	SELECT 1 FROM Assignment_participants 
	CROSS APPLY OPENJSON(Participant_Metadata)
	WITH (evaluatorId INT) e
	WHERE Assignment_Id = @assignmentId
	AND e.evaluatorId = @adminUserId
) THEN 1 ELSE 0 END

CREATE TABLE #tblManagerEvaluators
(
	evaluatorId INT,
	participantUserId INT
);

CREATE TABLE #tblAssignmentParticipantStatus
(
	assignmentId INT,
	ParticipantUserId INT,
	participantStatus INT
);

CREATE TABLE #tblUserIds ( 
	UserId INT
);

/*Handling subadmin case*/
INSERT INTO #tblUserIds  
	SELECT 
		User_Id 
	FROM Module_Audiences 
	WHERE Module_ID = @moduleId
	AND User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  

IF NOT EXISTS (SELECT 1 FROM #tblUserIds)  
BEGIN  
	INSERT INTO #tblUserIds  
		SELECT 
			User_Id 
		FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
END

/*Get all assignment evaluators to check whether the current user is evaluator or not.
Hence to update the participant status*/

IF @isModuleAuthor = 0 AND @allowGrading = 1
BEGIN
	IF @evaluatorType > 0
		BEGIN
			INSERT INTO #tblManagerEvaluators
				SELECT 
					 e.evaluatorId,
					ap.Participant_User_Id
				FROM Assignment_Participants ap 
				CROSS APPLY OPENJSON(Participant_Metadata)
				WITH (evaluatorId INT) e
				WHERE
				ap.Assignment_Id = @assignmentId
				AND e.evaluatorId =  @adminUserId
		END
END

DECLARE @isEvaluator BIT = (SELECT CASE WHEN @isAdditionalEvaluator = 1 OR EXISTS (SELECT 1 FROM #tblManagerEvaluators WHERE evaluatorId = @adminUserId) THEN 1 ELSE 0 END);

IF (@isEvaluator = 1 AND @evaluatorType = 0) OR @isModuleAuthor = 1
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		Assignment_Id,
		Participant_User_Id,
		(CASE  WHEN Participant_Status = 1 THEN 1  
			   WHEN @allowGrading = 1 AND isEvaluated IS NOT  NULL AND Participant_Status > 1
					THEN 
						CASE WHEN isEvaluated = 1 
								THEN 4 
								ELSE 3 
						END -- 3 - Submitted and not graded, 4 - Submitted and graded
					ELSE  
						CASE WHEN Participant_Status = 4
								THEN 6 
								ELSE 5
						END -- 5 - Submitted and not viewed, 6 - Submitted and viewed
		END) AS participantStatus
	FROM Assignment_participants 
	OUTER APPLY OPENJSON(participant_metadata)
	WITH (
		evaluatorId INT,
		isEvaluated BIT
	)
	WHERE Assignment_Id=@assignmentId
	AND (evaluatorId = @adminUserId  OR evaluatorId IS NULL)
	AND ( @allowGrading = 0 
          OR (
            @allowGrading = 1 
            AND (
			Participant_Status = 1 
			OR
			(Participant_Status > 1 AND
              participant_metadata IS NOT NULL 
              AND ISJSON(participant_metadata) = 1) 
            )
        ))
END
ELSE IF @isEvaluator = 1 AND @evaluatorType > 0
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		ap.Assignment_Id,
		ap.Participant_User_Id,
		(CASE  WHEN ap.Participant_Status = 1 THEN 1  -- 1 - Inprogress
			   WHEN ap.Participant_Status = 7 AND tme.evaluatorId = @adminUserId THEN 4  --4 - Submitted and graded
			   ELSE 3
		END) AS participantStatus
	FROM Assignment_participants ap
	LEFT JOIN #tblManagerEvaluators tme ON tme.participantUserId = ap.Participant_User_Id
	WHERE Assignment_Id=@assignmentId
END
ELSE
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
		SELECT
			Assignment_Id,
			Participant_User_Id,
			CASE WHEN Participant_Status = 1 THEN 1 -- 1 - Inprogress
				 WHEN @allowGrading = 0 THEN 5 -- 5 - Submitted and not viewed
				 ELSE 3 -- 3 - Submitted and not graded
			END AS participantStatus 
		FROM Assignment_Participants
		WHERE Assignment_Id=@assignmentId
END
 
SELECT  
	ISNULL(participantStatus, 0) AS participantStatus,
	COUNT(1) AS statusCount,
	@attachmentCount AS attachmentCount
FROM
Module_Audiences ma
JOIN Module_activities_mapping mam ON mam.Module_Id=ma.Module_Id
LEFT JOIN #tblAssignmentParticipantStatus ap ON mam.Activity_Id=ap.assignmentId AND ma.user_Id=ap.ParticipantUserId
JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = ma.User_Id
WHERE mam.Activity_Id = @assignmentId
GROUP BY participantStatus

END

GO
---- End of Script 5


GO
IF COL_LENGTH('OJT_Attempts','Review_Text') is null
BEGIN
  ALTER TABLE OJT_Attempts ADD Review_Text NVARCHAR(MAX) null
END
GO

GO
IF COL_LENGTH('OJT_Attempts','Pass_Percentage') is null
BEGIN
  ALTER TABLE OJT_Attempts ADD Pass_Percentage DECIMAL null
END
GO

---- End of Script 6


IF COL_LENGTH('Skill_Users_Mapping','Target_Proficiency_Level') IS NULL
BEGIN
  ALTER TABLE Skill_Users_Mapping ADD Target_Proficiency_Level INT NULL
END
GO

IF COL_LENGTH('Skill_Users_Mapping_DELETED','Target_Proficiency_Level') IS NULL
BEGIN
  ALTER TABLE Skill_Users_Mapping_DELETED ADD Target_Proficiency_Level INT NULL
END
GO
---- End of Script 7


GO
update Constants_Activity_Types set Type_Name = 'Objective Quiz 1.0' where Type_Id = 3
GO
update Constants_Activity_Types set Type_Name = 'Objective Quiz 2.0' where Type_Id = 13
GO
---- End of Script 8
