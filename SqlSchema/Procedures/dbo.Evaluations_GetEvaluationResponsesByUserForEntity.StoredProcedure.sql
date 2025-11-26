CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT,
    @userId INT = 0,
    @evaluationType INT,
	@languageDictionaryJsonString NVARCHAR(MAX) = '{}'
AS
BEGIN
    --DROP TABLE IF EXISTS #tblResponses
    DECLARE @Questions AS NVARCHAR (MAX);
    DECLARE @QuestionsAlias AS NVARCHAR (MAX);
    DECLARE @QuestionsColumn AS NVARCHAR (MAX);
    DECLARE @UdfSummaryColumnName AS NVARCHAR (MAX);
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @evaluationId AS INT;
    DECLARE @evaluationRunId AS INT;
    DECLARE @moduleHasBatch AS BIT;
    DECLARE @moduleFeedbackType INT = 1;
    CREATE TABLE #tblResponses (
        User_Id           INT     ,
        Evaluation_Run_Id INT     ,
        SubmittedOn       DATETIME,
		ResponseLanguage NVARCHAR(100)
    );
    DECLARE @ColumnEncrytpionEnabled AS BIT = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                               FROM   Application_Settings
                                               WHERE  Setting_Id = 41);
    SET @evaluationId = (SELECT Evaluation_Id
                         FROM   Evaluations
                         WHERE  Evaluation_Entity_Id = @entityId
                         AND Evaluation_Type = @evaluationType);
    SET @evaluationRunId = (SELECT Evaluation_Run_Id
                            FROM   Evaluation_Runs
                            WHERE  Evaluation_Id = @evaluationId
                                   AND Evaluation_Run_Entity_Id = @runEntityId);
    SET @moduleHasBatch = (SELECT TOP 1 CAST (1 AS BIT)
                           FROM   Evaluations
                                  INNER JOIN
                                  Module_Batches
                                  ON Evaluations.Evaluation_Entity_Id = Module_Batches.Module_Id
                           WHERE  @moduleFeedbackType = @evaluationType AND Evaluation_Entity_Id = @entityId
                                  AND Evaluation_Type = @moduleFeedbackType);
    SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1;
    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    SELECT   @Questions = ISNULL(@Questions + ',', '') + QUOTENAME(Evaluation_Question_Id)
    FROM     (SELECT DISTINCT Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SELECT   @QuestionsAlias = ISNULL(@QuestionsAlias + ',', '') + EvaluationQuestion
    FROM     (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id), ' as ', QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Question_Order), '. ', CAST (Evaluation_Question AS NVARCHAR (100))))) AS EvaluationQuestion,
                              Evaluation_Question_Id, Question_Order
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Question_Order;
    SELECT   @QuestionsColumn = ISNULL(@QuestionsColumn + ',', '') + columnName
    FROM     (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(MAX)' AS columnName,
                              Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SET @Query = 'ALTER TABLE #tblResponses ADD ' + @QuestionsColumn;
    EXECUTE (@Query);
    SET @Query = N'
insert into #tblResponses
select
*
from
(
select 
Evaluation_Responses.Evaluator_User_Id,
Evaluation_Responses.Evaluation_Run_Id,
Question.Evaluation_Question_Id as Question,
case
when Question.Evaluation_Question_Type = 1 then convert(nvarchar,convert(DOUBLE PRECISION,Evaluation_Responses.Points))
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' when Yes_Or_No = 0 then ''No'' else ''-'' end
when Question.Evaluation_Question_Type = 3 then 
case when ISJSON(Choice) > 0 THEN
CASE WHEN ''Others'' IN ( SELECT value FROM OPENJSON(Choice,''$''))  
	THEN
	(select STRING_AGG([value],'','') from OPENJSON(Choice)) +'' - '' + [Response_Text]
	ELSE
	(select STRING_AGG([value],'','') from OPENJSON(Choice))
	END
ELSE
	Choice
END
when Question.Evaluation_Question_Type = 4 then Response_Text
end
as UserResponse,
Evaluation_Audiences.Updated_on as SubmittedOn,
LD.[value] as ResponseLanguage
from Evaluations
inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
left join Evaluation_Responses on Evaluations.Evaluation_Id = Evaluation_Responses.Evaluation_Id and Question.Evaluation_Question_Id = Evaluation_Responses.Evaluation_Question_Id
left join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id AND Evaluation_Responses.Evaluation_Run_Id = Evaluation_Audiences.Evaluation_Run_Id
AND Evaluation_Responses.Evaluator_User_Id = Evaluation_Audiences.Evaluator_User_ID
left join OPENJSON(@languageDictionaryJsonString) AS LD ON Evaluation_Audiences.Responded_Language = LD.[key] COLLATE Latin1_General_BIN2
where 
Evaluations.Evaluation_Id = ' + CAST (@evaluationId AS VARCHAR (50)) + '
AND
Evaluation_Audiences.Evaluation_Status = 1 
AND
Evaluation_Entity_Id = ' + CAST (@entityId AS VARCHAR (50)) + ' 
' + IIF (@runEntityId IS NOT NULL, ' and Evaluation_Responses.Evaluation_Run_Id = ' + CAST (@evaluationRunId AS VARCHAR (50)), '') + '

)sourceTable
PIVOT
(
	MAX(UserResponse) FOR Question in (' + @Questions + ')
)pivotTable
';
	EXECUTE sp_executesql @Query,
	N'@languageDictionaryJsonString NVARCHAR(MAX)',@languageDictionaryJsonString

    SET @Query = N'
select 
User_Name as [User Id], Display_Name as [User Name], Email, ' + IIF (ISNULL(@moduleHasBatch, 0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch End Date],', '') + IIF (@ColumnEncrytpionEnabled = 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                       AND ISNULL(@moduleHasBatch, 0) = 1, 'Instructors,', '') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10), ''), CHAR(13), '') + ',
CAST(SWITCHOFFSET(SubmittedOn,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Submitted On],
ResponseLanguage as [Response Language],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as [User Status],
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id and (Users.USER_ID = '+ cast(@userId as nvarchar(max)) +'  or '+ cast(ISNULL(@userId, 0) as nvarchar(max))+' = 0)
' + CASE WHEN ISNULL(@moduleHasBatch, 0) = 1 THEN 'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + CAST (@entityId AS VARCHAR (50)) + CASE WHEN @ColumnEncrytpionEnabled = 0 THEN 'cross apply
(
	select
	STRING_AGG(Display_Name,'','') Instructors
	from Module_Batch_Instructors
	inner join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where Module_Id = Module_Batches.Module_Id and
	Batch_Id = Module_Batches.Batch_Id
)  as Instructors' ELSE '' END + '
' ELSE '' END + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where (Users.Is_Archived is null or Users.Is_Archived <> 1)
' + ' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' Users.Updated_On', ' Users.Display_Name');
    PRINT (@Query);
    EXECUTE (@Query);
END

GO
