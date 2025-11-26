DROP TABLE IF EXISTS #tblUserModules;
DROP TABLE IF EXISTS #tmpUserIds;
DROP TABLE IF EXISTS #tmpLearningItem;

DECLARE @udfValue INT = (
    SELECT Field_Value 
    FROM User_Meta_Data 
    WHERE User_Id = @userId AND Field_Id = @udfId
);

DECLARE @rank INT = 0;
DECLARE @moduleConfig INT = 44;
DECLARE @clientEntitlements INT = 33;

DECLARE @isArtefactEnabled BIT = (
    SELECT CASE 
        WHEN JSON_VALUE(setting_value, '$.artifactModuleConfig.enabled') = 'true' THEN 1 
        ELSE 0 
    END 
    FROM Application_Settings 
    WHERE Setting_Id = @moduleConfig
);

DECLARE @isContentRetirementEnabled BIT = ISNULL((
    SELECT 1 
    FROM Application_Settings 
    WHERE setting_id = @clientEntitlements AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0);

CREATE TABLE #tmpLearningItem (
    id NVARCHAR(MAX),
    learningItemType INT,
    enrolledCount INT
);

IF @udfValue IS NOT NULL
BEGIN
    CREATE TABLE #tmpUserIds (
        userId INT
    );

    INSERT INTO #tmpUserIds
    SELECT DISTINCT USER_ID 
    FROM User_Meta_Data 
    WHERE Field_Id = @udfId AND Field_Value = @udfValue;

    CREATE TABLE #tblUserModules(
        Module_Id int
    )

    CREATE NONCLUSTERED INDEX idx_UserModulesId
    ON #tblUserModules (Module_Id)

    INSERT INTO #tblUserModules
    Select Module_Id from Module_Audiences where user_Id = @userId 

    INSERT INTO #tmpLearningItem
    SELECT TOP 100 
        CAST(ma.Module_ID AS NVARCHAR(100)),
        1,
        COUNT(ma.User_Id) AS enrolledCount
    FROM Module_Audiences ma
    INNER JOIN MODULES m ON m.module_id = ma.module_id
    INNER JOIN Content_Providers_Modules_View cpmv ON m.Module_ID = cpmv.Module_ID
    INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId
    LEFT JOIN #tblUserModules tbm on tbm.Module_Id = m.Module_ID
    WHERE ma.enrollment_type = 2 
      AND (
          (m.Module_Type = 1 AND ISJSON(m.Module_Metadata) > 0 AND CAST(JSON_VALUE(m.Module_Metadata, '$.versionSetting.isVersionEnabled') AS BIT) = 1) 
          OR (tbm.Module_Id IS NULL)
      )
      AND m.Module_type IN (1, 3) 
      AND m.Module_State IN (2, 4)
      AND (@moocPartnerIds IS NULL OR cpmv.Provider_Id IN (SELECT value FROM OPENJSON(@moocPartnerIds)))
      AND (@isContentRetirementEnabled <> 1 OR ISNULL(m.Is_Retired, 0) <> 1 OR DATEDIFF(SECOND, GETUTCDATE(), m.Removed_On) > 0)
    GROUP BY ma.Module_ID 
    ORDER BY enrolledCount DESC;

    IF @isArtefactEnabled = 1
    BEGIN
        INSERT INTO #tmpLearningItem
        SELECT TOP 100 
            aa.Artifact_Id,
            2,
            COUNT(aa.User_Id) AS enrolledCount
        FROM Artifact_Audiences aa
        INNER JOIN Artifacts a ON aa.Artifact_Id = a.Artifact_Id
        INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId
        WHERE NOT EXISTS (
            SELECT 1 
            FROM Artifact_Audiences aau 
            WHERE aau.User_Id = @userId AND aau.Artifact_Id = aa.Artifact_Id
        )
          AND (@artifactTypes IS NULL OR a.Artifact_Provider_Type IN (SELECT value FROM OPENJSON(@artifactTypes)))
        GROUP BY aa.Artifact_Id 
        ORDER BY enrolledCount DESC;
    END
END

SELECT TOP 30 
    id,
    learningItemType,
    rank = ROW_NUMBER() OVER (ORDER BY enrolledCount DESC)
FROM #tmpLearningItem
ORDER BY enrolledCount DESC;

DROP TABLE IF EXISTS #tmpLearningItem;
DROP TABLE IF EXISTS #tmpUserIds;
