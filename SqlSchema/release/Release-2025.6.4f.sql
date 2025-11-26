

CREATE OR ALTER PROCEDURE Evaluations_UpdateEvaluationAggregations
	@evaluationId INT,
	@evaluationRunId INT,
	@evaluatorUserId INT
AS
BEGIN

DROP TABLE IF EXISTS  #tbl_Responses;
DECLARE @EVALUATION_TYPE__MODULE INT = 1,
        @EVALUATION_TYPE__360 INT = 2,
        @EVALUATION_TYPE__STANDALONE INT = 3,
        @EVALUTION_TYPE__JOURNEY INT = 4,
        @EVALUATION_TYPE__OJT INT = 5;
DECLARE @AGGREGATION_TYPE__COUNT INT = 1,
    @AGGREGATION_TYPE__SUM INT = 2,
    @AGGREGATION_TYPE__AVG INT = 3;


--Fetching responses for the audience record
CREATE TABLE #tbl_Responses 
(
	Evaluation_Id int null,
	Evaluation_Run_Id int null,
	Evaluator_User_Id int null,
	Evaluation_Question_Id int null, 
	Evaluation_Question_Type int null,
	External_Question_Id NVARCHAR(100) null,
	Points int null,
    Yes_Or_No int null, 
	Choice nvarchar(max)  
)

INSERT into #tbl_Responses
  SELECT
    ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, EQ.Evaluation_Question_Type, ER.External_Question_Id, ER.Points,
    ER.Yes_Or_No, ER.Choice
  FROM Evaluation_Responses ER
  INNER JOIN Evaluation_Audiences EA
    ON ER.Evaluation_Id = EA.Evaluation_Id 
    AND ER.Evaluation_Run_Id = EA.Evaluation_Run_Id
    AND ER.Evaluator_User_Id = EA.Evaluator_User_Id
	AND EA.Evaluation_Id = @evaluationId
	AND EA.Evaluation_Run_Id = @evaluationRunId
	AND EA.Evaluator_User_Id = @evaluatorUserId
  INNER JOIN Evaluations E
    ON E.Evaluation_Id = EA.Evaluation_Id
  INNER JOIN Evaluation_Questions EQ
	ON ER.Evaluation_Question_Id = EQ.Evaluation_Question_Id
  WHERE
    -- including OJT type also to support partial save
    -- including 360 feedback for lxp essentials(only for proficiency scale questions)
     (E.Evaluation_Type = @EVALUATION_TYPE__OJT
      AND EA.Evaluation_Status = 7)
    OR (E.Evaluation_Type IN (@EVALUATION_TYPE__MODULE, @EVALUATION_TYPE__STANDALONE,@EVALUTION_TYPE__JOURNEY)
      AND EA.Evaluation_Status = 1 )
    OR (E.Evaluation_Type = @EVALUATION_TYPE__360
      AND EA.Evaluation_Status = 1 
      AND EXISTS (SELECT 1 FROM [dbo].[Evaluation_Questions]
        WHERE Evaluation_Question_Type = 3 AND Evaluation_Question_Sub_Type = 10));



--Update Aggregate_Value for each question
with ResponsesCTE
as
(
SELECT
    ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, ER.External_Question_Id,
	Count(ER.Evaluation_Id) as NewEvaluationCount,  Sum(ISNULL(ER.Points,0)) as NewEvaluationSum
  FROM #tbl_Responses ER
  		group by ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, ER.External_Question_Id
),
ExistingAggregationValuesCTE
as
(
	SELECT 
		Evaluation_Id,
		Evaluation_Question_Id,
		External_Question_Id,
		Evaluation_Run_Id,
		isnull(sum([1]),0) as ExistingCount, 
		isnull(sum([2]),0) as ExistingSum
	FROM Evaluation_Aggregations 
	PIVOT (Sum(Aggregation_Value) 
		   FOR Aggregation_Type in ([1],[2])) AS pvt
    WHERE Evaluation_Id = @evaluationId
	group by Evaluation_Id, Evaluation_Question_Id,  External_Question_Id, Evaluation_Run_Id
),
FinalAggregationCTE
as
(
select 
	eavCTE.Evaluation_Id,
	eavCTE.Evaluation_Question_Id,
	eavCTE.External_Question_Id,
	eavCTE.Evaluation_Run_Id,
	eavCTE.ExistingCount + rCTE.NewEvaluationCount as FinalEvaluationCount,
	eavCTE.ExistingSum + rCTE.NewEvaluationSum as FinalEvaluationSum,
	(case 
	when (eavCTE.ExistingCount + rCTE.NewEvaluationCount) = 0 then 0
	else (eavCTE.ExistingSum + rCTE.NewEvaluationSum)/(eavCTE.ExistingCount + rCTE.NewEvaluationCount) 
	end) as FinalEvaluationAvg
FROM ExistingAggregationValuesCTE eavCTE
join ResponsesCTE rCTE on rCTE.Evaluation_Id  = eavCTE.Evaluation_Id
    AND (eavCTE.Evaluation_Run_Id = rCTE.Evaluation_Run_Id)
    AND (eavCTE.Evaluation_Question_Id = rCTE.Evaluation_Question_Id)
    AND (eavCTE.External_Question_Id = rCTE.External_Question_Id OR rCTE.External_Question_Id IS NULL)
)

UPDATE EA
    SET Updated_On = GETUTCDATE(),
    Aggregation_Value =  (case 
		when EA.Aggregation_Type = @AGGREGATION_TYPE__COUNT then aggCTE.FinalEvaluationCount
		when EA.Aggregation_Type = @AGGREGATION_TYPE__SUM then aggCTE.FinalEvaluationSum
		when EA.Aggregation_Type = @AGGREGATION_TYPE__AVG then aggCTE.FinalEvaluationAvg
		end) 
	from Evaluation_Aggregations EA
	join FinalAggregationCTE aggCTE on EA.Evaluation_Id  = aggCTE.Evaluation_Id
    AND ((EA.Evaluation_Run_Id = aggCTE.Evaluation_Run_Id)  OR aggCTE.Evaluation_Run_Id IS NULL)
    AND ((EA.Evaluation_Question_Id = aggCTE.Evaluation_Question_Id) OR aggCTE.Evaluation_Question_Id IS NULL)
    AND ((EA.External_Question_Id = aggCTE.External_Question_Id) OR aggCTE.External_Question_Id IS NULL)
	


