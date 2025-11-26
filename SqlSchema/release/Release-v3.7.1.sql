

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
--DROP TABLE IF EXISTS #tblAdditionalEvaluators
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

CREATE TABLE #tblAdditionalEvaluators
(
	evaluatorId INT
);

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
					um.Manager_Id,
					ap.Participant_User_Id
				FROM user_managers um 
				JOIN Assignment_Participants ap ON um.User_Id = ap.Participant_User_Id
				WHERE um.Manager_Type_Id = @evaluatorType
				AND ap.Assignment_Id = @assignmentId
		END
	ELSE
		BEGIN
			INSERT INTO #tblAdditionalEvaluators
				SELECT 
					e.VALUE
				FROM Activities a
				CROSS APPLY OPENJSON(a.Activity_Meta_Information,'$.evaluators')e
				WHERE ISJSON(a.Activity_Meta_Information) = 1
				AND a.Activity_Id = @assignmentId
		END
END

DECLARE @isEvaluator BIT = (SELECT CASE WHEN EXISTS (SELECT 1 FROM #tblAdditionalEvaluators WHERE evaluatorId = @adminUserId) OR EXISTS (SELECT 1 FROM #tblManagerEvaluators WHERE evaluatorId = @adminUserId) THEN 1 ELSE 0 END);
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
---- End of Script 1


CREATE OR ALTER   PROCEDURE [dbo].[GetAssignmentParticipantResponses]
 @assignmentId INT,  
 @adminUserId INT  
AS  
BEGIN  
  
--DROP TABLE IF EXISTS #tblUserIds  
  
DECLARE @QuestionColumnName AS NVARCHAR(MAX)  
DECLARE @UdfColumnName AS NVARCHAR(MAX)  
DECLARE @UdfSelectColumnName AS NVARCHAR(MAX)  
DECLARE @Query AS NVARCHAR(MAX)  
DECLARE @QuestionSelectColumnName AS NVARCHAR(MAX)  
DECLARE @totalGrading DECIMAL(18,2)   
DECLARE @allowGrading BIT  
DECLARE @hasMultipleEvaluators BIT  
DECLARE @GradedAssessmentRecords AS NVARCHAR(MAX)  
DECLARE @NonGradedAssessmentRecords AS NVARCHAR(MAX)  
  
SET @allowGrading =   
(  
 select cast(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) from Assignments   
 where   
 Assignment_Id = @assignmentId and  
 Grading_Settings is not null and  
 Grading_Settings <> '' and  
 ISJSON(Grading_Settings) > 0  
)  
  
IF @allowGrading = 1  
BEGIN  
  SELECT @hasMultipleEvaluators  =(select 
                                          case when CAST(JSON_VALUE(Activity_Meta_Information,'$.minEvaluatorCount') as INT) > 1 then cast( 1 as bit)
                                               else cast(0 as bit) 
                                          end as evaluatorCount
                                   from Activities 
                                   where Activity_Id = @assignmentId 
                                   and ISJSON(Activity_Meta_Information)=1
                                   and Activity_Meta_Information is not null)

END  
  
DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping  
      WHERE Activity_ID = @assignmentId);  
  
CREATE TABLE #tblUserIds ( UserId INT )    
  
INSERT INTO #tblUserIds    
SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId  
and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))    
    
IF NOT EXISTS (SELECT 1 FROM #tblUserIds)    
BEGIN    
 INSERT INTO #tblUserIds    
 SELECT User_Id FROM Module_Audiences    
 WHERE Module_Id = @moduleId;  
END  
  
SELECT @QuestionColumnName= ISNULL(@QuestionColumnName + ',','')   
       + '[' + QuestionText + ']'  
FROM   
(  
select  cast(Question_Id as varchar(128))  as QuestionText from   
Question_Collection   
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1  
  
) AS columnNames  
  
SELECT @QuestionSelectColumnName= ISNULL(@QuestionSelectColumnName + ',','')   
        + QuestionText   
FROM   
(  
select    
'MAX([' + cast(Question_Id as varchar(128))  + '])'  
+ ' AS '  
+ '[' +   
case when len(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(JSON_VALUE(value,'$.text'),'')as NVARCHAR(MAX)), ' ')) > 128  
then  
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(123))+' ...]'   
else   
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(128))  + ']'  
end  
as QuestionText from   
Question_Collection   
CROSS APPLY OPENJSON(Question_Collection.Question_Definition, '$.blocks') as Questions  
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1  
group by Question_Context_Id,Question_Id  
) AS columnNames  
  
  
SELECT @UdfSelectColumnName= ISNULL(@UdfSelectColumnName + ',','')   
       + CONCAT('MAX(',QUOTENAME(Field_Name),')',' as ',QUOTENAME(Field_Name))  
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
SELECT @UdfColumnName= ISNULL(@UdfColumnName + ',','')   
       + QUOTENAME(Field_Name)  
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF @allowGrading =  1  
BEGIN  
 SET @totalGrading =   
 (  
  select SUM(cast(maxPoint as DECIMAL(18,2))) from Assignments   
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
  ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId  
 )  
END  

-- For Submitted and Graded Assessment
SET @GradedAssessmentRecords = N'
select   
 Question_Collection.Question_Id,  
 Users.Display_Name as [User Name],  
 Users.User_Name as [User Id],  
 case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as [User Status],  
 Email as [User Email],  
 cast(Question_Collection.Question_Id as varchar(128))  AS QuestionText,  
 case 
       when ISJSON(User_Response) = 1 then 
            (select 
              STRING_AGG(cast(ISNULL(JSON_VALUE(value,''$.text''),'''')as NVARCHAR(MAX)),'' '')  
            from OPENJSON(User_Response, ''$.blocks''))  
       else null
 end AS UserResponseText,  
 Organisation_Meta_Data_Definitions.Field_Name as fieldName,  
 case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue'  
 +  
  IIF  
  (  
   @allowGrading = 1,   
   ',(  
    case when User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
    then   
     cast(JSON_VALUE(User_Response_MetaData,''$.averageGrade'') as DECIMAL(18,2))  
    end  
   ) as averageGrade,
   (  
       case   when   User_Response_MetaData is not null 
                     and User_Response_MetaData <> '''' 
                     and ISJSON(User_Response_MetaData) > 0  
                     and JSON_VALUE(User_Response_MetaData,''$.gradedByUserId'') = ' + cast(@adminUserId as varchar(10)) + '   
              then   JSON_VALUE(User_Response_MetaData,''$.grade'')  
              When   User_Response_MetaData is not null 
                     and User_Response_MetaData <> '''' 
                     and ISJSON(User_Response_MetaData) > 0
                     and exists 
                     (      select  
                                   grade  
                            from  
                            OPENJSON (User_Response_MetaData,''$.additionalEvaluations'')  
                            WITH  
                            (  
                                   grade DECIMAL(18,2) ''$.grade'',  
                                   gradedByUserId INT ''$.gradedByUserId''  
                            )  
                            where gradedByUserId = ' + cast(@adminUserId as varchar(10)) + '  
                     )  
                     then
                     (  
                            select  
                                   grade  
                            from  
                            OPENJSON (User_Response_MetaData,''$.additionalEvaluations'')  
                            WITH  
                            (  
                            grade DECIMAL(18,2) ''$.grade'',  
                            gradedByUserId INT ''$.gradedByUserId''  
                            )  
                            where gradedByUserId = ' + cast(@adminUserId as varchar(10)) + '  
                     )  
	       else
	       null  
	end
     ) as myGrade'    
   , ''  
  )  
 +  
 '  
 from Question_Collection   
 inner join Question_User_Responses on Question_Collection.Question_Id = Question_User_Responses.Question_Id
 inner join Users on Question_User_Responses.User_Id = Users.User_Id  
 left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id  
 left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id  
 left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))  
 inner join #tblUserIds USER_IDS ON USER_IDS.UserId = Question_User_Responses.User_Id  
 where Question_Context_Id = ' + cast(@assignmentId as varchar(20)) + ' 
 and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1 
 '+ IIF(@allowGrading = 1,' AND ISJSON(User_Response_MetaData) = 1','')  +' and exists  
 (  
  select Participant_User_Id from Assignment_Participants  
  where Assignment_Id = ' + cast(@assignmentId as varchar(20)) + '   
  and Participant_User_Id = Question_User_Responses.User_Id  
  and Participant_Status in (2,4,7)  
 )';

-- For Submitted and Not Graded Assessment
SET @NonGradedAssessmentRecords = N'select   
 Question_Collection.Question_Id,  
 Users.Display_Name as [User Name],  
 Users.User_Name as [User Id],  
 case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as [User Status],  
 Email as [User Email],  
 cast(Question_Collection.Question_Id as varchar(128))  AS QuestionText,  
 case 
       when ISJSON(User_Response) = 1 then 
            (select 
              STRING_AGG(cast(ISNULL(JSON_VALUE(value,''$.text''),'''')as NVARCHAR(MAX)),'' '')  
            from OPENJSON(User_Response, ''$.blocks''))  
       else null
 end AS UserResponseText,   
 Organisation_Meta_Data_Definitions.Field_Name as fieldName,  
 case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue'  
 +  
  IIF  
  (  
   @allowGrading = 1,   
   ',(  
    case when User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
    then   
     cast(JSON_VALUE(User_Response_MetaData,''$.averageGrade'') as DECIMAL(18,2))  
    end  
   ) as averageGrade,
   null as myGrade'  
   , ''  
  )  
 +  
 '  
 from Question_Collection   
 inner join Question_User_Responses on Question_Collection.Question_Id = Question_User_Responses.Question_Id
 inner join Users on Question_User_Responses.User_Id = Users.User_Id  
 left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id  
 left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id  
 left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))  
 inner join #tblUserIds USER_IDS ON USER_IDS.UserId = Question_User_Responses.User_Id  
 where Question_Context_Id = ' + cast(@assignmentId as varchar(20)) + ' 
 and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1
 AND ISJSON(User_Response_MetaData) = 0 and exists  
 (  
  select Participant_User_Id from Assignment_Participants  
  where Assignment_Id = ' + cast(@assignmentId as varchar(20)) + '   
  and Participant_User_Id = Question_User_Responses.User_Id  
  and Participant_Status = 2  
 )';
  
SET @Query =   
N'  
select   
[User Name],  
[User Id],  
[User Status],  
[User Email],  
' + IIF(@allowGrading = 1, 'CAST(ROUND(SUM(averageGrade),2) as DECIMAL(18,2)) as [' + IIF(@hasMultipleEvaluators = 1,'Average Score','Score') + ' (out of ' + ISNULL(cast(@totalGrading as varchar(10)),'') + ')],', '') + '  
' + IIF(@allowGrading = 1 and @hasMultipleEvaluators = 1, 'CAST(ROUND(SUM(myGrade),2) as DECIMAL(18,2)) as [My Score (out of ' + ISNULL(cast(@totalGrading as varchar(10)),'') + ')],', '') + '  
' + @QuestionSelectColumnName + ',  
' + @UdfSelectColumnName + '  
from  
(  
 '+ @GradedAssessmentRecords+' UNION '+ @NonGradedAssessmentRecords + '
 ) as sourcetable  
