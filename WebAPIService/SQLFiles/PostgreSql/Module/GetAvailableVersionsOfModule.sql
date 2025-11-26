DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS tblModules;

SELECT 
@getOnlyEnrolled AS getOnlyEnrolled,
@parentModuleId AS parentModuleId,
@getOnlyPublished AS getOnlyPublished,
@userId AS userId
INTO tblParams;

DO $$
DECLARE
    query TEXT;
	published INT := 2;
	republished INT := 4;
	v_getOnlyEnrolled BOOLEAN;
	v_parentModuleId INT;
	v_getOnlyPublished BOOLEAN;
	v_userId INT;
BEGIN
	SELECT getOnlyEnrolled, parentModuleId, getOnlyPublished, userId INTO v_getOnlyEnrolled, v_parentModuleId, v_getOnlyPublished, v_userId FROM tblParams LIMIT 1;
	
    query := 
   'CREATE TEMP TABLE tblModules AS
    SELECT 
        m.Module_Id AS moduleId,
        m.Version_Number AS versionNumber,
        m.Version_Name AS versionName,
        m.Parent_Module_Id AS parentModuleId,
        m.Module_State AS versionModuleState,
        COALESCE((m.Module_Metadata->>''$.isReopened'')::boolean, FALSE) AS isVersionReopened
    FROM Modules m
    ' || CASE WHEN v_getOnlyEnrolled = true THEN 'JOIN Module_Audiences ma ON m.Module_Id = ma.Module_Id ' ELSE ' ' END || '
    WHERE 
        m.Parent_Module_Id = ' || v_parentModuleId || ' 
        ' || CASE WHEN v_getOnlyEnrolled = true THEN 'AND ma.User_Id = ' || v_userId || ' ' ELSE ' ' END || '
        AND (' || v_getOnlyPublished || ' = false OR m.Module_State IN (' || published || ', ' || republished || '))
        AND m.Module_Metadata IS JSON';

    EXECUTE query;
END $$;

SELECT * FROM tblModules ORDER BY versionNumber DESC;