--Update Choices column for analytics 
UPDATE EA
SET Choices = (
  SELECT [label],
    CASE 
      WHEN Evaluation_Question_Type = 1 AND [label] = CAST(tbr.Points AS VARCHAR(5)) THEN aggregateValue + 1
      WHEN Evaluation_Question_Type = 2 AND [label] = 'yes' AND tbr.Yes_Or_No = 1 THEN aggregateValue + 1
      WHEN Evaluation_Question_Type = 2 AND [label] = 'no' AND tbr.Yes_Or_No = 0 THEN aggregateValue + 1
      WHEN Evaluation_Question_Type = 3 AND (
            ([label] = tbr.Choice)
            OR (
                EXISTS
                ( SELECT [value]
                  FROM OPENJSON(IIF(LEN(tbr.Choice) > 0 AND ISJSON(tbr.Choice) = 1, tbr.Choice, '[]'))
                  WHERE [value] = [label]
                ) 
            )
          ) THEN aggregateValue + 1
      ELSE aggregateValue
    END AS aggregateValue
  FROM OPENJSON(ea.Choices)
  WITH
  (
    [label] NVARCHAR(300) '$.label',
    aggregateValue DECIMAL '$.aggregateValue'
  )
  FOR JSON PATH
)
FROM Evaluation_Aggregations EA
JOIN #tbl_Responses tbr ON 
	   (ea.Evaluation_Question_Id = tbr.Evaluation_Question_Id OR tbr.Evaluation_Question_Id IS NULL)
      AND (ea.External_Question_Id = tbr.External_Question_Id OR tbr.External_Question_Id IS NULL)
WHERE
  ea.Evaluation_Id = @evaluationId
  AND (ea.Evaluation_Run_Id = @evaluationRunId OR ea.Evaluation_Run_Id IS NULL)
  AND ea.Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)

END
---- End of Script 1


CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsert_Evaluation_Responses] ON [dbo].[Evaluation_Responses]
FOR INSERT
AS  

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;
DECLARE @evaluationQuestionId INT;
DECLARE @externalQuestionId NVARCHAR(100);
DECLARE @points INT;
DECLARE @yesOrNo BIT;
DECLARE @choice NVARCHAR(MAX);
DECLARE @EVALUTION_TYPE__MODULE INT = 1,
        @EVALUTION_TYPE__STANDALONE INT = 3,
        @EVALUTION_TYPE__OJT INT = 5,
		@EVALUTION_TYPE__JOURNEY INT = 4;

DECLARE evaluation_responses_insert_trg_cursor CURSOR LOCAL FOR 
SELECT 
	INSERTED.Evaluation_Id, INSERTED.Evaluation_Run_Id, INSERTED.Evaluator_User_Id, 
	INSERTED.Evaluation_Question_Id, INSERTED.External_Question_Id, INSERTED.Points,
	INSERTED.Yes_Or_No, INSERTED.Choice 
FROM INSERTED
JOIN Evaluations E ON E.Evaluation_Id = INSERTED.Evaluation_Id
WHERE
 -- restricting OJT checkpoints here to support partial save
	E.Evaluation_Type not in (@EVALUTION_TYPE__MODULE,@EVALUTION_TYPE__STANDALONE,@EVALUTION_TYPE__OJT,@EVALUTION_TYPE__JOURNEY)

OPEN evaluation_responses_insert_trg_cursor  
FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

WHILE @@FETCH_STATUS = 0  
BEGIN
	DECLARE @count INT = null
	DECLARE @sum DECIMAL = null
	DECLARE @choices NVARCHAR(MAX) = null
	DECLARE @questionType INT = null

	select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


	-- Count Aggregation for NULL
	IF @questionType != 1 or (@questionType = 1 and @points is not null)
	Begin
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 1

		-- SUM Aggregation  for NULL
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 2

		-- AVG Aggregation for NULL
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 3
	End

		IF @evaluationRunId IS NOT NULL
		BEGIN 
			-- Count Aggregation
			IF @questionType != 1 or (@questionType = 1 and @points is not null)
			Begin
				UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
				where
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 1		

				-- SUM Aggregation
				UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
				where 
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 2

				-- AVG Aggregation
				UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
				where 
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 3
			End
		END

		-- Updating Choices for COUNT
		IF @questionType = 1
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = cast(@points as varchar(5)) then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			),
			Updated_On = GETUTCDATE()
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 2
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = 'yes' and @yesOrNo = 1 then aggregateValue + 1 
				when label = 'no' and @yesOrNo = 0 then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			),
			Updated_On = GETUTCDATE()
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 3
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when 
					label = @choice 
					or
					(
						ISJSON(@choice) = 1
						and 
						exists
						(
							select 
							[value]
							from
							OPENJSON(@choice)
							where [value] = label
						)
					)
				then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(300) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			),
			Updated_On = GETUTCDATE()
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END

	FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
END

CLOSE evaluation_responses_insert_trg_cursor  
DEALLOCATE evaluation_responses_insert_trg_cursor 
GO
---- End of Script 2


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER PROCEDURE [dbo].[UpdateSessionsParticipationLogs]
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
			attendance INT,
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
			SELECT value FROM OPENJSON(@sessionIds)

		INSERT INTO #tblAddtionalBatchLogs
			SELECT
				User_Id AS userId, batchId, attendance, comments, isByQrCode, scannedOn, sessionParticipationLog
				FROM Module_Audiences
				CROSS APPLY OPENJSON(Participation_Log,'$.additionalParticipationLogs')
				WITH
				(
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments',
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,
					batchId INT '$.batchId'
				)a WHERE Module_ID = @moduleId


		UPDATE adLog SET sessionParticipationLog =
				(
				SELECT
				a.sessionId,
				a.attendance,
				a.comments,
				a.isByQrCode,
				a.scannedOn,
				a.sessionParticipationLog
				FROM OPENJSON(sessionParticipationLog,'$')
				WITH
				(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments',
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' AS JSON
				)a
				WHERE a.sessionId NOT IN (SELECT sessionId FROM #tblSessionIds) AND batchId = adLog.batchId
		FOR JSON PATH
		) FROM #tblAddtionalBatchLogs adLog


		-- Updating Additional participation log with Temp table
		UPDATE ma SET Participation_Log =
		JSON_MODIFY(Participation_Log,'$.additionalParticipationLogs',
		(
			SELECT
			adLog.batchId,
			adLog.attendance,
			adLog.comments,
			adLog.isByQrCode,
			adLog.scannedOn,
			JSON_QUERY(adLog.sessionParticipationLog) AS sessionParticipationLog
			FROM #tblAddtionalBatchLogs adLog WHERE adLog.userId = User_Id
			FOR JSON PATH
		)
		) FROM Module_Audiences ma
		JOIN #tblAddtionalBatchLogs adLog ON adLog.userId = User_Id
		WHERE Module_ID = @moduleId

		-- Updating participation log
		UPDATE ma SET Participation_Log =
		JSON_MODIFY(Participation_Log,'$.sessionParticipationLog',
		(
			SELECT
			sessionId,
			attendance,
			comments,
			isByQrCode,
			scannedOn,
			sessionParticipationLog
			FROM
			OPENJSON(participation_log,'$.sessionParticipationLog')
			WITH
			(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments',
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog'
			)a
			WHERE a.sessionId NOT IN (SELECT sessionId FROM #tblSessionIds)
			FOR JSON PATH
		)
		) FROM Module_Audiences ma WHERE Module_ID = @moduleId

END
GO
---- End of Script 3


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
    
    
  DECLARE @userContext INT    
  DECLARE @userRoleName NVARCHAR(20)    
  SET @userContext = 2    
  SET @userRoleName = (SELECT DISTINCT TOP 1 User_Role_Name FROM User_Roles WHERE User_Role_Context_Id = 2)    
    
    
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

    INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level,Target_Proficiency_Level)       
    SELECT @skillId,User_Id,@userContext,0,GETUTCDATE(),@userRoleName,0,@targetProficiencyLevel FROM #tblUserIdsNotInSkillMapping tusm WHERE NOT EXISTS (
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
---- End of Script 4


CREATE OR ALTER   PROCEDURE [dbo].[GetDefaultSkillMappingDetails]
 @skillId INT = NULL, @userId INT = NULL, @searchText NVARCHAR(500) = NULL, @offset INT = NULL, @fetchCount INT = NULL, @mappingId INT = NULL
AS
BEGIN

DROP TABLE IF EXISTS #tblMappingDetails
DROP TABLE IF EXISTS  #tblEligibleUserIdsForMappingIds

CREATE TABLE #tblMappingDetails
(
    Id INT identity(1,1),
    Mapping_Id INT,
    Mapping_Name NVARCHAR(500),
    Udf_Criteria NVARCHAR(MAX)
)

  
CREATE TABLE #tblEligibleUserIdsForMappingIds (
    Mapping_Id INT,
    User_Id INT
)  

