
-- Add Section_Id column in Quiz_Question_Objects
GO
IF COL_LENGTH('Quiz_Question_Objects', 'Section_Id') IS NULL
BEGIN 
	ALTER TABLE [dbo].[Quiz_Question_Objects]
		ADD [Section_Id] [int];
END 

IF COL_LENGTH('Quiz_Question_Objects_DELETED', 'Section_Id') IS NULL
BEGIN 
	ALTER TABLE [dbo].[Quiz_Question_Objects_DELETED]
		ADD [Section_Id] [int];
END 

IF COL_LENGTH('Quiz_Question_Objects_Archive', 'Section_Id') IS NULL
BEGIN 
	ALTER TABLE [dbo].[Quiz_Question_Objects_Archive]
		ADD [Section_Id] [int];
END 
GO

-- Update Section_Id in Quiz_Question_Objects
UPDATE Quiz_Question_Objects
	SET Section_Id = t.New_Section_Id
	FROM Quiz_Question_Objects qqo INNER JOIN 
		(SELECT 
			Section_Name, Quiz_Id,
			ROW_NUMBER() OVER(PARTITION BY Quiz_Id ORDER BY MAX(Question_No)) AS New_Section_Id 
			FROM Quiz_Question_Objects	
			GROUP BY Section_Name, Quiz_Id
		) t ON qqo.Section_Name = t.Section_Name AND qqo.Quiz_Id = t.Quiz_Id
	WHERE qqo.Section_Id IS NULL;
GO

-- Update Quiz meta information
DECLARE @Batch INT = 100;
DECLARE @Rowcount INT = 0;

WHILE @Rowcount < (select count(*) from Quizzes 
						WHERE Quiz_Metadata IS NOT NULL AND
						Quiz_Metadata <> '' AND
						ISJSON(Quiz_Metadata) > 0 AND
						JSON_VALUE(Quiz_Metadata, '$.questionRandomisedBasedOn') = '1' AND
						JSON_QUERY(Quiz_Metadata, '$.questionBreakdown') <> '[]')
BEGIN
	;WITH Quiz_CTE AS 
    (
        SELECT main.Quiz_Metadata,
			JSON_MODIFY(
				main.Quiz_Metadata, 
				'$.questionBreakdown', 
				ISNULL(JSON_QUERY((SELECT 
								DISTINCT
								ISNULL(qqo.Section_Id, 0) AS id, 
								JSON_QUERY(qb.value, '$.valueCollection') AS valueCollection
							FROM 
								Quizzes q 
							OUTER APPLY OPENJSON(q.Quiz_Metadata,'$.questionBreakdown') AS qb
							LEFT JOIN Quiz_Question_Objects qqo ON qqo.Section_Name = JSON_VALUE(qb.value, '$.id') AND qqo.Quiz_Id = q.Quiz_ID
							WHERE q.Quiz_ID = main.Quiz_ID AND 
								  ISNUMERIC(JSON_VALUE(qb.value, '$.id')) = 0
							FOR JSON PATH)), JSON_QUERY(main.Quiz_Metadata, '$.questionBreakdown'))) New_Quiz_Metadata
		FROM Quizzes AS main
		WHERE main.Quiz_Metadata IS NOT NULL AND
			main.Quiz_Metadata <> '' AND
			ISJSON(Quiz_Metadata) > 0 AND
			JSON_VALUE(main.Quiz_Metadata, '$.questionRandomisedBasedOn') = '1' AND
			JSON_QUERY(main.Quiz_Metadata, '$.questionBreakdown') <> '[]'
		ORDER BY main.quiz_id
		OFFSET @Rowcount ROWS 
		FETCH NEXT @Batch ROWS ONLY
    )
	UPDATE Quiz_CTE 
		SET Quiz_Metadata = New_Quiz_Metadata;
	SET @Rowcount =  @Rowcount + @@ROWCOUNT
END
GO


-- Update Activity meta information
DECLARE @Batch INT = 100;
DECLARE @Rowcount INT = 0;

WHILE @Rowcount < (select count(*) from Activities 
						WHERE Activity_Type_Id = 3 AND  -- 3 for QUIZ activity
						Activity_Meta_Information IS NOT NULL AND
						Activity_Meta_Information <> '' AND
						ISJSON(Activity_Meta_Information) > 0 AND
						JSON_VALUE(Activity_Meta_Information, '$.questionRandomisedBasedOn') = '1' AND
						JSON_QUERY(Activity_Meta_Information, '$.questionBreakdown') <> '[]')
BEGIN
	;WITH Activity_CTE AS 
    (
        SELECT main.Activity_Meta_Information,
			JSON_MODIFY(
				main.Activity_Meta_Information, 
				'$.questionBreakdown', 
				ISNULL(JSON_QUERY((SELECT 
								DISTINCT
								ISNULL(qqo.Section_Id, 0) AS id, 
								JSON_QUERY(qb.value, '$.valueCollection') AS valueCollection
							FROM 
								Activities a
							OUTER APPLY OPENJSON(a.Activity_Meta_Information,'$.questionBreakdown') AS qb
							LEFT JOIN Quiz_Question_Objects qqo ON qqo.Section_Name = JSON_VALUE(qb.value, '$.id') AND qqo.Quiz_Id = a.Activity_ID
							WHERE a.Activity_ID = main.Activity_Id  AND 
								  ISNUMERIC(JSON_VALUE(qb.value, '$.id')) = 0
							FOR JSON PATH)), JSON_QUERY(main.Activity_Meta_Information, '$.questionBreakdown'))) New_Activity_Meta_Information
		FROM Activities AS main
		WHERE main.Activity_Meta_Information IS NOT NULL AND 
			main.Activity_Meta_Information <> '' AND
			ISJSON(Activity_Meta_Information) > 0 AND
			JSON_VALUE(main.Activity_Meta_Information, '$.questionRandomisedBasedOn') = '1' AND
			JSON_QUERY(main.Activity_Meta_Information, '$.questionBreakdown') <> '[]' AND
			main.Activity_Type_Id = 3 	-- 3 for QUIZ activity
		ORDER BY main.Activity_ID
		OFFSET @Rowcount ROWS 
		FETCH NEXT @Batch ROWS ONLY
    )
	UPDATE Activity_CTE 
		SET Activity_Meta_Information = New_Activity_Meta_Information;
	SET @Rowcount =  @Rowcount + @@ROWCOUNT
END
GO