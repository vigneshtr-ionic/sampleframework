DECLARE @isMultiSkillTaggingEnabled BIT;
SET @isMultiSkillTaggingEnabled = dbo.IsMultiSkillTaggingEnabledForLXP();


DECLARE @Disprz_Skill_Id INT;
SELECT @Disprz_Skill_Id = Disprz_Skill_Id 
FROM Skills 
WHERE Skill_ID = @skillId;

drop table if exists #tmpModule

CREATE TABLE #tmpModule
    (
         moduleId INT,
         modulename NVARCHAR(150)
    )
INSERT INTO #tmpModule
SELECT 
    Module_Id AS moduleId,
    Module_Name AS moduleName
FROM Modules M
CROSS APPLY OPENJSON(M.All_Skill_Ids) j
JOIN Skills S 
    ON S.Disprz_Skill_Id = TRY_CAST(j.value AS INT)
WHERE 
    ISJSON(M.All_Skill_Ids) = 1
    AND TRY_CAST(j.value AS INT) = @Disprz_Skill_Id
    AND @isMultiSkillTaggingEnabled = 1

UNION

SELECT 
    Module_Id AS moduleId,
    Module_Name AS moduleName
FROM Modules M
where M.Skill_ID = @skillId;

SELECT Count(DISTINCT A.Module_ID)
FROM #tmpModule T
INNER JOIN Skill_Master_Modules_Accessibility_View A
    ON A.Module_ID = T.moduleId
    AND A.User_Id = @userId
    AND A.Skill_Id = @skillId;