DECLARE @query NVARCHAR(MAX) = ''  
DECLARE @mappingIdCount INT  
DECLARE @mappingLoopCounter INT = 1  
DECLARE @currMappingId INT
DECLARE @udfCriteria NVARCHAR(MAX)
DECLARE @userFilterQuery NVARCHAR(MAX) = '';

SET @searchText =  REPLACE(@searchText,'''','''''')


IF @userId IS NOT NULL
BEGIN
    SET @userFilterQuery = N'  AND U.User_Id = '+CAST(@userId as varchar(20))
END

DECLARE @mappingDetailsQuery NVARCHAR(MAX) = N'
    INSERT INTO #tblMappingDetails
    SELECT 
        UDFSM.Mapping_Id AS MappingId, 
        UDFSM.Mapping_Name  AS MappingName, 
        UDF.udfRestrictions AS UdfCriteria
    FROM
        User_Defined_Fields_Skills_Mapping UDFSM
    OUTER APPLY
    (
        SELECT 
            (
                SELECT 
                    UMFVA.Field_Id AS fieldId,
                    OMDD.Field_Name AS FieldName,
                    UMFVA.List_Item_Id AS listItemId,
                    UDFLM.List_Item_Value as ListItemName
                FROM 
                    UDFS_Mapping_Field_Value_Associations UMFVA		 
                LEFT JOIN Organisation_Meta_Data_Definitions OMDD 
                    ON UMFVA.Field_Id = OMDD.Field_ID
                LEFT JOIN User_Defined_Fields_List_Master UDFLM 
                    ON UDFLM.List_Item_Id = UMFVA.List_Item_Id 
                    AND UDFLM.Field_Id = UMFVA.Field_Id
                WHERE UMFVA.Mapping_Id = UDFSM.Mapping_Id
                ORDER BY FieldName ASC, ListItemName ASC
                FOR JSON PATH
            )
        AS udfRestrictions
    ) as UDF
    OUTER APPLY (
        SELECT 
            STRING_AGG(CONCAT(FieldName, '': '', ListItemNames), '' '') AS value
        FROM (
            SELECT 
                FieldName,
                STRING_AGG(CAST(ListItemName AS NVARCHAR(MAX)), '', '') AS ListItemNames
            FROM OPENJSON(UDF.udfRestrictions) WITH (
                FieldName NVARCHAR(500) ''$.FieldName'',
                ListItemName NVARCHAR(500) ''$.ListItemName''
            )
            GROUP BY FieldName
        ) AS A
    ) AS UdfCriteriaText
    WHERE 
        (@mappingId IS NULL OR UDFSM.Mapping_Id = @mappingId) AND 
        UdfCriteriaText.value LIKE ''%' + ISNULL(@searchText, '') + '%''
    ORDER BY UDFSM.Mapping_Id
    OFFSET '+CAST(ISNULL(@offset, 0) AS NVARCHAR(10))+' ROWS 
    FETCH NEXT '+CAST(ISNULL(@fetchCount, 200000000) as nvarchar(10))+' ROWS ONLY
';

EXEC sp_executesql @mappingDetailsQuery, N'@mappingId INT', @mappingId = @mappingId; 


SET @mappingIdCount = (SELECT COUNT(Id) from #tblMappingDetails)  
  
WHILE(@mappingLoopCounter <= @mappingIdCount)  
BEGIN   
    SELECT 
        @currMappingId = Mapping_Id, 
        @udfCriteria = Udf_Criteria
    FROM #tblMappingDetails 
    WHERE Id = @mappingLoopCounter  

    SELECT @query = '
        SELECT 
            U.User_Id 
        FROM UDF_Summary US
        JOIN Users U ON U.User_Id = US.User_Id
        WHERE
            U.User_Status <> 2 
            AND 2 IN (SELECT value FROM OPENJSON(U.User_Contexts))' + @userFilterQuery -- Include only users with LEARNER context
            +' AND ' + IIF(STRING_AGG(CAST(udf.fieldId AS VARCHAR(MAX)), ',') IS NULL, 
                        ' 1 <> 1 ', 
                        STRING_AGG
                        (
                            ' US.Field_Value_'+CAST(udf.fieldId AS VARCHAR(MAX))+' IN ('+udf.listItemIds+') '
                            , ' AND '
                        ))
    FROM (
        SELECT 
            fieldId AS fieldId, 
            STRING_AGG(listItemId, ',') AS listItemIds
        FROM 
        OPENJSON(@udfCriteria)
        WITH		
        (			
            fieldId INT '$.fieldId',
            listItemId INT '$.listItemId'
        ) 
        GROUP BY fieldId	
    ) udf
  
    IF @query != ''  
    BEGIN  
        SET @query = '
            INSERT INTO #tblEligibleUserIdsForMappingIds 
            SELECT  
                @mappingId,
                User_Id 
            FROM (' + @query + ') a   
        '  
    END 

    EXEC sp_executesql @query, N'@mappingId INT', @mappingId = @currMappingId  

    SET @mappingLoopCounter = @mappingLoopCounter + 1  
END  



select   
Mapping_Id as mappingId,  
(  
  select count(distinct User_Id)  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id = udfSkillsMapping.Mapping_Id  
) as userCount,  
(  
  select   
  Target_Competency_Level as competencyLevel,  
  Is_Mandatory as isMandatory,  
  Skills.Skill_Id as skillId,  
  skill_Name as name,  
  skill_Description as description,  
  Skill_Image_Url as imageUrl,  
  Programs.Program_Id as programId,  
  Program_Name as programName,  
  Program_Description as programDescription,  
  (  
  select count(distinct User_Id) from Skill_Users_Mapping where Skill_Id = Skills.Skill_Id and User_Context_Id  = 2  
  and User_Id in   
  (  
  select User_Id  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id   
  )  
  ) as userCount  
  from UDFS_Mapping_Skill_Associations  
  inner join Skills on UDFS_Mapping_Skill_Associations.Skill_Id = Skills.Skill_Id  
  inner join Programs on Skills.Program_Id = Programs.Program_Id  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id 
  FOR JSON PATH   
) as defaultSkillsJson,  
(  
  select   
  Field_Id as fieldId,  
  Field_Name as fieldName,  
  Field_Type as fieldType,  
  null as fieldValue,  
  null as fieldCondition,  
  Is_Mandatory as isMandatory,  
  JSON_QUERY('[' +    
   STUFF((SELECT ',' + cast(List_Item_Id as varchar(20))  
   FROM UDFS_Mapping_Field_Value_Associations  
   WHERE Mapping_Id = udfSkillsMapping.Mapping_Id and Field_Id = orgMetaDataDefinitions.Field_ID
   FOR XML PATH('')  
   ), 1, 1, '')  
  + ']') as [values],  
  (  
  select   
  List_Item_Id as listItemId,  
  List_Item_Value as listItemValue,  
  List_Item_Condition as listItemCondition,  
  cast(0 as bit) as isAssignedToUsers  
  from User_Defined_Fields_List_Master where Field_Id = orgMetaDataDefinitions.Field_Id  
  FOR JSON PATH   
  ) as allowedValues  
  from Organisation_Meta_Data_Definitions orgMetaDataDefinitions  
  where Field_Id in (select Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id = udfSkillsMapping.Mapping_Id )  
  ORDER BY Field_Name  
  FOR JSON PATH ,INCLUDE_NULL_VALUES      
) as qualifyingFieldsJson  
from #tblMappingDetails udfSkillsMapping  
where 
(
	(
		@skillId is null 
		or  
		Mapping_Id in
		(
			select Mapping_Id from UDFS_Mapping_Skill_Associations where Skill_Id = @skillId
		)
	)  and 
	( 
		( 
			@userId is null
			or
			(	  
				select count(distinct User_Id)  
				from  #tblEligibleUserIdsForMappingIds  
				where Mapping_Id = udfSkillsMapping.Mapping_Id  
			) > 0
		)
	)
)

END

GO
---- End of Script 5


CREATE OR ALTER FUNCTION [dbo].[GetActualTimeSpentForClassroom]
(
    @moduleId INT,
    @batchId INT,
    @userId INT
)
RETURNS INT
AS
BEGIN    
    DECLARE @TotalTimeSpent INT;	
	DECLARE @msteamD INT = 50004
	DECLARE @gameinar INT = 50002
	DECLARE @Gmeet INT = 50005
	DECLARE @isStrictSchedule BIT , @isBasicGmeet BIT
	DECLARE @systemConfig INT = 42
	SET @isStrictSchedule = (select JSON_VALUE(Setting_Value, '$.clientDefaults.isStrictSchedule') FROM Application_Settings WHERE setting_ID = @systemConfig);
	SET @isBasicGmeet = (Select CAST(ISNULL(JSON_VALUE(Meta_Data,'$.isBasicGmeet'),0) as BIT) From MOOC_Partners where Partner_Id = @Gmeet );
    DECLARE @manualAttendanceUpdate INT = 1;

	
    WITH cteUserAttendance AS (
        SELECT module_id, batchId, sessionId, user_id, attendance
        FROM Module_Audiences
        CROSS APPLY (
            SELECT
                JSON_VALUE(Participation_Log, '$.attendance') AS attendance,
                NULL AS sessionId,
                JSON_VALUE(Participation_Log, '$.batchId') AS batchId
            WHERE
                JSON_Query(Participation_Log, '$.sessionParticipationLog') = '[]'
                OR JSON_Query(Participation_Log, '$.sessionParticipationLog') IS NULL

            UNION

            SELECT
                attendance,
                sessionId,
                JSON_VALUE(Participation_Log, '$.batchId') AS batchId
            FROM
                OPENJSON(JSON_Query(Participation_Log, '$.sessionParticipationLog'))
                WITH (
                    attendance INT '$.attendance',
                    sessionId NVARCHAR(MAX) '$.sessionId'
                )
            WHERE
                JSON_Query(Participation_Log, '$.sessionParticipationLog') IS NOT NULL
                AND JSON_Query(Participation_Log, '$.sessionParticipationLog') <> ''
                AND JSON_Query(Participation_Log, '$.sessionParticipationLog') <> '[]'

            UNION

            SELECT
                attendance,
                NULL AS sessionId,
                batchId
            FROM
                OPENJSON(Participation_Log, '$.additionalParticipationLogs')
                WITH (
                    attendance INT '$.attendance',
                    sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' AS JSON,
                    batchId INT '$.batchId'
                )
            WHERE
                sessionParticipationLog IS NULL
                OR sessionParticipationLog = '[]'

            UNION

            SELECT
                attendance,
                sessionId,
                batchId
            FROM
                OPENJSON(Participation_Log, '$.additionalParticipationLogs')
                WITH (
                    sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' AS JSON,
                    batchId INT '$.batchId'
                )
            OUTER APPLY (
                SELECT
                    attendance,
                    sessionId
                FROM
                    OPENJSON(sessionParticipationLog)
                    WITH (
                        attendance INT '$.attendance',
                        sessionId NVARCHAR(MAX) '$.sessionId'
                    )
            ) spl
            WHERE
                sessionParticipationLog IS NOT NULL
                AND sessionParticipationLog <> ''
                AND sessionParticipationLog <> '[]'
        ) AS participation
        WHERE
            Module_ID = @moduleId
            AND batchId = @batchId
            AND User_Id = @userId
            AND attendance = 0
    )

	 SELECT @TotalTimeSpent = ISNULL(
        SUM(
            CASE
			    WHEN lst.Entity_ID IS NOT NULL AND (lsem.Live_Session_Provider_Type = @Gmeet AND @isBasicGmeet = 1 OR (lsem.Live_Session_Provider_Type = @msteamD AND bs.Attendance_Sync_Type = @manualAttendanceUpdate))
					THEN CAST((DATEDIFF(SECOND, Session_Start_Date, Session_End_Date)) / 60 as decimal(18,2))
                WHEN lst.Entity_ID IS NOT NULL THEN CAST(JSON_VALUE(lst.Audience_Metadata, '$.sessionAttendedDuration') AS DECIMAL(18,2)) 
                WHEN bs.Module_SessionRecord_Id IS NOT NULL THEN CAST((DATEDIFF(SECOND, Session_Start_Date, Session_End_Date)) / 60 as decimal(18,2))
                ELSE CAST((DATEDIFF(SECOND, Batch_Start_Date, Batch_End_Date)) / 60 as decimal(18,2))
            END
        ),
        0
    )
    FROM
        Module_Batches mb
    JOIN cteUserAttendance ON cteUserAttendance.batchId = mb.Batch_Id AND cteUserAttendance.Module_ID = mb.Module_Id
    LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id AND mb.Module_Id = bs.Module_Id AND cteUserAttendance.sessionId = bs.Module_SessionRecord_Id
	LEFT JOIN Live_Session_To_Entity_Mappings lsem on bs.Module_SessionRecord_Id = lsem.Entity_Id
    LEFT JOIN Live_Session_To_Entity_Module_Audiences lst ON cteUserAttendance.sessionId = lst.Entity_ID and lst.User_Id = cteUserAttendance.User_Id
    WHERE
        mb.Module_Id = @moduleId
        AND mb.Batch_Id = @batchId
		AND mb.Batch_Status = 3;

    RETURN @TotalTimeSpent;
END;
GO
---- End of Script 6


CREATE OR ALTER PROCEDURE BulkBatchImport
    @batchDetails VARCHAR(MAX),
    @userId INT
AS
BEGIN
    DROP TABLE IF EXISTS #TempTable;

    CREATE TABLE #TempTable
    (
        batchId INT,
        moduleId INT,
        sessionDetails NVARCHAR(MAX)
    );

    BEGIN TRAN [Trans1];

    BEGIN TRY
        MERGE Module_Batches AS MB
        USING (
            SELECT * FROM OPENJSON(@batchDetails)
            WITH (
                Batch_Id INT,
                Module_Id INT,
                Created_By NVARCHAR(MAX),
                Batch_Start_Date DATETIME,
                Batch_End_Date DATETIME,
                Batch_Name NVARCHAR(MAX),
                Batch_Status INT,
                Batch_MetaData NVARCHAR(MAX),
                Session_Details NVARCHAR(MAX)
            )
        ) AS INPUT
        ON (MB.Batch_Id = INPUT.Batch_Id)
        WHEN NOT MATCHED THEN
            INSERT (
                Module_Id,
                Updated_On,
                Created_By,
                Created_On,
                Batch_Start_Date,
                Batch_End_Date,
                Batch_Name,
                Batch_Status,
                Batch_MetaData
            )
            VALUES (
                INPUT.Module_Id,
                GETUTCDATE(),
                INPUT.Created_By,
                GETUTCDATE(),
                INPUT.Batch_Start_Date,
                INPUT.Batch_End_Date,
                INPUT.Batch_Name,
                INPUT.Batch_Status,
                INPUT.Batch_MetaData
            )
        OUTPUT INSERTED.Batch_Id, INSERTED.Module_Id, INPUT.Session_Details
        INTO #TempTable;

        IF ((SELECT COUNT(1) FROM #TempTable WHERE sessionDetails IS NOT NULL AND sessionDetails <> '') > 0)
        BEGIN
            INSERT INTO Batch_Sessions (
                Module_Id,
                Session_Name,
                Session_Start_Date,
                Session_End_Date,
                Updated_On,
                Batch_id,
                Session_metadata,
                Created_By
            )
            SELECT
                sessionTable.moduleId,
                sessionName,
                sessionStartDate,
                sessionEndDate,
                GETUTCDATE(),
                batchId,
                sessionMetaData,
                @userId
            FROM #TempTable
            CROSS APPLY (
                SELECT
                    moduleId,
                    sessionName,
                    sessionStartDate,
                    sessionEndDate,
                    sessionMetaData
                FROM OPENJSON(sessionDetails)
                WITH (
                    moduleId INT '$.moduleId',
                    sessionName NVARCHAR(MAX) '$.sessionName',
                    sessionStartDate DATETIME '$.sessionStartDate',
                    sessionEndDate DATETIME '$.sessionEndDate',
                    sessionMetaData NVARCHAR(MAX) '$.iltBatchSessionMeta'
                )
            ) AS sessionTable;
        END

        COMMIT TRANSACTION [Trans1];
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION [Trans1];
    END CATCH

    SELECT batchId FROM #TempTable;
END
GO
---- End of Script 7


/****** Object:  StoredProcedure [dbo].[DeleteModuleBatches]    Script Date: 24-06-2025 08:44:33 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleBatches]
 @moduleBatchIds NVARCHAR(MAX)
AS
BEGIN
	BEGIN TRY
	 BEGIN TRANSACTION
		IF(@moduleBatchIds IS NOT NULL AND @moduleBatchIds <> '')
		BEGIN
			DECLARE @whereConditionForBatch_Id NVARCHAR(MAX);
			SET @whereConditionForBatch_Id = 'WHERE Batch_Id IN (' + @moduleBatchIds +')';
			DECLARE @batchAttachment INT = 7, @sessionProof INT = 26;

			DROP TABLE IF EXISTS #tempBatches

			CREATE TABLE #tempBatches
			(
				Batch_ID INT
			)

			INSERT INTO #tempBatches
				SELECT Value FROM STRING_SPLIT(@moduleBatchIds, ',')

			DROP TABLE IF EXISTS #tempFileAttachments
			DROP TABLE IF EXISTS #tempSessionIds

			CREATE TABLE #tempFileAttachments
			(
				Attachment_Id INT
			);
			CREATE TABLE #tempSessionIds
			(
				SessionId INT
			)

			INSERT INTO #tempSessionIds
				SELECT DISTINCT BS.Module_SessionRecord_Id AS SessionId FROM Batch_Sessions BS
				INNER JOIN #tempBatches ON #tempBatches.Batch_ID = BS.Batch_id

			DECLARE @sessionIds NVARCHAR(MAX),@whereConditionForSessionIds NVARCHAR(MAX);
			SET @sessionIds =(SELECT DISTINCT STRING_AGG(SessionId,',') FROM #tempSessionIds);
			SET @whereConditionForSessionIds = 'WHERE [Session_Id] IN (' + @sessionIds +')';

			SELECT SI.* FROM Session_Instructors SI
			INNER JOIN Batch_Sessions BS ON BS.Module_SessionRecord_Id = SI.[Session_Id]
			INNER JOIN #tempBatches ON #tempBatches.Batch_ID = BS.Batch_id

			INSERT INTO #tempFileAttachments
				SELECT DISTINCT fileAttachments.Attachment_Id FROM File_Attachments fileAttachments
				INNER JOIN #tempBatches ON fileAttachments.Attachment_Context_Id = #tempBatches.Batch_Id AND fileAttachments.Attachment_Context_Type = @batchAttachment

			INSERT INTO #tempFileAttachments
				SELECT DISTINCT fileAttachments.Attachment_Id FROM File_Attachments fileAttachments
				INNER JOIN #tempSessionIds ON fileAttachments.Attachment_Context_Id = #tempSessionIds.SessionId AND fileAttachments.Attachment_Context_Type = @sessionProof

			DECLARE @fileAttachmentIds NVARCHAR(MAX);
			SET @fileAttachmentIds =(SELECT DISTINCT STRING_AGG(Attachment_Id,',') FROM #tempFileAttachments);
			DECLARE @whereConditionForFileAttachments_Id NVARCHAR(MAX)
			SET @whereConditionForFileAttachments_Id = 'WHERE Attachment_Id IN (' + @fileAttachmentIds +')'

			EXEC InsertToDeletedTable 'Session_Instructors',@whereConditionForSessionIds;
			DELETE Session_Instructors FROM Session_Instructors INNER JOIN #tempSessionIds ON #tempSessionIds.SessionId = Session_Instructors.[Session_Id]

			EXEC InsertToDeletedTable 'Module_Batch_Instructors',@whereConditionForBatch_Id;
			DELETE Module_Batch_Instructors FROM Module_Batch_Instructors INNER JOIN #tempBatches ON #tempBatches.Batch_ID = Module_Batch_Instructors.Batch_ID

			EXEC InsertToDeletedTable 'Batch_Sessions',@whereConditionForBatch_Id;
			DELETE batchSessions FROM Batch_Sessions batchSessions INNER JOIN #tempBatches ON #tempBatches.Batch_ID = batchSessions.Batch_ID

			EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForFileAttachments_Id;
			DELETE fileAttachmentPages FROM File_Attachment_Pages fileAttachmentPages INNER JOIN #tempFileAttachments ON
			fileAttachmentPages.Attachment_Id = #tempFileAttachments.Attachment_Id

			EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForFileAttachments_Id;
			DELETE fileAttachments FROM File_Attachments fileAttachments INNER JOIN #tempFileAttachments ON
			fileAttachments.Attachment_Id = #tempFileAttachments.Attachment_Id

			EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForBatch_Id;
			DELETE Module_Nomination_Invitees FROM Module_Nomination_Invitees INNER JOIN #tempBatches ON Module_Nomination_Invitees.Batch_ID = #tempBatches.Batch_ID

			EXEC InsertToDeletedTable 'Module_Batches',@whereConditionForBatch_Id;
			DELETE Module_Batches FROM Module_Batches INNER JOIN #tempBatches ON Module_Batches.Batch_ID = #tempBatches.Batch_ID
		END
	 COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
	 IF(@@TRANCOUNT > 0)
	  ROLLBACK TRANSACTION;
	 THROW
	END CATCH
END
GO
---- End of Script 8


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
									WHEN MP.Partner_Id = @Gmeet  
										 AND ISJSON(MP.Meta_Data) = 1 
										 AND CAST(JSON_VALUE(MP.Meta_Data, '$.isBasicGmeet') AS bit) = 1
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

---- End of Script 9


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
	@userIds NVARCHAR(MAX) = NULL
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
    @hasUserFilter as hasUserFilter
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


---- End of Script 10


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

    DECLARE @totalTimeSpent As Nvarchar(max) 
    SET @totalTimeSpent = ' SUM ( 
								CASE 
									WHEN Learner_Activity_Completion.Is_Complete = 1 AND Learner_Activity_Analytics.end_time > Learner_Activity_Completion.Completed_On THEN 0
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
                cast(dbo.MinOfTwo(
                   ' + @totalTimeSpent + ', 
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
            left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and (Activities.Activity_Type_ID in (11, 6, 2) OR Learner_Activity_Analytics.Meta_Data <> '''')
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

---- End of Script 11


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

DECLARE @totalTimeSpent As Nvarchar(max) 
SET @totalTimeSpent = 'SUM( 
							CASE 
								WHEN Learner_Activity_Completion.Is_Complete = 1 AND Learner_Activity_Analytics.end_time > Learner_Activity_Completion.Completed_On THEN 0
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
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(  
       ' + @totalTimeSpent + ',   
        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
            2 * MAX(Activities.Estimated_Duration)
        )
    ) / 60.0 as decimal(18,2)) timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
        ' + @totalTimeSpent + ',   
        2 * MAX(Activities.Estimated_Duration)  
    ) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
       ' + @totalTimeSpent + ',   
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
    left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id
         
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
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
    and (Activities.Activity_Type_ID in (11, 6, 2) OR Learner_Activity_Analytics.Meta_Data <> '''')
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
---- End of Script 12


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
	SET @totalTimeSpent = 'SUM(
								CASE 
									WHEN lac.Is_Complete = 1 
										AND Learner_Activity_Analytics.end_time > lac.Completed_On 
									THEN 0
									ELSE ISNULL(Learner_Activity_Analytics.Time_Spent, 0) * 60.0
								END
							) ' 					
    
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

	DECLARE @excludeNewQuizQuery NVARCHAR(100) = N' AND Activity_Type_ID <> 13 ' -- Exclude analytics for new quiz 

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
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' > 0 and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration * 60.0 from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        )
                    ) / 60.0
            when ' + @totalTimeSpent + ' > 0
                then dbo.MinOfTwo(
                    ' + @totalTimeSpent + ', 
                    (2 * Estimated_Duration)
                ) / 60.0
            else
                null
            end
            as decimal(18,2)) from Learner_Activity_Analytics
			left join Learner_Activity_Completion lac on lac.Activity_Id =  Module_Activities_Mapping.Activity_Id and lac.User_Id = Module_Audiences.User_Id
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
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max)) + @excludeNewQuizQuery + ' order by '+IIF('true'=@ColumnEncrytpionEnabled,'',' [UserFullName], ')+' [activityName]'

    EXEC(@Query)

END

GO
---- End of Script 13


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
            dbo.MinOfTwo(
                (2 * @Activity_Est_Time),
                SUM(
                    CASE 
                        WHEN lac.Is_Complete = 1 AND laa.end_time > lac.Completed_On THEN 0
                        ELSE ISNULL(laa.Time_Spent, 0) * 60.0
                    END
                )
            ) / 60.0 AS DECIMAL(18,2)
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
---- End of Script 14


/****** Object:  StoredProcedure [dbo].[InsertActivityUsageRecordsForModuleUser]    Script Date: 6/9/2020 12:09:21 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[MarkModuleCompletionForUser]
  @ModuleId INT,
  @UserId INT,
  @completionDate DateTime = NULL
AS
BEGIN
  DECLARE @ActivityId INT;
  DECLARE @ActivityCount INT = 0;
  DECLARE @CompletedOn DATETIME = ISNULL(@completionDate,GETUTCDATE());
  DECLARE @totalEstimatedDurationForActivities INT = 0;
  DECLARE @DocumentActivityType INT = 1;
  DECLARE @VideoActivityType INT = 8;

  DECLARE db_cursor CURSOR FOR
  SELECT Activity_ID
    FROM Module_Activities_Mapping
    WHERE Module_ID = @ModuleId;

  OPEN db_cursor
  FETCH NEXT FROM db_cursor INTO @ActivityId

  WHILE @@FETCH_STATUS = 0
  BEGIN

    DECLARE @AccessedOn DATETIME;
    DECLARE @StartTime DATETIME;
    DECLARE @estimatedDuration INT;
    DECLARE @activityType INT;
    DECLARE @volume INT;
    DECLARE @metaData NVARCHAR(MAX)= '';

    SELECT @estimatedDuration = Estimated_Duration,
        @activityType = Activity_Type_ID,
        @volume = Activity_Volume
      FROM Activities 
      WHERE Activity_ID = @ActivityId;

    SET @totalEstimatedDurationForActivities = @totalEstimatedDurationForActivities + @estimatedDuration;
    SET @AccessedOn = ISNULL(@completionDate,GETUTCDATE());
    SET @StartTime = DATEADD(SECOND, -@estimatedDuration, @AccessedOn);

    IF(@activityType = @DocumentActivityType)
    BEGIN

      DECLARE @sourceTable TABLE ( duration int );
      DECLARE @pageNo int = 1;
      DECLARE @durationPerPage int = ( @estimatedDuration * 1000 ) / @volume;

      WHILE(@pageNo <= @volume)
      BEGIN
        INSERT INTO @sourceTable VALUES(@durationPerPage);
        SET @pageNo = @pageNo + 1;
      END

      SELECT @metaData = N'[' + STRING_AGG(CAST(duration AS NVARCHAR(MAX)), ',') + ']' 
        FROM @sourceTable;

      DELETE FROM @sourceTable;
    END
    ELSE IF(@activityType = @VideoActivityType)
    BEGIN
      SET @metaData = N'[{"start":0,"end":'+(CAST(@estimatedDuration * 1000 AS NVARCHAR(MAX)))+'}]';
    END

    -- Insert into Learner_Activity_Analytics
    INSERT INTO [dbo].[Learner_Activity_Analytics]
      ([User_Id],
       [Activity_Id],
       [Start_Time],
       [End_Time],
       [Meta_Data],
       [Updated_On],
       [Is_Accessed_Online],
       [Time_Spent])
    VALUES
      (@UserId,
       @ActivityId,
       @StartTime,
       @AccessedOn,
       @metaData,
       @AccessedOn,
       1,
       @estimatedDuration);

    -- Insert into Learner_Activity_Completion
    INSERT INTO [dbo].[Learner_Activity_Completion]
      ([Activity_Id],
       [User_Id],
       [Completion_Metadata],
       [Is_Complete],
       [Completed_On],
       [Cumulative_Time_Spent],
       [Updated_On])
    VALUES
      (@ActivityId,
       @UserId,
       '',
       1,
       @CompletedOn,
       0,
       GETUTCDATE());

    FETCH NEXT FROM db_cursor INTO @ActivityId
  END

  CLOSE db_cursor
  DEALLOCATE db_cursor

  UPDATE Module_Audiences 
    SET Is_Complete = 1,
      Updated_On = GETUTCDATE(),
      Completed_On = @CompletedOn,
      Completion_Percentage = 100,
      Started_On = @StartTime,  -- Updating started_On since started_on was set to null on trainer completion
      Cumulative_Time_Spent = (@totalEstimatedDurationForActivities / 60), 
      Audience_Metadata = JSON_MODIFY(ISNULL(Audience_Metadata, '{}'), '$.isTrainerCompletion',CAST(1 AS BIT))
    WHERE Module_Id = @ModuleId 
      AND User_Id = @UserId

  END

GO
---- End of Script 15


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

  DECLARE @Module_Est_Time INT;
  SELECT @Module_Est_Time = Module_Est_Time FROM Modules WHERE Module_ID = @ModuleId;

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
					WHEN ROUND(SUM(ANALS.timeDiff) / 60.0, 0) = 0 THEN 1
					WHEN ROUND(SUM(ANALS.timeDiff) / 60.0, 0) > (2 * @Module_Est_Time) THEN (2 * @Module_Est_Time)
					ELSE ROUND(SUM(ANALS.timeDiff) / 60.0 , 0)
				END  AS Activities_Total_Time_Spent_Mins,
				MIN(ANALS.Started_On) AS Started_On,
				MAX(ANALS.Last_Accessed_On) AS Last_Accessed_On
			FROM @tblModuleActivityIds IDS  
			JOIN (
				SELECT 
					ANALS.User_Id,
					ANALS.Activity_Id,
					SUM( 
						CASE 
						WHEN COMP.Is_Complete = 1 AND ANALS.end_time > COMP.Completed_On THEN 0
						ELSE ISNULL(ANALS.Time_Spent, 0) * 60.0
						END
					) AS timeDiff,
					MIN(Start_Time) as Started_On,
					MAX(Start_Time) as Last_Accessed_On
				FROM Learner_Activity_Analytics ANALS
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
---- End of Script 16


DECLARE @constraintName NVARCHAR(128), @sql NVARCHAR(MAX);

SELECT @constraintName = kc.name
FROM sys.key_constraints kc
JOIN sys.index_columns ic ON kc.unique_index_id = ic.index_id AND kc.parent_object_id = ic.object_id
JOIN sys.columns c ON ic.object_id = c.object_id AND ic.column_id = c.column_id
WHERE kc.parent_object_id = OBJECT_ID('dbo.Custom_Email_Notification')
  AND kc.type = 'UQ' -- UNIQUE constraint
  AND c.name = 'Module_Id';

IF @constraintName IS NOT NULL
BEGIN
    SET @sql = 'ALTER TABLE dbo.Custom_Email_Notification DROP CONSTRAINT [' + @constraintName + ']';
    EXEC sp_executesql @sql;
    SELECT @constraintName+' constraint dropped from Custom_Email_Notification table';
END
---- End of Script 17


IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Created_By'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions ADD Created_By INT NULL');

	EXEC('
		UPDATE bs
		SET bs.Created_By = mb.Created_By
		FROM Batch_Sessions bs
		JOIN Module_Batches mb ON bs.Batch_id = mb.Batch_id;
	');

END
GO
IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Created_By'
)
BEGIN

    EXEC('ALTER TABLE Batch_Sessions_DELETED ADD Created_By INT NULL');

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions ADD Attendance_Marked_By INT NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions ADD Attendance_Marked_On DATETIME NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Marked_By INT NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Marked_On DATETIME NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions_Archive ADD Attendance_Marked_By INT NULL');
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    EXEC('ALTER TABLE Batch_Sessions_Archive ADD Attendance_Marked_On DATETIME NULL');
END
GO
---- End of Script 18


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
IF OBJECT_ID('[dbo].[Session_Instructors]', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Session_Instructors] (
		[Session_Id] [int] NOT NULL,
		[Instructor_Id] [int] NOT NULL,
		[Type] NVARCHAR(100) NOT NULL,
		[Attendance_Percentage] [decimal](5, 2) NULL,
		[Created_By] [int] NOT NULL,
		[Created_On] [datetime] NOT NULL DEFAULT (GETUTCDATE()),
		[Updated_By] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL DEFAULT (GETUTCDATE()),
	) ON [PRIMARY]

	--Add primary key to Session_Instructors table
	ALTER TABLE Session_Instructors
	ADD CONSTRAINT PK_Session_Instructors PRIMARY KEY ([Session_Id], Instructor_Id);

	-- Foreign Key: Session_Id → Batch_Sessions.Session_Id
	ALTER TABLE [dbo].[Session_Instructors] WITH CHECK
	ADD CONSTRAINT [FK_Session_Instructors_Batch_Sessions]
	FOREIGN KEY ([Session_Id])
	REFERENCES [dbo].[Batch_Sessions] ([Module_SessionRecord_Id])

END
GO
IF OBJECT_ID('[dbo].[Session_Instructors_DELETED]', 'U') IS NULL
BEGIN

	CREATE TABLE [dbo].[Session_Instructors_DELETED] (
		[Session_Id] [int] NOT NULL,
		[Instructor_Id] [int] NOT NULL,
		[Type] NVARCHAR(100) NOT NULL,
		[Attendance_Percentage] [decimal](5, 2) NULL,
		[Created_By] [int] NOT NULL,
		[Created_On] [datetime] NOT NULL DEFAULT (GETUTCDATE()),
		[Updated_By] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL DEFAULT (GETUTCDATE()),
	) ON [PRIMARY]
END
GO
---- End of Script 19


SET IDENTITY_INSERT Constants_Notification_Types ON
GO
IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 96 AND Notification_Type_Name ='OJT_ASSIGNMENT_EVALUATEE' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(96,'OJT_ASSIGNMENT_EVALUATEE',N'You’ve been assigned a {term_ojt_1}, ‘<b>{0}</b>’, with {1}. ',null,null,0,'Send notification to Evaluatee when a {term_ojt_1} is assigned to them')
END
IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 97 AND Notification_Type_Name ='OJT_ASSIGNMENT_EVALUATOR' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(97,'OJT_ASSIGNMENT_EVALUATOR',N'A {term_ojt_1}, ‘<b>{0}</b>’, has been assigned to you with {1}',null,null,0,'Send notification to Evaluator when a {term_ojt_1} is assigned to their evaluatee')
END

IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 98 AND Notification_Type_Name ='OJT_READY_REATTEMPT_EVALUATEE' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(98,'OJT_READY_REATTEMPT_EVALUATEE',N'You are now eligible to reattempt the {term_ojt_1} ‘<b>{0}</b>’ with {1}',null,null,0,'Send notification to Evaluatee when a {term_ojt_1} is ready for reattempt')
END
IF NOT EXISTS (SELECT 1 FROM constants_Notification_Types Where Notification_Type_Id = 99 AND Notification_Type_Name ='OJT_READY_REATTEMPT_EVALUATOR' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(99,'OJT_READY_REATTEMPT_EVALUATOR',N'{0} is now eligible to reattempt the {term_ojt_1} ‘<b>{1}</b>’ with you',null,null,0,'Send notification to Evaluator when their evaluatee is ready for  {term_ojt_1} reattempt')
END
SET IDENTITY_INSERT Constants_Notification_Types OFF
GO
---- End of Script 20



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

IF @isLXPEssentialsClient = 1
BEGIN

 WITH UserMappings AS (
 SELECT 
    CAST(mapping_id AS NVARCHAR(max)) as MappingId,
	umd.User_Id as UserId
FROM Udfs_mapping_Field_Value_Associations umfva
INNER JOIN user_meta_data umd on umd.Field_id = umfva.Field_Id AND TRY_CAST(umd.Field_Value as INT) IS NOT NULL AND umd.Field_Value = umfva.List_Item_Id 
GROUP BY Mapping_Id, umd.User_Id
HAVING (Count(DISTINCT umfva.Field_Id)) = 
        (SELECT Count(DISTINCT umfva1.Field_Id) FROM Udfs_mapping_Field_Value_Associations AS umfva1 WHERE umfva1.mapping_id = umfva.mapping_id)
AND (STRING_AGG(concat(cast(umfva.Field_Id as nvarchar(50)), ':', cast(umfva.List_Item_Id as nvarchar(50))), '#') within group (order by umfva.Field_Id, umfva.List_Item_Id)) =
    (STRING_AGG(concat(cast(umd.Field_Id as nvarchar(50)), ':', cast(umd.Field_Value as nvarchar(50))), '#') within group (order by umfva.Field_Id, umfva.List_Item_Id))
),
RankedMappings AS (
    SELECT
        sum.User_Id,
        sum.Skill_Id,
        sum.Target_Proficiency_Level,
        udmsa.Target_Competency_Level,
        ROW_NUMBER() OVER (
            PARTITION BY sum.User_Id, sum.Skill_Id
            ORDER BY udmsa.Updated_On DESC
        ) AS rn
    FROM Skill_Users_Mapping sum
    INNER JOIN UserMappings um ON sum.User_Id = um.userId
    INNER JOIN UDFS_Mapping_Skill_Associations udmsa 
        ON udmsa.Skill_Id = sum.Skill_Id 
        AND udmsa.Mapping_Id = um.mappingId
    WHERE sum.Target_Proficiency_Level IS NULL
)

UPDATE sum
SET sum.Target_Proficiency_Level = rm.Target_Competency_Level
FROM Skill_Users_Mapping sum
INNER JOIN RankedMappings rm 
    ON sum.User_Id = rm.User_Id 
    AND sum.Skill_Id = rm.Skill_Id
WHERE rm.rn = 1 AND User_Context_Id = 2

END

GO
---- End of Script 21


IF EXISTS (
    SELECT 
        1 
    FROM Application_Settings 
    WHERE Setting_Id = 42 AND 
        ISJSON(Setting_Value) = 1 AND 
        JSON_QUERY(Setting_Value, '$.apiResponseCachingConfiguration') IS NULL
)
BEGIN
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.apiResponseCachingConfiguration', JSON_QUERY(N'{
        "isEnabled": false
    }'))
    WHERE Setting_Id = 42
END
GO
---- End of Script 22


IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Sync_Type'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Attendance_Sync_Type INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Sync_Status'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Attendance_Sync_Status INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Sync_Initiated_Time'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Sync_Initiated_Time DATETIME NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Sync_Completed_Time'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Sync_Completed_Time DATETIME NULL

END
GO


IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
   ALTER TABLE Batch_Sessions ADD Attendance_Marked_By INT NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    ALTER TABLE Batch_Sessions ADD Attendance_Marked_On DATETIME NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Sync_Type'
)
BEGIN

    ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Sync_Type INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Sync_Status'
)
BEGIN
    ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Sync_Status INT NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Sync_Initiated_Time'
)
BEGIN

    ALTER TABLE Batch_Sessions_DELETED ADD Sync_Initiated_Time DATETIME NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Sync_Completed_Time'
)
BEGIN

    ALTER TABLE Batch_Sessions_DELETED ADD Sync_Completed_Time DATETIME NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
    ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Marked_By INT NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_DELETED'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    ALTER TABLE Batch_Sessions_DELETED ADD Attendance_Marked_On DATETIME NULL
END
GO



IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Sync_Type'
)
BEGIN

    ALTER TABLE Batch_Sessions_Archive ADD Attendance_Sync_Type INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Sync_Status'
)
BEGIN

    ALTER TABLE Batch_Sessions_Archive ADD Attendance_Sync_Status INT NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Sync_Initiated_Time'
)
BEGIN

    ALTER TABLE Batch_Sessions_Archive ADD Sync_Initiated_Time DATETIME NULL

END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Sync_Completed_Time'
)
BEGIN
    ALTER TABLE Batch_Sessions_Archive ADD Sync_Completed_Time DATETIME NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Marked_By'
)
BEGIN
   ALTER TABLE Batch_Sessions_Archive ADD Attendance_Marked_By INT NULL
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_NAME = 'Batch_Sessions_Archive'
      AND COLUMN_NAME = 'Attendance_Marked_On'
)
BEGIN
    ALTER TABLE Batch_Sessions_Archive ADD Attendance_Marked_On DATETIME NULL
END
GO
---- End of Script 23


IF COL_LENGTH('Learner_Activity_Analytics', 'Time_Spent') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Analytics 
    ADD Time_Spent DECIMAL(10,2) NULL
END
GO

IF COL_LENGTH('Learner_Activity_Analytics_DELETED', 'Time_Spent') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Analytics_DELETED 
    ADD Time_Spent DECIMAL(10,2) NULL
END
GO
---- End of Script 24
