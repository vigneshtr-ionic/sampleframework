WITH tblVariables AS (
	SELECT 2 AS published,
	4 AS rePublished
),
cteMaxVersion AS (
    SELECT
        m.Module_Id AS maxVersionModuleId,
        m.Parent_Module_Id AS maxVersionParentId
    FROM
        Modules m
    WHERE
        m.Parent_Module_Id = @parentModuleId
        AND (
            m.Module_State IN ((SELECT published FROM tblVariables), (SELECT rePublished FROM tblVariables))
            OR COALESCE(
                (m.Module_Metadata->>'isReopened')::boolean,
                FALSE
            ) = TRUE
        )
    ORDER BY
        m.Version_Number DESC
    LIMIT 1
),
cteModuleIds AS (
    SELECT
        value::int AS moduleId
    FROM
        jsonb_array_elements_text(@moduleIds::jsonb)
)
SELECT
    COALESCE(md.Module_Id, 0) AS moduleId,
    md.Parent_Module_Id AS parentModuleId,
    md.Version_Number AS versionNumber,
    md.Version_Name AS versionName,
    md.Module_State AS versionModuleState,
    COALESCE(
        (md.Module_Metadata->>'isReopened')::boolean,
        FALSE
    ) AS isVersionReopened,
    CASE
        WHEN md.Module_Id = cteMaxVersion.maxVersionModuleId THEN 1
        ELSE 0
    END AS isLatestVersion
FROM
    Modules md
    JOIN cteModuleIds mds ON mds.moduleId = md.Module_Id
    LEFT JOIN cteMaxVersion ON cteMaxVersion.maxVersionParentId = md.Parent_Module_Id
    AND md.Module_Metadata IS JSON;