PIVOT   
(  
 MAX(UserResponseText) FOR QuestionText in (' + @QuestionColumnName + ')  
) as PivotTable  
PIVOT   
(  
 MAX(fieldValue) FOR fieldName in (' + @UdfColumnName + ')  
) as PivotTable1  
group by  
[User Name],  
[User Id],  
[User Status],  
[User Email]  
'  
  
EXEC(@Query)  
  
END  
GO 
  
---- End of Script 2


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentSubmissionsCount]
	@assignmentId INT,
	@adminUserId INT
AS

BEGIN

--DROP TABLE IF EXISTS #tblAssignmentParticipantStatus
--DROP TABLE IF EXISTS #tblAdditionalEvaluators
--DROP TABLE IF EXISTS #tblManagerEvaluators
--DROP TABLE IF EXISTS #tblUserIds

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

CREATE TABLE #tblAdditionalEvaluators
(
	evaluatorId INT
);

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
					um.Manager_Id,
					ap.Participant_User_Id
				FROM user_managers um 
				JOIN Assignment_Participants ap ON um.User_Id = ap.Participant_User_Id
				WHERE um.Manager_Type_Id = @evaluatorType
				AND ap.Assignment_Id = @assignmentId
		END
	ELSE
		BEGIN
			INSERT INTO #tblAdditionalEvaluators
				SELECT 
					e.VALUE
				FROM Activities a
				CROSS APPLY OPENJSON(a.Activity_Meta_Information,'$.evaluators')e
				WHERE ISJSON(a.Activity_Meta_Information) = 1
				AND a.Activity_Id = @assignmentId
		END
END

