/****** Object:  StoredProcedure [dbo].[GetTargetProficiencyOfSkillsForUser]    Script Date: 12-02-2025 07:34:55 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetTargetProficiencyOfSkillsForUser]
    @userId INT,  
    @skillIdsJson NVARCHAR(MAX) = NULL,  
    @includeOnlyDefaultSkillMapping BIT = 0,
	@userIdsJson NVARCHAR(MAX) = NULL
AS  
BEGIN   

    DROP TABLE IF EXISTS #tblMappingIds;
	CREATE TABLE #tblMappingIds (
    Mapping_ID NVARCHAR(MAX)
);
    DECLARE @USER_CONTEXT__LEARNER INT = 2;
	DECLARE @applyUserIdJson BIT = (
        CASE 
            WHEN EXISTS (SELECT 1 FROM OPENJSON(ISNULL(@userIdsJson, '[]')))
                THEN 1
            ELSE 0
        END
	);
DECLARE @tempTblQuery NVARCHAR(MAX) = N'
   INSERT INTO #tblMappingIds (Mapping_ID)
    SELECT 
        CAST(Mapping_Id AS NVARCHAR(MAX)) AS Mapping_ID
    FROM Udfs_mapping_Field_Value_Associations AS UMFVA
    INNER JOIN user_meta_data AS UMD 
        ON UMD.Field_id = UMFVA.Field_Id AND 
            TRY_CAST(UMD.Field_Value as INT) IS NOT NULL AND 
            UMD.Field_Value = UMFVA.List_Item_Id AND 
			'+ IIF(@applyUserIdJson = 1,
			'UMD.User_Id IN(SELECT CAST(value AS INT) FROM OPENJSON(@userIdsJson))',
			'UMD.User_Id = @userId'
			)+' 
			
    GROUP BY Mapping_Id
    HAVING (Count(DISTINCT UMFVA.Field_Id)) = 
            (SELECT Count(DISTINCT UMFVA1.Field_Id) FROM Udfs_mapping_Field_Value_Associations AS UMFVA1 WHERE UMFVA1.Mapping_Id = UMFVA.Mapping_Id)
    AND (STRING_AGG(CONCAT(CAST(UMFVA.Field_Id AS NVARCHAR(MAX)), '':'', CAST(UMFVA.List_Item_Id AS NVARCHAR(MAX))), ''#'') WITHIN GROUP (ORDER BY UMFVA.Field_Id, UMFVA.List_Item_Id)) =
        (STRING_AGG(CONCAT(CAST(UMD.Field_Id AS NVARCHAR(MAX)), '':'', CAST(UMD.Field_Value AS NVARCHAR(MAX))), ''#'') WITHIN GROUP (ORDER BY UMFVA.Field_Id, UMFVA.List_Item_Id))';

exec sp_executesql @tempTblQuery, N'@userId INT,@userIdsJson NVARCHAR(MAX)',@userId,@userIdsJson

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
            ROW_NUMBER() OVER (PARTITION BY Skill_ID ORDER BY Is_Default_Skill_Mapping DESC, Updated_On DESC) AS rankMo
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
				'+ IIF(@applyUserIdJson = 1,
				'[SUM].User_Id IN (SELECT CAST(value AS INT) FROM OPENJSON(@userIdsJson))',
				'[SUM].User_Id = @userId')
				+' AND 
                    [SUM].User_Context_Id = @USER_CONTEXT__LEARNER
            '+ IIF(@applySkillFilter = 1, '
                INNER JOIN OPENJSON(@skillIdsJson) 
                WITH (
                    Skill_Id INT ''$''
                ) AS SI ON SI.Skill_Id = UMSA.Skill_Id
            ', '') +'

            '+ IIF(@includeOnlyDefaultSkillMapping = 0, '
                WHERE [SUM].IS_User_Self_Enrolled = 0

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
                ', '') +'                WHERE 
                    '+
					IIF(@applyUserIdJson = 1,
					'User_Id IN(SELECT CAST(value AS INT) FROM OPENJSON(@userIdsJson))',
					'User_Id = @userId')
					+' AND 
                    User_Context_Id = @USER_CONTEXT__LEARNER AND 
                    ISNULL(Target_Proficiency_Level, 0) > 0
            ', '') +'
        ) AS Result
    ) AS Result
    WHERE Result.rankMo = 1';

    EXEC sp_executesql @query, N'
    @userId INT,
    @skillIdsJson NVARCHAR(MAX),
	@USER_CONTEXT__LEARNER INT,
	@userIdsJson NVARCHAR(MAX)', 
    @userId,
    @skillIdsJson,
	@USER_CONTEXT__LEARNER,
	@userIdsJson;

    DROP TABLE IF EXISTS #tblMappingIds;
END
GO