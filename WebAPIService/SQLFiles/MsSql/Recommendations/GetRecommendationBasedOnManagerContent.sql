DROP TABLE IF EXISTS #tmpModuleIds;
DROP TABLE IF EXISTS #tmpArtefactIds;
DROP TABLE IF EXISTS #tmpLearningItem;
DROP TABLE IF EXISTS #tmpManagerDetails;
DROP TABLE IF EXISTS #tblUserModules;

DECLARE @moduleConfig INT = 44;
DECLARE @clientEntitlements INT = 33;
DECLARE @isArtefactEnabled BIT = (
    SELECT 
        CASE WHEN JSON_VALUE(setting_value, '$.artifactModuleConfig.enabled') = 'true' THEN 1 ELSE 0 END 
    FROM Application_Settings 
    WHERE Setting_Id = @moduleConfig
);

DECLARE @isContentRetirementEnabled BIT = ISNULL((
    SELECT 1 
    FROM Application_Settings
    WHERE setting_id = @clientEntitlements 
      AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0);

CREATE TABLE #tmpManagerDetails (
    managerId INT,
    hasLearnerContext BIT
);

INSERT INTO #tmpManagerDetails
SELECT 
    Manager_Id,
    CASE 
        WHEN EXISTS(SELECT Value FROM OPENJSON(User_Contexts, '$') WHERE value = 2) THEN 1 ELSE 0 
    END
FROM 
    User_Managers um
    INNER JOIN Users u ON um.user_id = u.User_Id
WHERE 
    um.User_Id = @userId 
    AND Manager_Type_Id = 1;

CREATE TABLE #tmpModuleIds (
    moduleId INT
);

CREATE TABLE #tmpArtefactIds (
    id NVARCHAR(MAX)
);

CREATE TABLE #tmpLearningItem (
    id NVARCHAR(MAX),
    learningItemType INT,
    enrolledCount INT
);

CREATE TABLE #tblUserModules(
    Module_Id int
)

CREATE NONCLUSTERED INDEX idx_UserModulesId
ON #tblUserModules (Module_Id)

INSERT INTO #tblUserModules
Select Module_Id from Module_Audiences where user_Id = @userId 

INSERT INTO #tmpModuleIds
SELECT DISTINCT 
    ma.Module_ID 
FROM 
    Module_Audiences ma
    INNER JOIN MODULES m ON ma.Module_ID = m.Module_ID
    INNER JOIN Content_Providers_Modules_View cpmv ON m.Module_ID = cpmv.Module_ID
WHERE 
    ma.User_Id IN (SELECT MD.managerId FROM #tmpManagerDetails MD WHERE MD.hasLearnerContext = 1)
    AND ma.Enrollment_Type = 2 
    AND m.Allow_Self_Enrollment = 1
    AND (@moocPartnerIds IS NULL OR cpmv.Provider_Id IN (SELECT value FROM OPENJSON(@moocPartnerIds)))
    AND (
        @isContentRetirementEnabled <> 1 
        OR ISNULL(m.Is_Retired, 0) <> 1 
        OR DATEDIFF(SECOND, GETUTCDATE(), m.Removed_On) > 0
    );

INSERT INTO #tmpLearningItem
SELECT TOP 30 
    CAST(ma.Module_ID AS NVARCHAR(100)),
    1,
    COUNT(ma.User_Id) AS enrolledCount
FROM 
    Module_Audiences ma
    INNER JOIN MODULES m ON ma.module_id = m.module_id
    INNER JOIN #tmpModuleIds ON ma.Module_ID = #tmpModuleIds.moduleId
    LEFT JOIN #tblUserModules tbm on tbm.Module_Id = m.Module_ID
WHERE 
    ma.enrollment_type = 2 
    AND (
        m.Module_Type = 1 
        AND ISJSON(m.Module_Metadata) > 0 
        AND (CAST(JSON_VALUE(m.Module_Metadata, '$.versionSetting.isVersionEnabled') AS BIT) = 1 OR (tbm.Module_Id IS NULL))
    )
    AND m.Module_Type IN (1, 3) 
    AND m.Module_State IN (2, 4)
GROUP BY 
    ma.Module_ID 
ORDER BY 
    enrolledCount DESC;

IF @isArtefactEnabled = 1
BEGIN
    INSERT INTO #tmpArtefactIds
    SELECT DISTINCT 
        aa.Artifact_Id 
    FROM 
        Artifact_Audiences aa
        INNER JOIN Artifacts a ON aa.Artifact_Id = a.Artifact_Id
    WHERE 
        aa.User_Id IN (SELECT managerId FROM #tmpManagerDetails WHERE hasLearnerContext = 1)
        AND (@artifactTypes IS NULL OR a.Artifact_Provider_Type IN (SELECT value FROM OPENJSON(@artifactTypes)));

    INSERT INTO #tmpLearningItem
    SELECT TOP 30 
        aa.Artifact_Id,
        2,
        COUNT(aa.User_Id) AS enrolledCount
    FROM 
        Artifact_Audiences aa
        INNER JOIN #tmpArtefactIds ON aa.Artifact_Id = #tmpArtefactIds.id
    WHERE 
        NOT EXISTS (
            SELECT 1 
            FROM Artifact_Audiences aau 
            WHERE aau.User_Id = @userId 
              AND aau.Artifact_Id = aa.Artifact_Id
        )
    GROUP BY 
        aa.Artifact_Id 
    ORDER BY 
        enrolledCount DESC;
END;

SELECT TOP 30 
    id,
    learningItemType,
    RANK = ROW_NUMBER() OVER (ORDER BY enrolledCount DESC)
FROM 
    #tmpLearningItem
ORDER BY 
    enrolledCount DESC;