DECLARE @isEvaluator BIT = (SELECT CASE WHEN EXISTS (SELECT 1 FROM #tblAdditionalEvaluators WHERE evaluatorId = @adminUserId) OR EXISTS (SELECT 1 FROM #tblManagerEvaluators WHERE evaluatorId = @adminUserId) THEN 1 ELSE 0 END);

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
---- End of Script 3


CREATE OR ALTER PROCEDURE GetBatchSessionAttendance
	@userId INT,
	@offset INT, 
	@limit INT, 
	@status NVARCHAR(10), 
	@startDate DATETIME, 
	@endDate DATETIME, 
	@timezoneOffsetInMins INT = 330,
	@fetchOnlyMSD BIT = 0
AS
BEGIN
DECLARE @MS_TEAMS_D INT =  50004 
DROP TABLE IF EXISTS #totalModuleBatches, #filterBatches

SELECT [batch].[Batch_Id] AS batchId,  
           [batch].[Batch_Name] AS batchName,  
           [batch].[Batch_Start_Date] AS batchStartDate,  
           [batch].[Batch_End_Date] AS batchEndDate,  
           [batch].[Batch_MetaData] AS batchMetaData,  
           [batch].[Batch_Status] AS batchStatus,  
           [batch].[Created_By] AS batchAuthorId,  
           [batch].[Module_Id] AS moduleId,
		   [batch].[Created_By] AS createdBy
    INTO   #totalModuleBatches  
    FROM   Module_Batches AS [batch]  
    WHERE  ([batch].Created_By = @userId   
		   OR EXISTS (SELECT Instructor_User_Id  
                                 FROM   Module_Batch_Instructors AS [moduleBatchInstructor]  
                                 WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id  
                                        AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id  
                                        AND [moduleBatchInstructor].Instructor_User_Id = @userId)
			)

			AND  Batch_Status = @status  AND  CAST(SWITCHOFFSET(Batch_Start_Date,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
			AND  CAST(SWITCHOFFSET(Batch_End_Date,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
			AND CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') as BIT) = 0 
 
 CREATE TABLE #filterBatches
  (
	  batchName nvarchar(max), 
	  sessionName nvarchar(max), 
	  startDate DateTime, 
	  endDate DateTime, 
	  batchId int,
	  SessionId INT,
	  moduleName nvarchar(max), 
	  moduleId Int, 
	  skillId int, 
	  skillName nvarchar(max), 
	  programId int, 
	  programName nvarchar(max), 
	  isSession bit,
	  isAlreadySync bit,
	  isVirtualSession Bit,
	  isMSTeamsD bit,
	  isMSDSyncAvailable BIT
  )

-------Insertion for Batch Session without MS-Teams(D)-------------------
IF(@fetchOnlyMSD = 0)
BEGIN
	INSERT INTO #filterBatches
		SELECT 
		#totalModuleBatches.batchName,
		BS.Session_Name,
		 CASE 
			WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_Start_Date
			ELSE #totalModuleBatches.batchStartDate 
		 END,
		  CASE 
			WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_End_Date
			ELSE #totalModuleBatches.batchEndDate 
		 END,
		 #totalModuleBatches.batchId,
		 BS.Module_SessionRecord_Id,
		 M.Module_Name,
		 M.Module_ID,
		 S.Skill_ID,
		 S.Skill_Name,
		 P.Program_Id,
		 P.Program_Name,
		 CASE 
			WHEN BS.Module_SessionRecord_Id is not null THEN 1
			ELSE 0
		 END,
		 CASE 
			WHEN JSON_VALUE(Mapping_Meta_Data,'$.meetingEndTime') IS NULL THEN 0
			ELSE 1
		 END,
		 CASE 
			WHEN LSEM.Entity_Id is not null THEN 1
			ELSE 0
		 END,
		 0,
		 0
		FROM #totalModuleBatches
		JOIN Modules M on M.Module_ID = #totalModuleBatches.moduleId
		JOIN Skills S on S.Skill_ID = M.Skill_ID  
		JOIN Programs P on P.Program_Id = S.Program_Id
		LEFT JOIN Batch_Sessions BS on #totalModuleBatches.batchId = BS.Batch_id
		LEFT JOIN Live_Session_To_Entity_Mappings LSEM on LSEM.Entity_Id = BS.Module_SessionRecord_Id
		Where 
		LSEM.Live_Session_Provider_Type is null or LSEM.Live_Session_Provider_Type <> @MS_TEAMS_D
END

-------Insertion for MS-Teams(D)-------------------

INSERT INTO #filterBatches
SELECT 
	#totalModuleBatches.batchName,
	BS.Session_Name,
	  CASE 
		WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_Start_Date
		ELSE #totalModuleBatches.batchStartDate 
	 END,
	  CASE 
		WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_End_Date
		ELSE #totalModuleBatches.batchEndDate 
	 END,
	 #totalModuleBatches.batchId,
	 BS.Module_SessionRecord_Id,
	 M.Module_Name,
	 M.Module_ID,
	 S.Skill_ID,
	 S.Skill_Name,
	 P.Program_Id,
	 P.Program_Name,
	 1,
	 CASE 
		WHEN JSON_VALUE(Mapping_Meta_Data,'$.meetingEndTime') IS NULL THEN 0
		ELSE 1
	END,
	1,
	1,
	CASE 
	  WHEN  createdBy = @userId AND 
			CAST(ISNULL(JSON_VALUE(BS.Session_metadata ,'$.status'),0) as INT) = 2  AND 
			CAST(SWITCHOFFSET(BS.Session_End_Date,@timezoneOffsetInMins) AS DATE) = CAST(@startDate AS DATE) AND 
			SWITCHOFFSET(BS.Session_End_Date,@timezoneOffsetInMins) <= DATEADD(HOUR, -1, GETUTCDATE())
			THEN 1
		    ELSE 0
    END
FROM #totalModuleBatches
JOIN Modules M on M.Module_ID = #totalModuleBatches.moduleId
JOIN Skills S on S.Skill_ID = M.Skill_ID  
JOIN Programs P on P.Program_Id = S.Program_Id
JOIN Batch_Sessions BS on #totalModuleBatches.batchId = BS.Batch_id
JOIN Live_Session_To_Entity_Mappings LSEM on LSEM.Entity_Id = BS.Module_SessionRecord_Id
Where 
LSEM.Live_Session_Provider_Type = @MS_TEAMS_D 




IF(@fetchOnlyMSD = 0)
 BEGIN

 
	Select Count(1) From #filterBatches
	WHERE  CAST(SWITCHOFFSET(startDate,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
	AND  CAST(SWITCHOFFSET(endDate,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
	AND isMSTeamsD = 1 AND isAlreadySync = 0 AND isMSDSyncAvailable = 1

	Select * From #filterBatches
	WHERE  CAST(SWITCHOFFSET(startDate,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
	AND  CAST(SWITCHOFFSET(endDate,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
	ORDER BY startDate asc
	OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY
 END
ELSE
 BEGIN
	Select * From #filterBatches
	WHERE  CAST(SWITCHOFFSET(startDate,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
	AND  CAST(SWITCHOFFSET(endDate,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
	AND isAlreadySync = 0 AND isMSDSyncAvailable = 1
	ORDER BY startDate asc
 END

END
 
GO
---- End of Script 4


/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 1/18/2023 4:42:32 PM ******/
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

-- drop table if exists #tmpJourneyElement  
-- drop table if exists #tmpJourneyEvaluationInfo  
-- drop table if exists #tmpUserIds  
-- drop table if exists #tmpJourneySummary  
-- drop table if exists #tblJourneyDates


CREATE TABLE #tmpJourneyElement  
(  
    elementId INT,  
    isComplete BIT,  
    userId INT,
    isParticipated BIT  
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
-- Module Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 1 )  
 BEGIN  
    INSERT INTO #tmpJourneyElement  
    Select distinct
    jm.Learning_Item_Id,  
    ma.Is_Complete,  
    ma.User_Id,
    CASE WHEN ma.Started_On IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END  
    From  
    Journey_Mandatory_Learning jm  
    INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID  
    INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId  
    WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1
 END  
 -- Artifacts Detais 
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 2 )  
 BEGIN  
    INSERT INTO #tmpJourneyElement  
    Select distinct
    jm.Learning_Item_Id,  
    aa.Is_Complete,  
    aa.User_Id,
    CASE WHEN aa.Started_On IS NOT NULL THEN CAST(1 AS BIT) ELSE CAST(0 AS BIT) END  
    From  
    Journey_Mandatory_Learning jm  
    INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id  
    INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id  
    INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId  
    WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2  
 END  
 -- Evaluation Details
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
    WHERE jm.Journey_Id = @journeyId
    GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
    
    INSERT INTO #tmpJourneyElement
    SELECT
    ea.Evaluation_Id,  
    CASE WHEN AVG(ea.Evaluation_Status) = 1 THEN 1 ELSE 0 END,  
    ea.Evaluatee_User_Id,
    CASE WHEN MIN(ea.Evaluation_Status) = 1 THEN 1 ELSE 0 END   
    FROM Journey_Mandatory_Learning jm  
    LEFT JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id  
    LEFT JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id  
    INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId  
    WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4  
    GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id  
 END  
 -- OJT Details
 IF exists (Select 1 from Journey_Mandatory_Learning WHERE Journey_Id = @journeyId AND Learning_Item_Type = 5 )
 BEGIN
    INSERT INTO #tmpJourneyElement
    SELECT O.OJT_Id,
    CASE WHEN ISNULL(EA.Evaluation_Status,0) = 7 THEN 1 ELSE 0 END,
    OAS.Audience_User_Id,
    CASE WHEN OAS.Start_Date IS NOT NULL THEN 1 ELSE 0 END
    FROM Journey_Mandatory_Learning JML
    INNER JOIN OJT O ON O.OJT_Id = JML.Learning_Item_Id
    INNER JOIN Journey_Users JU ON JU.Journey_Id = JML.Journey_Id
    INNER JOIN OJT_Audience_Summary OAS ON O.OJT_Id = OAS.OJT_Id and OAS.Audience_User_Id = JU.User_Id
    INNER JOIN #tmpUserIds ON OAS.Audience_User_Id = #tmpUserIds.userId
    INNER JOIN Evaluation_Audiences EA ON EA.Evaluation_Id = OAS.Evaluation_Id AND EA.Evaluatee_User_Id = OAS.Audience_User_Id
    WHERE JML.Learning_Item_Type = 5 AND JML.Journey_Id = @journeyId AND OAS.IsEnrolled = 1
 END  
 

 CREATE TABLE #tmpJourneySummary  
 (  
    Journey_Id INT,  
    User_Id INT,  
    Learning_Items_Assigned INT,  
    Learning_Items_Completed INT,  
    Learning_Items_Count INT,  
    Is_Complete INT,
    Learning_Items_Started INT
 )  
 
 INSERT INTO #tmpJourneySummary  
  SELECT  
  @journeyId,  
  userId,  
  (SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)  
  ,@elementCount  
  ,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
  ,(SELECT ISNULL(SUM( CASE WHEN isParticipated = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
  FROM #tmpUserIds  

 --Update Start Date and End for the Journey Users
SET @Query = N'
INSERT INTO #tblJourneyDates
SELECT
a.User_Id,
MIN(Start_Date),
MAX(End_Date)
FROM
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
    UNION
    Select Journey_Users.User_Id as User_Id, Learning_Item_Id, OAS.Start_Date, OAS.End_Date
    From Journey_Mandatory_Learning
    INNER JOIN Journey_Users On Journey_Users.Journey_Id = Journey_Mandatory_Learning.Journey_Id
    INNER JOIN #tmpUserIds on Journey_Users.User_Id = #tmpUserIds.userId
    LEFT JOIN OJT_Audience_Summary OAS ON OAS.OJT_Id = Journey_Mandatory_Learning.Learning_Item_Id AND OAS.Audience_User_Id = #tmpUserIds.userId
    Where Learning_Item_Type = 5 and Journey_Mandatory_Learning.Journey_Id = ' + cast(@journeyId as varchar(100)) + '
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
	Completed_On = CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END,
   Learning_Items_Started = #tmpJourneySummary.Learning_Items_Started
	FROM Journey_User_Summary  
	JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id  
	JOIN #tblJourneyDates on #tmpJourneySummary.User_Id = #tblJourneyDates.User_Id
	WHERE Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(10)) + ''

EXEC (@updateQuery)
   
 --Inserting records if not already present in the table  
 INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete,Started_On,Completed_On,Learning_Items_Started)  
 SELECT  
 #tmpJourneySummary.Journey_Id,  
 #tmpJourneySummary.User_Id,  
 #tmpJourneySummary.Learning_Items_Assigned,  
 #tmpJourneySummary.Learning_Items_Completed,  
 #tmpJourneySummary.Learning_Items_Count,  
 #tmpJourneySummary.Is_Complete,
 #tblJourneyDates.Start_Date,
 CASE WHEN #tmpJourneySummary.Is_Complete = 1 THEN #tblJourneyDates.End_Date ELSE NULL END,
 #tmpJourneySummary.Learning_Items_Started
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
    Completed_On = null,
    Learning_Items_Started = 0
    FROM Journey_User_Summary  
    JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId  
    WHERE Journey_User_Summary.Journey_Id = @journeyId  
 END  
END
GO
---- End of Script 5


/****** Object:  StoredProcedure [dbo].[GetTeamDetails]    Script Date: 16-06-2023 18:31:33 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO
CREATE OR ALTER PROCEDURE [dbo].[GetTeamDetails]
@userId INT,
@teamId INT,
@offset INT,
@limit INT,
@searchText NVARCHAR (150)=NULL,
@memberStatus INT,
@orderBy NVARCHAR (150)=NULL,
@orderByType NVARCHAR (150)='ASC',
@searchTextEncrypted NVARCHAR (150)=NULL
AS
BEGIN
    --DROP TABLE IF EXISTS #tblAllowedUserIds;
    --DROP TABLE IF EXISTS #tblSearchUserIds;
    CREATE TABLE #tblAllowedUserIds
    (
        User_Id INT
    )
    
    CREATE TABLE #tblSearchUserIds
    (
        User_Id INT
    )


    INSERT INTO #tblAllowedUserIds
        SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@userId)
    
    DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds)

	DECLARE @udfSummaryColumnWithAlias AS NVARCHAR (MAX) = NULL;
	DECLARE @likeSearch NVARCHAR(150)= '%' + @searchText + '%'
	DECLARE @ColumnEncrytpionEnabled BIT
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

    IF @ColumnEncrytpionEnabled = 1 and @searchTextEncrypted is not null 
    BEGIN
        INSERT INTO #tblSearchUserIds
        EXEC FilterUserIdsForEncryptedDB null,null,null,null,null,null,null,null,null,null,null,null,null,null,@searchTextEncrypted,null
    END

    SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',', '') + columnName
    FROM (SELECT Field_Id,
            CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;

    DECLARE @countQuery NVARCHAR(MAX)=N'SELECT
        COUNT(M.Member_Id)
    FROM Team_Members M 
    JOIN Users U ON M.Member_Id = U.User_Id'
    +IIF(@allowedUserIdsForAdminAccessCount > 0,' JOIN #tblAllowedUserIds t ON t.User_Id = U.User_Id ',' ')+
    +IIF(@ColumnEncrytpionEnabled = 1 and @searchTextEncrypted is not null,' JOIN #tblSearchUserIds ts on ts.User_Id = U.User_Id ','')+
    'WHERE M.Team_Id = '+CAST(@teamId as NVARCHAR(10))+'' 
    +IIF(@ColumnEncrytpionEnabled = 0 and @searchText is not null,
    ' AND (
            (U.First_Name IS NOT NULL AND U.First_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''') 
            OR 
            (U.Last_Name IS NOT NULL AND U.Last_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
        )',''
    )+
    ' AND (('+CAST(@memberStatus as NVARCHAR(10))+' = 0 AND M.Member_Status <> 5)  OR '+CAST(@memberStatus as NVARCHAR(10))+' = M.Member_Status)'
	
	EXEC(@countQuery)

    DECLARE @teamDetailsQuery NVARCHAR(MAX)=N'SELECT
        M.Member_Id userId,U.User_Name userName,M.Member_Role memberRole,M.Member_Status memberStatus,
        U.Profile_Pic ProfilePic,U.Display_Name AS userFullName,
        ' + @udfSummaryColumnWithAlias + '
    FROM Team_Members M 
    JOIN Users U ON M.Member_Id = U.User_Id
	'+IIF(@ColumnEncrytpionEnabled = 1 and @searchTextEncrypted is not null,'JOIN #tblSearchUserIds ts on ts.User_Id = U.User_Id','')+'
    LEFT JOIN UDF_Summary on M.Member_Id = UDF_Summary.User_Id '
    +IIF(@allowedUserIdsForAdminAccessCount > 0,' JOIN #tblAllowedUserIds t ON t.User_Id = U.User_Id ',' ')+
    'WHERE M.Team_Id = '+CAST(@teamId as NVARCHAR(10))+'
    AND (('+CAST(@memberStatus as NVARCHAR(10))+' = 0 AND M.Member_Status <> 5) OR '+CAST(@memberStatus as NVARCHAR(10))+' = M.Member_Status)'
    +IIF(@ColumnEncrytpionEnabled = 0 and @searchText is not null,
    ' AND (
            (U.First_Name IS NOT NULL AND U.First_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''') 
            OR 
            (U.Last_Name IS NOT NULL AND U.Last_Name LIKE '''+CAST(@likeSearch as NVARCHAR(150))+''')
        )',''
    )+
    'ORDER BY ' + IIF (@columnEncrytpionEnabled = 1, ' u.Updated_On', ISNULL(@orderBy,' u.Display_Name')) +'
    '+ ISNULL(@orderByType, 'ASC')+'
    OFFSET '+CAST(@offset as NVARCHAR(10))+' ROWS FETCH NEXT '+CAST(@limit as NVARCHAR(10))+' ROWS ONLY'    

	EXEC(@teamDetailsQuery)

END
GO
---- End of Script 6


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

  	DECLARE @totalTimeSpent As Nvarchar(max) 
	SET @totalTimeSpent = 'sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time))'

    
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
        activityStatus as [status],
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
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' != '''' and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration * 60.0 from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        )
                    ) / 60.0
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
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max))+ ' order by '+IIF('true'=@ColumnEncrytpionEnabled,'',' [UserFullName], ')+' [activityName]'

    EXEC(@Query)

END

GO
---- End of Script 7


CREATE OR ALTER PROCEDURE [dbo].[GetBuzzPostsForCorp]
	@userId INT,
	@programId INT,
	@latestBuzzId INT,
	@buzzPostType INT,
	@offset INT,
	@rowCount INT,
	@totalBuzzCount INT = 0 OUTPUT,
	@returnData BIT = 1,
	@contextIds NVARCHAR(MAX),
	@relevanceFilters NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1,
	@sortType INT = 0,
	@dateFilterType INT = 0,
	@searchText NVARCHAR(MAX)
AS
BEGIN
    DECLARE @inludeAllShareTypes AS BIT;
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @OrderByQuery AS NVARCHAR (MAX);
    DECLARE @OrdeByType AS NVARCHAR (100);
    DECLARE @DateFilterQuery AS NVARCHAR (MAX);
    DECLARE @RelevanceQuery AS NVARCHAR (MAX);
    DECLARE @CommentedQuery AS NVARCHAR (MAX);
    DECLARE @searchQuery AS NVARCHAR (MAX);
    DECLARE @getAllPosts AS BIT;
    SET @inludeAllShareTypes = 0;
    SET @CommentedQuery = '';
    SET @getAllPosts = 0;
    IF (@shareType IS NULL)
        SET @inludeAllShareTypes = 1;
    IF (@relevanceFilters IS NULL
        OR LEN(@relevanceFilters) = 0)
        SET @getAllPosts = 1;
    DECLARE @tblContextIdsCount AS INT;
    SET @tblContextIdsCount = 0;
    DECLARE @tblContextIds TABLE (
        Context_Id INT);
    DECLARE @tblRelevanceIds TABLE (
        Relevance_Id INT);
    IF (@contextIds IS NOT NULL
        AND LEN(@contextIds) > 0)
        BEGIN
            INSERT INTO @tblContextIds
            SELECT Item
            FROM   UTIL_SplitString(@contextIds, ',');
            SELECT @tblContextIdsCount = COUNT(*)
            FROM   @tblContextIds;
        END
    IF (@relevanceFilters IS NOT NULL
        AND LEN(@relevanceFilters) > 0)
        BEGIN
            INSERT INTO @tblRelevanceIds
            SELECT Item
            FROM   UTIL_SplitString(@relevanceFilters, ',');
        END
    DECLARE @canIncludeMyPosts AS BIT;
    DECLARE @canIncludeOtherPosts AS BIT;
    DECLARE @canIncludeCommentedPosts AS BIT;
    SET @canIncludeMyPosts = 0;
    SET @canIncludeOtherPosts = 0;
    SET @canIncludeCommentedPosts = 0;
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 1)
        BEGIN
            SET @canIncludeMyPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 2)
        BEGIN
            SET @canIncludeOtherPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 3)
        BEGIN
            SET @canIncludeCommentedPosts = 1;
        END
    IF (@canIncludeMyPosts = 1
        AND @canIncludeOtherPosts = 1)
        BEGIN
            SET @getAllPosts = 1;
        END
    IF OBJECT_ID('tempdb..#tblProgramIds') IS NOT NULL
        DROP TABLE #tblProgramIds;
    IF OBJECT_ID('tempdb..#tblBuzzPosts') IS NOT NULL
        DROP TABLE #tblBuzzPosts;
    CREATE TABLE #tblProgramIds (
        Program_Id INT
    );
    CREATE TABLE #tblBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblProgramBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblSkillBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblModuleBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblDirectProgramBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblTeamBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblOpenBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblDirectBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblDraftPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300),
        contextImage NVARCHAR (MAX)
    );
    CREATE TABLE #tblRelevancePosts (
        BuzzPost_Id INT
    );
    CREATE TABLE #tmpBuzzPostss (
        uniqueId            INT            IDENTITY (1, 1) PRIMARY KEY,
        buzzPostId          INT            NOT NULL,
        buzzPostContent     NVARCHAR (MAX) NOT NULL,
        buzzPostContextId   INT            NOT NULL,
        buzzPostShareType   INT            NOT NULL,
        buzzPostContextType INT            NOT NULL,
        buzzPostType        INT            NOT NULL,
        buzzPostMetaData    NVARCHAR (MAX) NOT NULL,
        createdOn           DATETIME       NOT NULL,
        updatedOn           DATETIME       NOT NULL,
        createdBy           INT            NOT NULL,
        status              INT            NOT NULL,
        viewCount           INT            NOT NULL,
        audioReplyCount     INT            NOT NULL,
        videoReplyCount     INT            NOT NULL,
        textReplyCount      INT            NOT NULL,
        attachmentsJson     NVARCHAR (MAX),
        isUnRead            BIT            NOT NULL,
        authorId            INT           ,
        authorProfileImage  NVARCHAR (500),
        commentedText       NVARCHAR (MAX),
        contextName         NVARCHAR (200),
        contextImage        NVARCHAR (MAX),
        businessRoleName    NVARCHAR (200)
    );
    CREATE TABLE #tmpUniqueBuzzPostIds (
        buzzPostId INT NOT NULL
    );
    IF @programId IS NOT NULL
        INSERT INTO #tblProgramIds
        SELECT @programId AS Program_Id;
    ELSE
        INSERT INTO #tblProgramIds
        SELECT DISTINCT Program_Id
        FROM   Skill_Users_Mapping
               INNER JOIN
               Skills
               ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
        WHERE  User_Id = @userId;
    IF @inludeAllShareTypes = 1
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblProgramBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   (SELECT TOP 1 Program_Name
                    FROM   Programs
                    WHERE  Program_Id = BuzzPosts.Buzz_Context_Id) AS contextName,
                    NULL AS contextImage
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 1
                   AND ((@tblContextIdsCount = 0
                         AND Buzz_Context_Id IN (SELECT Program_Id
                                                 FROM   #tblProgramIds))
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 3
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Skill_Name AS contextName,
                   NULL As contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   Skill_Users_Mapping
                   ON BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID
                      AND BuzzPost_Share_Type = 3
                   INNER JOIN
                   Skills
                   ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
            WHERE  BuzzPost_Share_Type = 3
                   AND Skill_Users_Mapping.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 7
        BEGIN
            INSERT INTO #tblModuleBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName,
                   Module_Image_URL AS moduleImage
            FROM   BuzzPosts
                   INNER JOIN
                   Module_Audiences
                   ON BuzzPosts.Buzz_Context_Id = Module_Audiences.Module_ID
                      AND BuzzPost_Share_Type = 7
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = Module_Audiences.Module_ID
            WHERE  BuzzPost_Share_Type = 7
                   AND Module_Audiences.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
            INSERT INTO #tblModuleBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName,
                   Module_Image_URL AS moduleImage
            FROM   BuzzPosts
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = BuzzPosts.Buzz_Context_Id
                   INNER JOIN
                   Skill_Users_Mapping AS SU
                   ON SU.Skill_ID = Modules.Skill_ID
                      AND User_Context_Id = 1
                   INNER JOIN
                   Skills AS S
                   ON S.Skill_ID = SU.Skill_Id
            WHERE  BuzzPost_Share_Type = 7
                   AND SU.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = 1
                   AND BuzzPosts.BuzzPost_Id > ISNULL(0, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 2
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblDirectProgramBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 2
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR BuzzPosts.Created_By = @userId)
                   AND (BuzzPost_Type != 1
                        OR Buzz_Context_Id IN (SELECT Program_Id
                                               FROM   #tblProgramIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 4
        BEGIN
            INSERT INTO #tblTeamBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Team_Name AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   Team_Members
                   ON BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id
                      AND BuzzPost_Share_Type = 4
                   INNER JOIN
                   Teams
                   ON Team_Members.Team_Id = Teams.Team_Id
            WHERE  BuzzPost_Share_Type = 4
                   AND (@tblContextIdsCount = 0
                        OR Teams.Team_Id IN (SELECT Context_Id
                                             FROM   @tblContextIds))
                   AND Member_Id = @userId
                   AND Member_Status = 2
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 5
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 5
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 6
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 6
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR (BuzzPosts.Created_By = @userId
                            AND BuzzPost_MetaData NOT LIKE '%journey%'))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @isDraftIncluded = 1
        BEGIN
            INSERT INTO #tblDraftPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName,
                   NULL AS contextImage
            FROM   BuzzPosts
            WHERE  (@inludeAllShareTypes = 1
                    OR BuzzPosts.BuzzPost_Share_Type = @shareType)
                   AND (@tblContextIdsCount = 0
                        OR (BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id
                                                          FROM   @tblContextIds)))
                   AND BuzzPosts.Created_By = @userId
                   AND Status = 1
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    BEGIN
        INSERT INTO #tblBuzzPosts
        SELECT *
        FROM   #tblProgramBuzzPosts
        UNION
        SELECT *
        FROM   #tblSkillBuzzPosts
        UNION
        SELECT *
        FROM   #tblDirectBuzzPosts
        UNION
        SELECT *
        FROM   #tblDirectProgramBuzzPosts
        UNION
        SELECT *
        FROM   #tblTeamBuzzPosts
        UNION
        SELECT *
        FROM   #tblOpenBuzzPosts
        UNION
        SELECT *
        FROM   #tblDraftPosts
        UNION
        SELECT *
        FROM   #tblModuleBuzzPosts;
    END
    SET @totalBuzzCount = (SELECT COUNT(1)
                           FROM   #tblBuzzPosts);
    SET @OrdeByType = CASE WHEN @sortType % 2 = 0 THEN 'asc' ELSE 'desc' END;
    SET @OrderByQuery = (CASE WHEN @sortType < 2 THEN 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc' WHEN @sortType < 4 THEN 'order by BuzzPosts.Updated_On ' + @OrdeByType WHEN @sortType < 6 THEN 'order by BuzzPosts.Created_On ' + @OrdeByType WHEN @sortType < 8 THEN 'order by BuzzPosts.View_Count ' + @OrdeByType WHEN @sortType < 10 THEN 'order by BuzzPosts.Text_Reply_Count ' + @OrdeByType ELSE '' END);
    SET @DateFilterQuery = (CASE WHEN @dateFilterType = 2 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0' WHEN @dateFilterType = 1 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' WHEN @dateFilterType = 4 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' WHEN @dateFilterType = 5 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' WHEN @dateFilterType = 6 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' WHEN @dateFilterType = 7 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' WHEN @dateFilterType = 8 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' WHEN @dateFilterType = 9 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' ELSE '' END);
    IF (@canIncludeCommentedPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT DISTINCT BuzzPost_Comments.BuzzPost_Id
            FROM   BuzzPost_Comments
                   INNER JOIN
                   BuzzPost_Views
                   ON BuzzPost_Comments.View_Id = BuzzPost_Views.View_Id
            WHERE  BuzzPost_Views.User_Id = @userId;
        END
    IF (@canIncludeMyPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT BuzzPost_Id
            FROM   #tblBuzzPosts
            WHERE  Created_By = @userId
                   AND Status = 2;
        END
    IF (@canIncludeOtherPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT BuzzPost_Id
            FROM   #tblBuzzPosts
            WHERE  Created_By != @userId;
        END
    IF ((@searchText IS NULL
         OR @searchText = ''))
        SET @searchQuery = '';
    ELSE
        IF ((@DateFilterQuery IS NOT NULL
             AND @DateFilterQuery != ''))
            SET @searchQuery = ' and BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
        ELSE
            SET @searchQuery = ' where BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
    IF (@getAllPosts != 1)
        BEGIN
            SET @CommentedQuery = ' INNER JOIN #tblRelevancePosts ON BuzzPosts.BuzzPost_Id = #tblRelevancePosts.BuzzPost_Id ';
        END
    SET @Query = '
INSERT INTO #tmpBuzzPostss
select 
BuzzPosts.BuzzPost_Id as buzzPostId,
BuzzPost_Content as buzzPostContent,
Buzz_Context_Id as buzzPostContextId,
BuzzPost_Share_Type as buzzPostShareType,
Buzz_Context_Type as buzzPostContextType,
BuzzPost_Type as buzzPostType,
BuzzPost_MetaData as buzzPostMetaData,
BuzzPosts.Created_On createdOn,
BuzzPosts.Updated_On as updatedOn,
BuzzPosts.Created_By as createdBy,
BuzzPosts.Status as status,
View_Count as viewCount,
Audio_Reply_Count as audioReplyCount,
Video_Reply_Count as videoReplyCount,
Text_Reply_Count as textReplyCount,
( 
	select 
	BuzzPost_Id as buzzPostId,
	Attachment_Id as attachmentId,
	Attachment_MetaData as attachmentMetaData,
	File_Extn as fileExtension,
	Orginal_File_Url as fileUrl,
	Is_Downloadable as isDownloadable
	from BuzzPost_Attachments
	where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	FOR JSON PATH
) as attachmentsJson,
cast((

	 case when BuzzPosts.Created_By = ' + CAST (@userId AS VARCHAR (20)) + ' 
	 AND 
	(
		(
			not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' + CAST (@userId AS VARCHAR (20)) + ' 
			) 
			and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
		) 
		OR 
		(
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = ' + CAST (@userId AS VARCHAR (20)) + '  order by Viewed_On desc)
			<
			-- Latest comment posted by other users
			(select top 1 buzzcomment.Commented_On from BuzzPost_Comments buzzcomment JOIN BuzzPost_Views buzzView on 
			buzzcomment.View_Id = buzzView.View_Id  where buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id AND
			buzzView.User_Id != ' + CAST (@userId AS VARCHAR (20)) + '  order by buzzcomment.Commented_On desc)
		)
	)
	then 1
	
	
	when Buzzposts.Created_By != ' + CAST (@userId AS VARCHAR (20)) + ' 
	AND 

	not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' + CAST (@userId AS VARCHAR (20)) + ' 
	)	
	then 1

	else 0

	end
) as bit) as isUnRead,
User_Id as authorId,
Profile_Pic as authorProfileImage,
null as commentedText,
contextName,
contextImage,
(
	select Role_Name from Business_Roles
	where Role_Id in
	(
		select Role_Id from User_Business_Role_Mapping where User_Id = Users.User_Id
	)
) as businessRoleName
from #tblBuzzPosts
inner join BuzzPosts  on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
inner join Users on BuzzPosts.Created_By = Users.User_Id
' + @CommentedQuery + ' ' + @DateFilterQuery + @searchQuery + ' ' + @OrderByQuery + ' OFFSET ' + CAST (@offset AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY';
    IF (@returnData = 1)
        BEGIN
            EXECUTE (@Query);
        END
    INSERT INTO #tmpUniqueBuzzPostIds
    SELECT DISTINCT buzzPostId
    FROM   #tmpBuzzPostss;

    --SET @Query = '
Select
#tmpBuzzPostss.buzzPostId,
buzzPostContent,
buzzPostContextId,
buzzPostShareType,
buzzPostContextType,
buzzPostType,
buzzPostMetaData,
createdOn,
updatedOn,
createdBy,
status,
viewCount,
audioReplyCount,
videoReplyCount,
textReplyCount,
attachmentsJson,
isUnRead,
(Select Display_Name from Users where User_Id = authorId) as authorName,
authorProfileImage,
(case when isUnRead = 1
then 
(select top(1)  us.Display_Name as fullName

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
 )
else null end ) as commentedName,
(case when isUnRead = 1
then 
(select top(1)  

			(	
				case when bc.Reply_To_Comment_Id != 0

				then 0 

				else 1 

				end

			) as commentType

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
 )
else null end ) as commentedType,
(case when isUnRead = 1
then 
(select top(1)  

			bc.Commented_On as commentedOn

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
)
else null end ) as commentedOn,
contextName,
contextImage,
businessRoleName	
from #tmpBuzzPostss
INNER JOIN #tmpUniqueBuzzPostIds on #tmpBuzzPostss.buzzPostId = #tmpUniqueBuzzPostIds.buzzPostId
order by uniqueId
END
GO
---- End of Script 8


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
    @assessmentResultType INT = 0,
	@searchStringForEncryption NVARCHAR (150)=NULL
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblFilterQuizUserIds
--DROP TABLE IF EXISTS #tblIltBatchDetails
 DECLARE @ColumnEncrytpionEnabled AS BIT;
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    CREATE TABLE #tblQuizIds (
        quizId INT
    );
    IF (@quizIds IS NOT NULL
        AND LEN(@quizIds) > 0)
        BEGIN
            INSERT INTO #tblQuizIds
            SELECT value
            FROM   string_split (@quizIds, ',');
        END
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @FilterQuery AS NVARCHAR (MAX);
    SET @FilterQuery = '';
    DECLARE @ColumnName AS NVARCHAR (MAX);
    DECLARE @TableColumns AS NVARCHAR (MAX);
    DECLARE @isIltQuizActivity AS INT;
    DECLARE @quizQuestionsCount AS NVARCHAR (MAX);
	SET @quizQuestionsCount = (SELECT top 1 JSON_VALUE(Quiz_MetaData, '$.questionCount') FROM quizzes q join #tblQuizIds tq 
                            on tq.quizId = q.quiz_Id
                            WHERE Quiz_MetaData <> '' AND ISJSON(ISNULL(Quiz_MetaData,'{}')) = 1)
    SELECT @ColumnName = ISNULL(@ColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    CREATE TABLE #tblUserDetails (
        User_Id     INT,
        User_Status INT
    );
    CREATE TABLE #tblAllowedUserIds (
        userId INT
    );
    CREATE TABLE #tblFilterQuizUserIds (
        quizId INT,
        userId INT
    );
    CREATE TABLE #tblIltBatchDetails (
        UserId         INT            ,
        batchName      NVARCHAR (1000),
        instructorName NVARCHAR (MAX) 
    );
    IF EXISTS (SELECT Mapping_Type
               FROM   #tblQuizIds AS qid
                      INNER JOIN
                      Module_Activities_Mapping AS mam
                      ON mam.Activity_ID = qid.quizId
                         AND Mapping_Type IN (1, 2, 3))
        BEGIN
            SET @isIltQuizActivity = 1;
            IF @ColumnEncrytpionEnabled = 1
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     NULL AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name;';
            ELSE
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     STRING_AGG(u.Display_Name, '', '') AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name;';
            EXECUTE (@Query);
        END
    INSERT INTO #tblAllowedUserIds
    SELECT User_Id
    FROM   dbo.GetAllowedUserIdsForAdminAccess(@adminUserId);
    DECLARE @allowedUserCount AS INT;
    SET @allowedUserCount = (SELECT COUNT(userId)
                             FROM   #tblAllowedUserIds);
    IF (@allowedUserCount = 0)
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT DISTINCT Participant_User_Id
            FROM   Quiz_Participants
                   INNER JOIN
                   #tblQuizIds
                   ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId;
        END
    IF @isUDFFilterToBeApplied = 1
       AND (@udfFilterJson IS NOT NULL
            OR @searchText IS NOT NULL
            OR @searchStringForEncryption IS NOT NULL)
        BEGIN
            CREATE TABLE #tblFilteredUserIds (
                User_Id INT
            );
            IF ISNULL(@columnEncrytpionEnabled, 0) = 1
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIdsForEncryptedDB @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchStringForEncryption, NULL, NULL, NULL;
                END
            ELSE
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIds @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchText, NULL, NULL, NULL;
                END
            SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)';
            SET @totalUserCount = (SELECT COUNT(Participant_User_Id)
                                   FROM   Quiz_Participants
                                          INNER JOIN
                                          #tblQuizIds
                                          ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId
                                          INNER JOIN
                                          #tblFilteredUserIds
                                          ON Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
                                          INNER JOIN
                                          #tblAllowedUserIds
                                          ON Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                                   WHERE  Participant_Status = 2);
        END
    ELSE
        BEGIN
            SET @totalUserCount = (SELECT COUNT(DISTINCT Participant_User_Id)
                                   FROM   Quiz_Participants
                                          INNER JOIN
                                          #tblQuizIds
                                          ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId
                                          INNER JOIN
                                          #tblAllowedUserIds
                                          ON Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                                   WHERE  Participant_Status = 2);
        END
    DECLARE @IdentityResultRange AS NVARCHAR (MAX);
    DECLARE @AssessmentResultRange AS NVARCHAR (MAX);
    SET @IdentityResultRange = '';
    SET @AssessmentResultRange = '';
    IF (@identityResultType = 1)
        BEGIN
            SET @IdentityResultRange = ' WHERE qp.Identity_Result_Score >= 0.7 ';
        END
    ELSE
        IF (@identityResultType = 2)
            BEGIN
                SET @IdentityResultRange = ' WHERE qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 ';
            END
        ELSE
            IF (@identityResultType = 3)
                BEGIN
                    SET @IdentityResultRange = ' WHERE qp.Identity_Result_Score < 0.5 ';
                END
    IF (@assessmentResultType = 1)
        BEGIN
            SET @AssessmentResultRange = ' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) ';
        END
    ELSE
        IF (@assessmentResultType = 2)
            BEGIN
                SET @AssessmentResultRange = ' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) ';
            END
        ELSE
            IF (@assessmentResultType = 3)
                BEGIN
                    SET @AssessmentResultRange = ' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) ';
                END
    IF (@identityResultType != 0
        AND @assessmentResultType != 0)
        BEGIN
            SET @Query = 'insert into #tblFilterQuizUserIds
		select Quiz_ID, Participant_User_Id from Quiz_Participants as qp
		join #tblQuizIds on #tblQuizIds.quizId = qp.Quiz_id
		join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id' + @IdentityResultRange + @AssessmentResultRange;
            EXECUTE (@Query);
        END
    SET @Query = N'
        insert into #tblUserDetails
        select 
        Users.User_Id,
        User_Status
        from Users
        where Users.User_Id in
        (
        select Participant_User_Id from Quiz_Participants 
        JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
        JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
        )' + @FilterQuery + '
        ' + CASE WHEN @isPaginated = 1 THEN ' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' Users.Updated_On', ' Display_Name') + ' OFFSET ' + CAST (@offSet AS VARCHAR (20)) + ' ROWS 
        FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY
        ' ELSE '' END + '';
            EXECUTE (@Query);
            SET @Query = N'
        select 
        us.user_id as userId,
        tblUsers.Display_Name as fullName,
        tblUsers.First_Name as firstName ,
        tblUsers.Last_Name as lastName ,
        tblUsers.user_name as userName,
        us.User_Status as userStatus,
        tblUsers.Email,
        qp.Updated_On as completionDate,
        qp.Timespent as timeSpent,
        qp.Identity_Result_Score as identityResultScore,
        qp.Identity_Result as identityResult,
        u.Display_Name as identityFullName,
        qp.Identity_Updated_On as identityUpdatedOn,
        qp.Modified_Result as modifiedResult,
        qsv.CorrectCount as correctQuestionCount,
        qsv.UserScore as score,
        qsv.UserScorePercentage as scorePercentage,
        qsv.QuestionTotalScore as totalScore,
        qsv.Result as status,
        '+IIF(@quizQuestionsCount is null ,'qsv.QuestionCount',@quizQuestionsCount)+' as totalQuestionCount,
        JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
		CASE WHEN qsv.AttemptNumber = 0
        THEN
        (
        select top 1 Number from 
        Numbers_View
        left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
        where Attempt_Number is null 
        ) ELSE
        qsv.AttemptNumber
        END as attemptCount,
		(select count(1) from Module_Audiences_Archive mau
		join Module_Activities_Mapping mam on mau.Module_ID=Mam.Module_ID
		where User_id=us.user_id and Archival_Type in (1,3)
		and Activity_Id=qsv.ActivityId)
		as resetCount,'
+
CASE WHEN @fetchParticipantAnswers = 1 THEN '(
        select
        Question_No as questionNo,
        is_Correct as isCorrect, 
        JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
        from
        Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
        FOR JSON PATH
        ) as quizAnswerDetails,' ELSE '' END + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'instructorName, batchName,') + @ColumnName + '
        from #tblQuizIds
        INNER JOIN QuizScore_Attempts_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
        INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
        left join 
        (
	        select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants
	        ' + IIF (@identityResultType != 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                AND @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants.Participant_User_Id', '') + '
	        UNION
	        select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants_Past_Attempts
	        ' + IIF (@identityResultType != 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              AND @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants_Past_Attempts.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants_Past_Attempts.Participant_User_Id', '') + '
        ) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
        inner join #tblUserDetails as us on qsv.UserId = us.User_Id
        INNER JOIN Users tblUsers ON tblUsers.User_Id = us.User_Id
        --JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
        ' + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') + '
        left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
        left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
        where qp.Participant_Status = 2 

        order by ' + IIF (1 = @ColumnEncrytpionEnabled, ' completionDate', ' tblUsers.user_name') + ',attemptCount
        ';
    EXECUTE (@Query);
END

GO
---- End of Script 9


CREATE OR ALTER PROCEDURE [dbo].[GetQuizAnalyticsByUser] @quizIds NVARCHAR(MAX),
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
                                                         @assessmentResultType INT = 0,
							 @searchStringForEncryption NVARCHAR (150)=NULL
AS
BEGIN

    --DROP TABLE IF EXISTS #tblUserDetails
    --DROP TABLE IF EXISTS #tblQuizIds
    --DROP TABLE IF EXISTS #tblAllowedUserIds
    --DROP TABLE IF EXISTS #tblIltBatchDetails

    CREATE TABLE #tblQuizIds (
        quizId INT
    );
    CREATE TABLE #tblIltBatchDetails (
        UserId         INT            ,
        batchName      NVARCHAR (1000),
        instructorName NVARCHAR (MAX) 
    );
    IF (@quizIds IS NOT NULL
        AND LEN(@quizIds) > 0)
        BEGIN
            INSERT INTO #tblQuizIds
            SELECT value
            FROM   string_split (@quizIds, ',');
        END
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @FilterQuery AS NVARCHAR (MAX);
    SET @FilterQuery = '';
    DECLARE @ColumnName AS NVARCHAR (MAX);
    DECLARE @TableColumns AS NVARCHAR (MAX);
    DECLARE @IdentityResultRange AS NVARCHAR (MAX);
    SET @IdentityResultRange = '';
    DECLARE @AssessmentResultRange AS NVARCHAR (MAX);
    SET @AssessmentResultRange = '';
    DECLARE @ColumnEncrytpionEnabled AS BIT;
    DECLARE @allowedDuration INT = NULL;
    DECLARE @quizQuestionsCount AS NVARCHAR (MAX);
	SET @quizQuestionsCount = (SELECT top 1 JSON_VALUE(Quiz_MetaData, '$.questionCount') FROM quizzes q join #tblQuizIds tq 
                            on tq.quizId = q.quiz_Id
                            WHERE Quiz_MetaData <> '' AND ISJSON(ISNULL(Quiz_MetaData,'{}')) = 1)
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    DECLARE @totalCountQuery AS NVARCHAR (MAX);
    DECLARE @isIltQuizActivity AS INT;

    SET @allowedDuration = (SELECT  top 1 JSON_VALUE(Quiz_Metadata, '$.allowedDuration') * 60 * 1000 FROM quizzes q 
                            join #tblQuizIds tq 
                            on tq.quizId = q.quiz_Id
                            WHERE ISJSON(Quiz_Metadata) = 1 
                            and Quiz_Metadata is not null
                            and JSON_VALUE(Quiz_Metadata, '$.allowedDuration') > 0)

    IF (@identityResultType = 1)
        BEGIN
            SET @IdentityResultRange = ' AND qp.Identity_Result_Score >= 0.7 ';
        END
    ELSE
        IF (@identityResultType = 2)
            BEGIN
                SET @IdentityResultRange = ' AND qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 ';
            END
        ELSE
            IF (@identityResultType = 3)
                BEGIN
                    SET @IdentityResultRange = ' AND qp.Identity_Result_Score < 0.5 ';
                END
    IF (@assessmentResultType = 1)
        BEGIN
            SET @AssessmentResultRange = ' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) ';
        END
    ELSE
        IF (@assessmentResultType = 2)
            BEGIN
                SET @AssessmentResultRange = ' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) ';
            END
        ELSE
            IF (@assessmentResultType = 3)
                BEGIN
                    SET @AssessmentResultRange = ' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) ';
                END
    IF EXISTS (SELECT Mapping_Type
               FROM   #tblQuizIds AS qid
                      INNER JOIN
                      Module_Activities_Mapping AS mam
                      ON mam.Activity_ID = qid.quizId
                         AND Mapping_Type IN (1, 2, 3))
        BEGIN
            SET @isIltQuizActivity = 1;
            IF @ColumnEncrytpionEnabled = 1
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     NULL AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name';
            ELSE
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     STRING_AGG(u.Display_Name, '', '') AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name';
            EXECUTE (@Query);
        END
    SELECT @ColumnName = ISNULL(@ColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    CREATE TABLE #tblUserDetails (
        User_Id     INT,
        User_Status INT
    );
    CREATE TABLE #tblAllowedUserIds (
        userId INT
    );
    INSERT INTO #tblAllowedUserIds
    SELECT User_Id
    FROM   dbo.GetAllowedUserIdsForAdminAccess(@adminUserId);
    DECLARE @allowedUserCount AS INT = (SELECT COUNT(userId)
                                        FROM   #tblAllowedUserIds);
    IF (@allowedUserCount = 0)
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT DISTINCT Participant_User_Id
            FROM   Quiz_Participants
                   INNER JOIN
                   #tblQuizIds
                   ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId;
        END
    IF (@isUDFFilterToBeApplied = 1
        AND @udfFilterJson IS NOT NULL)
       OR @searchText IS NOT NULL
       OR @searchStringForEncryption IS NOT NULL
        BEGIN
            CREATE TABLE #tblFilteredUserIds (
                User_Id INT
            );
            IF (ISNULL(@ColumnEncrytpionEnabled, 0) = 1)
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIdsForEncryptedDB @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchStringForEncryption, NULL, NULL, NULL;
                END
            ELSE
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIds @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchText, NULL, NULL, NULL;
                END
            SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)';
            SET @totalCountQuery = '(select @totalUserCount = COUNT(DISTINCT Participant_User_Id)
                                   from Quiz_Participants as qp
                                            JOIN #tblQuizIds on qp.Quiz_ID = #tblQuizIds.quizId
                                            JOIN #tblAllowedUserIds
                                                 on qp.Participant_User_Id = #tblAllowedUserIds.userId
                                            JOIN #tblFilteredUserIds
                                                 on qp.Participant_User_Id = #tblFilteredUserIds.User_Id
                                            left join Learner_Activity_Completion as lac
                                                 on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
                                   where Participant_Status = 2' + @IdentityResultRange + @AssessmentResultRange + ' )';
            EXECUTE sp_executesql @totalCountQuery, N'@totalUserCount int output', @totalUserCount OUTPUT;
        END
    ELSE
        BEGIN
            SET @totalCountQuery = '(select @totalUserCount = COUNT(DISTINCT Participant_User_Id)
                                   from Quiz_Participants as qp
                                            JOIN #tblQuizIds on qp.Quiz_ID = #tblQuizIds.quizId
                                            left join Learner_Activity_Completion as lac
                                                 on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
                                   where Participant_Status = 2' + @IdentityResultRange + @AssessmentResultRange + ' )';
            EXECUTE sp_executesql @totalCountQuery, N'@totalUserCount int output', @totalUserCount OUTPUT;
        END
    SET @Query = N'
                insert into #tblUserDetails
                select 
                Users.User_Id,
                User_Status
                from Users
                where Users.User_Id in
                (
                select Participant_User_Id from Quiz_Participants
                JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
                JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                where Participant_Status = 2
                )' + @FilterQuery 
    EXECUTE (@Query);
--'IIF(qp.Timespent is NULL,(qsv.QuestionCount * 120000),qp.Timespent)' add for handling null value in Quiz_Participants timeSpent 

    SET @Query = N'
                select 
                qsv.ActivityId as quizId,
                us.user_id as userId,
                users.Display_Name as fullName,
                users.First_Name as firstName ,
                users.Last_Name as lastName ,
                users.user_name as userName,
                us.User_Status as userStatus,
                users.Email,
                qp.Updated_On as completionDate,
                '+IIF(@allowedDuration is null, 'ISNULL(qp.Timespent, qsv.QuestionCount * 120000)', 'IIF('+cast(@allowedDuration as varchar(100))  +' < ISNULL(qp.Timespent, qsv.QuestionCount * 120000), '+ cast(@allowedDuration as varchar(100)) +', ISNULL(qp.Timespent, qsv.QuestionCount * 120000))') +' as timeSpent,
                qp.Identity_Result_Score as identityResultScore,
                qp.Identity_Result as identityResult,
                u.Display_Name as identityFullName,
                qp.Identity_Updated_On as identityUpdatedOn,
                qp.Modified_Result as modifiedResult,
                qsv.CorrectCount as correctQuestionCount,
                qsv.UserScore as score,
                qsv.UserScorePercentage as scorePercentage,
                qsv.QuestionTotalScore as totalScore,
                qsv.Result as status,
                '+IIF(@quizQuestionsCount is null ,'qsv.QuestionCount',@quizQuestionsCount)+' as totalQuestionCount,
                JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
                (
                select count(1)+1 from Quiz_Participants_Past_Attempts
                JOIN #tblQuizIds on Quiz_Participants_Past_Attempts.Quiz_ID = #tblQuizIds.quizId
                JOIN #tblAllowedUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblAllowedUserIds.userId
                where Participant_User_Id = us.user_id
                ) as attemptCount,
				(select count(1) from Module_Audiences_Archive mau
				join Module_Activities_Mapping mam on mau.Module_ID=Mam.Module_ID
				where User_id=us.user_id and Archival_Type in (1,3)
				and Activity_Id=qsv.ActivityId)
				as resetCount,'
		   + CASE WHEN @fetchParticipantAnswers = 1 THEN '(
                        select
                        Question_No as questionNo,
                        is_Correct as isCorrect, 
                        JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
                        from
                        Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
                        FOR JSON PATH
                        ) as quizAnswerDetails,' ELSE '' END + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'instructorName, batchName,') + @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
inner join Users as users on users.User_Id = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
' + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') + '
left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
left join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
where qp.Participant_Status = 2 ' + @IdentityResultRange + @AssessmentResultRange + +' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' qp.Quiz_ID', ' users.Display_Name')
 + CASE WHEN @isPaginated = 1 THEN  ' OFFSET ' + CAST (@offSet AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY ' ELSE '' END + ''; 
EXECUTE (@Query);
END
GO
---- End of Script 10


CREATE OR ALTER PROCEDURE [dbo].[GetTeamsForUser]

    @userId INT,
    @teamStatus NVARCHAR (100),
	@offset INT,
	@fetchCount INT,  
	@searchText NVARCHAR(MAX),
    @fetchContentAssignmentTeams BIT
AS
BEGIN
	DECLARE 
        @canFilterByMyTeam BIT = 0,
        @canFilterByOtherTeam BIT = 0,
        @canFilterByPendingCount BIT = 0,
		@Member_Status_Invited INT = 1,
		@Member_Status_Enrolled INT = 2,
		@Member_Status_Rejected INT = 3,
		@Member_Status_Unenrolled INT = 4,
		@Member_Status_Requested INT = 5
		
    --  DROP TABLE IF EXISTS #tblTeamStatus
	--  DROP TABLE IF EXISTS #tblAllowedUserIds
	--  DROP TABLE IF EXISTS #enrolledTeamMembersCount

    CREATE TABLE #tblTeamStatus
    (
        teamStatus INT
    );

	CREATE TABLE #enrolledTeamMembersCount
	(
		enrolledCount INT,
		teamId INT
	);

    CREATE TABLE #tblAllowedUserIds
    (
        User_Id INT
    );


    INSERT INTO #tblAllowedUserIds
        SELECT 
            User_Id 
        FROM dbo.GetAllowedUserIdsForAdminAccess(@userId)


	DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds)
	DECLARE @likeSearch NVARCHAR(150)= '%' + @searchText + '%'

		
	DECLARE @enrolledQuery NVARCHAR(MAX) = N'SELECT 
												COUNT(Tm.Team_Id),Tm.Team_id
											 FROM Team_Members Tm '
											 +IIF(@allowedUserIdsForAdminAccessCount > 0,'JOIN #tblAllowedUserIds t ON t.User_Id = Tm.Member_Id ',' ')+
											 'WHERE Tm.Member_Status=' + cast(@Member_Status_Enrolled as varchar(10))+ '
											  GROUP By Tm.Team_Id'

	INSERT INTO #enrolledTeamMembersCount
		EXEC(@enrolledQuery)

    INSERT INTO #tblTeamStatus
        SELECT value FROM OPENJSON(@teamStatus)

    SET @canFilterByMyTeam = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 1) THEN 1 ELSE 0 END)
    SET @canFilterByOtherTeam = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 2) THEN 1 ELSE 0 END)
    SET @canFilterByPendingCount = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 3) THEN 1 ELSE 0 END)
    
    DECLARE @Query NVARCHAR(MAX)=N'SELECT
	(
		(SELECT 
			COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND ' + cast(@canFilterByMyTeam as varchar(10))+ ' = 1
		AND (T.Team_Name like '''+CAST(@likeSearch as NVARCHAR(150))+''')
		AND  ((T.Created_By = ' + cast(@userId as varchar(10))+ '  OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = ' + cast(@userId as varchar(10))+ ' AND Member_Status =' + cast(@Member_Status_Enrolled as varchar(10))+ ' AND ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0)))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))'
		+
        IIF((@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0)) ,
        '+(SELECT 
			COUNT(Team_Id)  
		FROM Teams T 
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND ' + cast(@canFilterByOtherTeam as varchar(10))+ ' = 1
		AND (T.Team_Name like '''+CAST(@likeSearch as NVARCHAR(150))+''')
		AND  ( T.Team_Type = 1 AND T.Created_By <> ' + cast(@userId as varchar(10))+ ' AND ((( ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = ' + cast(@userId as varchar(10))+ ' AND(Member_Status = ' + cast(@Member_Status_Enrolled as varchar(10))+ ' OR Member_Status = ' + cast(@Member_Status_Rejected as varchar(10))+ ')))) OR ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))'
        ,
		'')
		+
		IIF((@canFilterByMyTeam = 0 AND @canFilterByPendingCount = 1),
		'+(SELECT 
	        COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( (T.Created_By = ' + cast(@userId as varchar(10))+ ' AND EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = ' + cast(@Member_Status_Requested as varchar(10))+ ')))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))',
		'')
		+
	')'

	EXEC(@Query)

    SELECT 
        COUNT(Team_Id)  
    FROM Teams T  
    WHERE T.Is_Disabled = 0  
    AND ISJSON(T.Team_Metadata) =1
	AND  ((T.Created_By = @userId OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND Member_Status =@Member_Status_Enrolled AND @fetchContentAssignmentTeams = 0)))
	AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	
	IF (@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0))
	BEGIN
		SELECT 
			COUNT(Team_Id)  
		FROM Teams T 
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( T.Team_Type = 1 AND T.Created_By <> @userId AND (@fetchContentAssignmentTeams = 1 OR (@fetchContentAssignmentTeams = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND(Member_Status = @Member_Status_Enrolled OR Member_Status = @Member_Status_Rejected)))))
		AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	END
	ELSE
	BEGIN
		SELECT 0
	END
  	
	IF (@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0))
	BEGIN
		SELECT 
	        COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( (T.Created_By = @userId AND EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested)))
		AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	END
	ELSE
	BEGIN
		SELECT 0
	END
  	
    SELECT
        T.Team_Id teamId,T.Team_Type teamType,T.Team_Name teamName,
        T.Team_Description teamDescription,T.Team_Image_URL teamImageUrl,
        T.Created_By teamCreatedBy,T.Is_Disabled isDisabled, T.Team_Metadata teamMetadata ,
        ISNULL(tc.enrolledCount, 0) enrolledTeamMemberCount ,
        (CASE WHEN T.Created_By = @userId THEN (SELECT COUNT(1) FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested) ELSE 0 END) membershipApprovalPendingRequestCount 
    FROM Teams T
	LEFT JOIN #enrolledTeamMembersCount tc ON tc.teamId = T.team_Id
    WHERE
    T.Is_Disabled = 0
    AND (@searchText is null OR T.Team_Name like '%'+@searchText+'%')
	AND ISJSON(T.Team_Metadata) =1
	AND 1 = (CASE 
                WHEN @canFilterByMyTeam = 1
                    AND (T.Created_By = @userId OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND Member_Status = @Member_Status_Enrolled AND @fetchContentAssignmentTeams = 0)) 
                    AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1 
                WHEN @canFilterByOtherTeam = 1 
				     AND ((@allowedUserIdsForAdminAccessCount = 0 OR @fetchContentAssignmentTeams = 0))
                     AND  ( T.Team_Type = 1 AND T.Created_By <> @userId AND (@fetchContentAssignmentTeams = 1 OR (@fetchContentAssignmentTeams = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND(Member_Status = @Member_Status_Enrolled OR Member_Status = @Member_Status_Rejected)))))
					 AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1
                WHEN @canFilterByPendingCount = 1 
				     AND ((@allowedUserIdsForAdminAccessCount = 0 OR @fetchContentAssignmentTeams = 0))
                     AND ( (T.Created_By = @userId AND EXISTS (SELECT TM.Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested))) 
                     AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1
                ELSE 0
            END)
    ORDER BY T.Team_name DESC
    OFFSET @offset ROWS FETCH NEXT ISNULL(@fetchCount,20000) ROWS ONLY
END

GO
---- End of Script 11


/****** Object:  StoredProcedure [dbo].[GetUserDetails]    Script Date: 22-08-2022 5.37.54 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT,
	@fetchAllowedViews BIT = 0,
	@userStatus NVARCHAR(max) = '[1,2,3,4]',
	@includeDeletedUser BIT = 0,
	@includeManagerDetail BIT = 1,
	@includeDates BIT = 1,
	@includePreferredLanguage BIT = 1,
	@timezoneOffsetInMins INT = 0,
	@includeUserId BIT = 0
AS
BEGIN

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblDeletedUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblUserStatusLog
--DROP TABLE IF EXISTS #tblUserManagerSummary
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblUserManagers
--DROP TABLE IF EXISTS #tblUserSessions

CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserStatusLog
(
User_Id INT,
Deactivation_on DATETIME
)

CREATE TABLE #tblUserManagerSummary
(
User_Id INT
)

CREATE TABLE #tblUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblUserIds ON #tblUserIds (User_Id);

CREATE TABLE #tblUserManagers
(
User_Id INT,
Manager_Id INT,
Manager_Type_Id INT,
Updated_On DateTime
)

CREATE TABLE #tblUserSessions
(
User_Id INT,
Login_Time NVARCHAR(50)
)
    DECLARE @UdfHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerTableColumns AS NVARCHAR (MAX) = NULL;
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @DeletedUsersQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @includeDeactivatedOn AS BIT = NULL;
    DECLARE @capturePreferredLanguage AS NVARCHAR (10) = NULL;
    DECLARE @columnEncryptionEnabled AS BIT = NULL;
    SET @columnEncryptionEnabled = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
IF @fetchAllowedViews = 1
BEGIN
	SET @Query = N'
	insert into #tblUserContext
	select	
	Users.User_Id,
	STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
	from OPENJSON(User_Contexts,''$'') 
	inner join UserContext_View on value = User_Context_Id
	FOR XML PATH('''')), 1, 1, '''')
	FROM Users
	where ISJSON(User_Contexts) = 1 '
	 + IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','')

	EXEC(@Query)	
END


IF @includeDeletedUser = 1
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id FROM Users_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserManagers
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id 
	UNION
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions_DELETED 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'

	EXEC(@Query)
END
ELSE
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'
	

	EXEC(@Query)
END
    SET @capturePreferredLanguage = (SELECT JSON_VALUE(Setting_Value, '$.clientDefaults.capturePreferredLanguage')
                                     FROM   Application_settings
                                     WHERE  Setting_Id = 42);
    SELECT @UdfHeaderColumnName = ISNULL(@UdfHeaderColumnName + ',', '') + udfHeaderColumnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS udfHeaderColumnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    IF (@includeManagerDetail = 1)
        BEGIN
            SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' (Manager Type)]' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' User Id (Manager Type)]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnName = ISNULL(@ManagerColumnName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT Manager_Type_Name AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnUserName = ISNULL(@ManagerColumnUserName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT CONCAT(Manager_Type_Name, ' ', 'User Id') AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnUserIds;
            SELECT @ManagerTableColumns = ISNULL(@ManagerTableColumns + ', ', '') + columnName
            FROM   (SELECT DISTINCT QUOTENAME(Manager_Type_Name + ' User_Id') + ' VARCHAR(1000)' AS columnName,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SET @Query = 'ALTER TABLE #tblUserManagerSummary ADD ' + @ManagerTableColumns;
            EXECUTE (@Query);
            SET @Query = N'
		insert into #tblUserManagerSummary
		Select p1.User_Id, ' + @ManagerColumnName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 User_Id from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblUserIds
			inner join Users on #tblUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		';
EXEC(@Query)

IF @includeDeletedUser = 1
BEGIN
	SET @Query =
		N'
			insert into #tblUserManagerSummary
			Select p1.User_Id, ' + @ManagerColumnName + ' from
			(select * from
			(
				select 
				Users_Deleted.User_Id,
				Manager_Type_Name as Manager_Type_Name,		
				(
					select top 1 User_Id from Users
					where User_Id = #tblUserManagers.Manager_Id
				) as Manager_Name
				from #tblUserIds
				inner join Users_Deleted on #tblUserIds.User_Id = Users_Deleted.User_Id 
				left join #tblUserManagers on Users_Deleted.User_Id = #tblUserManagers.User_Id
				left join Manager_Type_Definitions on #tblUserManagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
			) as PivotTable) as p1
			';
                    EXECUTE (@Query);
                END
        END
    DECLARE @allowedUserIdsForAdminAccessCount AS INT = NULL;
    SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id)
                                              FROM   GetAllowedUserIdsForAdminAccess(@adminUserId));
    IF @allowedUserIdsForAdminAccessCount > 0
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT User_Id
            FROM   GetAllowedUserIdsForAdminAccess(@adminUserId);
            IF NOT EXISTS (SELECT User_Id
                           FROM   #tblAllowedUserIds
                           WHERE  User_Id = @adminUserId)
                BEGIN
                    INSERT  INTO #tblAllowedUserIds (User_Id)
                    VALUES                         (@adminUserId);
                END
        END
    IF EXISTS (SELECT value
               FROM   OPENJSON (@userStatus)
               WHERE  value IN (2, 3))
        BEGIN
            SET @Query = N'
	insert into #tblUserStatusLog 
	select User_Id,max(Changed_On) from users_status_log 
	where New_User_Status in (2,3) 
	' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '') + '
	group by User_Id
	';
            EXECUTE (@Query);
            SET @includeDeactivatedOn = 1;
        END
    IF @includeDeletedUser = 1
        BEGIN
            SET @includeDeactivatedOn = 1;
            CREATE TABLE #tblDeletedUserContext (
                User_Id            INT           ,
                User_Context_Names NVARCHAR (200)
            );
            IF @fetchAllowedViews = 1
                BEGIN
                    SET @DeletedUsersQuery = N'
			insert into #tblDeletedUserContext
			select	
			Users_Deleted.User_Id,
			STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
			from OPENJSON(User_Contexts,''$'') 
			inner join UserContext_View on value = User_Context_Id
			FOR XML PATH('''')), 1, 1, '''')
			FROM Users_Deleted
			where ISJSON(User_Contexts) = 1 ' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '');
                    EXECUTE (@DeletedUsersQuery);
                END
            SET @DeletedUsersQuery = N'
	select 
    '+ IIF(@includeUserId = 1, 'Users_Deleted.User_Id as [Id],', '') +'
	Display_Name as [User Name],
	First_Name as [First Name],
	Last_Name as [Last Name],
	Users_Deleted.User_Name as [User Id],
	Email as [User Email],
	Mobile_Number as [Mobile Number],
	''Deleted'' as Status,
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Created On],
	CAST(SWITCHOFFSET(Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Modified Date],
	CAST(SWITCHOFFSET(Login_Time,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
                                                                                                                                                                                                                                                                                                                                                                                       AND @includePreferredLanguage = 1, 'case when User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName + '
	from Users_Deleted
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblDeletedUserContext on Users_Deleted.User_Id = #tblDeletedUserContext.User_Id', '') + '
	' + IIF (@includeManagerDetail = 1, ' left join #tblUserManagerSummary on Users_Deleted.User_Id = #tblUserManagerSummary.User_Id ', '') + 'left join UDF_Summary on Users_Deleted.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users_Deleted.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users_Deleted.User_Preferred_language = Constants_Language.Disprz_Language_code
	where Users_Deleted.User_Id in (' + ISNULL(@userIds, 'Users_Deleted.User_Id') + ') and 
	(
		' + CAST (@allowedUserIdsForAdminAccessCount AS VARCHAR (20)) + ' = 0
		OR
		Users_Deleted.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) ';
        END
    IF @userStatus IS NOT NULL
        BEGIN
            SET @Query = N'
	select
	'+ IIF(@includeUserId = 1, 'Users.User_Id as [Id],', '') +'
	Users.Display_Name as [User Name],
	Users.First_Name as [First Name],
	Users.Last_Name as [Last Name],
	Users.User_Name as [User Id],
	Users.Email as [User Email],
	Users.Mobile_Number as [Mobile Number],
	case when Users.User_Status = 1 then ''Active'' when Users.User_Status = 2 then ''Inactive'' when Users.User_Status = 3 then ''Locked'' when Users.User_Status = 4 then ''Guest'' else ''Active'' end as Status,
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Users.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Created On],
	CAST(SWITCHOFFSET(Users.Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Modified Date],
	CAST(SWITCHOFFSET(Login_Time,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
			AND @includePreferredLanguage = 1, 'case when Users.User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDeactivatedOn = 1
            AND @includeDates = 1, 'case when Users.User_Status = 1 OR Users.User_Status = 4 then null when Users.User_Status = 2 OR Users.User_Status = 3 then Isnull(CAST(SWITCHOFFSET(Deactivation_on,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME), CAST(SWITCHOFFSET(Users.Updated_on,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)) else null end as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName + '
	from Users
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id', '') + '
	left join #tblUserManagerSummary on Users.User_Id = #tblUserManagerSummary.User_Id
	left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users.User_Preferred_language = Constants_Language.Disprz_Language_code
	left join #tblUserStatusLog on  Users.User_Id = #tblUserStatusLog.User_Id
	where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and
	(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) AND Users.User_Status in ( select value from openjson(''' + @userStatus + '''))
	' + IIF (@includeDeletedUser = 1, 'union ' + @DeletedUsersQuery + '', '') + '
	order by ' + IIF (@columnEncryptionEnabled = 1, 'CAST(SWITCHOFFSET(Users.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)', 'Users.Display_Name ');
            EXECUTE (@Query);
        END
    ELSE
        BEGIN
            IF @includeDeletedUser = 1
                BEGIN
                    SET @DeletedUsersQuery = @DeletedUsersQuery + ' order by ' + IIF (@columnEncryptionEnabled = 1, 'CAST(SWITCHOFFSET(Users_DELETED.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)', 'Users_Deleted.Display_Name ');
		    EXEC(@DeletedUsersQuery)
                END
        END
END

GO
---- End of Script 12

IF COL_LENGTH('Evaluation_Audiences', 'Feedback_Skills_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].Evaluation_Audiences
            ADD Feedback_Skills_Score NVARCHAR(MAX)
    END
GO

IF COL_LENGTH('Evaluation_Audiences_Deleted', 'Feedback_Skills_Score') IS NULL
    BEGIN
        ALTER TABLE [dbo].Evaluation_Audiences_Deleted
            ADD Feedback_Skills_Score NVARCHAR(MAX)
    END
GO

---- End of Script 13

UPDATE EA
SET EA.Feedback_Skills_Score = S.feedbackSkillsScore
FROM Evaluation_Audiences EA
JOIN Evaluations E ON E.Evaluation_Id = EA.Evaluation_Id AND E.Evaluation_Type = 2
OUTER APPLY 
    (
    SELECT 
        (SELECT 
            EQ.Evaluation_Skill_Id AS skillId, dbo.SkillScoring_Get360AssessmentsScoreForUserSkill(EA.Evaluatee_User_Id, EQ.Evaluation_Skill_Id, ISNULL(EA.Evaluation_Id, 0), ISNULL(EA.Evaluation_Run_Id, 0)) AS score
        FROM Evaluation_Questions EQ 
        JOIN Evaluations E ON E.Evaluation_Id = EQ.Evaluation_Id AND E.Evaluation_Type = 2
        WHERE 
            EQ.Evaluation_Id = EA.Evaluation_Id 
        GROUP BY EQ.Evaluation_Skill_Id
        FOR JSON PATH) AS feedbackSkillsScore
    ) S
WHERE 
    EA.Evaluation_Status = 1
GO

---- End of Script 14

IF COL_LENGTH('Journey_User_Summary', 'Learning_Items_Started') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_User_Summary]
            ADD Learning_Items_Started INT NULL
    END
GO
---- End of Script 15


--DROP TABLE IF EXISTS #tblEvalutors

CREATE TABLE #tblEvalutors
(
	evaluatorId INT,
	assignmentId INT,
	userId INT
)

INSERT INTO #tblEvalutors
    SELECT 
        um.Manager_Id,ass.Assignment_Id,ap.Participant_User_Id 
    FROM Activities a
    JOIN  Assignments ass ON a.Activity_Id = ass.Assignment_Id
    JOIN Assignment_participants ap ON ap.Assignment_Id = ass.Assignment_Id
    JOIN user_managers um ON um.User_Id = ap.Participant_User_Id
    WHERE ISJSON(a.Activity_Meta_Information) = 1
    AND JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType') = um.Manager_Type_Id

INSERT INTO #tblEvalutors
    SELECT 
        e.VALUE,ass.Assignment_Id,ap.Participant_User_Id 
    FROM Activities a
    JOIN  Assignments ass ON a.Activity_Id = ass.Assignment_Id
    JOIN Assignment_participants ap ON ap.Assignment_Id = ass.Assignment_Id
    CROSS APPLY OPENJSON(a.Activity_Meta_Information,'$.evaluators')e
    WHERE ISJSON(a.Activity_Meta_Information) = 1

INSERT INTO #tblEvalutors
    SELECT 
        m.Module_Author,ass.Assignment_Id,ap.Participant_User_Id 
    FROM Activities a
    JOIN Module_Activities_mapping mam ON mam.Activity_Id=a.Activity_Id
    JOIN Modules m ON m.Module_Id = mam.Module_id
    JOIN  Assignments ass ON a.Activity_Id = ass.Assignment_Id
    JOIN Assignment_participants ap ON ap.Assignment_Id = ass.Assignment_Id
    WHERE ISJSON(a.Activity_Meta_Information) = 1

;WITH NewParticipantMeta AS (
	SELECT
		assignmentId,
		userId,
		CONCAT( '[',REPLACE(REPLACE(ap.Participant_Metadata, '[', ''), ']', ''),
		ISNULL(
			(SELECT ',' +
			(
				SELECT evaluatorId AS evaluatorId,
					CAST(0 AS BIT) AS isEvaluated
				FROM #tblEvalutors AS tblE
				WHERE tblE.assignmentId = a.assignmentId 
				AND tblE.userId = a.userId
				AND NOT EXISTS (
					SELECT 1
					FROM OPENJSON(ap.Participant_Metadata)
					WHERE JSON_VALUE(value, '$.evaluatorId') = CAST(tblE.evaluatorId AS NVARCHAR(MAX))
				)
				FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
			)),''),']' )AS newMetadata
	FROM #tblEvalutors a
	JOIN Assignment_Participants ap ON a.assignmentId=ap.Assignment_Id  AND a.userId=ap.Participant_User_Id 
	GROUP BY a.assignmentId,a.userId,ap.Participant_Metadata
)
UPDATE ap
	SET ap.Participant_Metadata = np.newMetadata
FROM Assignment_Participants ap
JOIN NewParticipantMeta np ON ap.Assignment_Id=np.assignmentId and ap.participant_user_id=np.userId

GO
---- End of Script 16
