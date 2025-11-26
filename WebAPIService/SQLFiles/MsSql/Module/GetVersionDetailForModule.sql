DECLARE @published INT = 2;
DECLARE @rePublished INT = 4;
WITH cteMaxVersion AS(
    SELECT
        TOP 1 m.Module_Id AS maxVersionmoduleId,
        m.Parent_Module_Id AS maxVersionParentId
    FROM
        Modules m
    WHERE
        m.Parent_Module_Id = @parentModuleId
        AND (
            m.Module_State IN (@published, @rePublished)
            OR CAST(
                ISNULL(JSON_VALUE(m.Module_Metadata, '$.isReopened'), 0) AS BIT
            ) = 1
        )
    ORDER BY
        m.Version_Number DESC
),
cteModuleIds AS(
    SELECT
        Value AS moduleId
    FROM
        OPENJSON(@moduleIds)
)
SELECT
    ISNULL(md.Module_Id, 0) AS moduleId,
    md.Parent_Module_Id AS parentModuleId,
    md.Version_Number AS versionNumber,
    md.Version_Name AS versionName,
    md.Module_State AS versionModuleState,
    CAST(
        ISNULL(JSON_VALUE(md.Module_Metadata, '$.isReopened'), 0) AS BIT
    ) AS isVersionReopened,
    IIF(md.Module_Id = maxVersionmoduleId, 1, 0) AS isLatestVersion
FROM
    Modules md
    JOIN cteModuleIds AS mds ON mds.moduleId = md.Module_ID
    LEFT JOIN cteMaxVersion ON cteMaxVersion.maxVersionParentId = md.Parent_Module_Id
    AND ISJSON(md.Module_Metadata) > 0