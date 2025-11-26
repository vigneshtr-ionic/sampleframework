/****** Object:  StoredProcedure [dbo].[GetModulesForAdmin]    Script Date: 18/03/2024 11:47:15 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetModulesForAdmin]
    @searchText NVARCHAR(MAX) = NULL,
    @offset INT = 0,
    @fetchCount INT = 20,
    @versionLocaleText NVARCHAR(100) = 'Version',
    @activityType INT = NULL
AS
BEGIN
    SET @searchText =  REPLACE(@searchText,'''','''''');
    DECLARE @sql NVARCHAR(MAX);
    
    SET @sql = '
    SELECT 
        m.Module_ID AS ModuleId,
        CASE  WHEN CAST(ISNULL(JSON_VALUE(m.Module_Metadata, ''$.versionSetting.isVersionEnabled''), 0) AS BIT) = 1 
              THEN m.Module_Name + '' ( '' + @versionLocaleText + '' '' + m.Version_Name + '' )''
              ELSE m.Module_Name 
        END AS ModuleName,
        s.Skill_Name AS SkillName
    FROM Modules m
    JOIN Skills s ON m.Skill_ID = s.Skill_ID
    ';

    IF @activityType IS NOT NULL
    BEGIN
        SET @sql += ' 
        INNER JOIN Module_Activities_Mapping mam ON m.Module_ID = mam.Module_ID
        INNER JOIN Activities a ON mam.Activity_ID = a.Activity_ID ';
    END
    
    SET @sql += '
    WHERE (ISNULL(@searchText, '''') = '''' OR m.Module_Name LIKE @searchText + ''%'')
      AND ISJSON(m.Module_Metadata) = 1 ';
      
    IF @activityType IS NOT NULL
    BEGIN
        SET @sql += '
        AND a.Activity_Type_Id = @activityType 
        GROUP BY m.Module_ID, m.Module_Name, m.Module_Metadata, m.Version_Name, s.Skill_Name';
    END

    SET @sql += '
    ORDER BY m.Module_Name
    OFFSET @offset ROWS FETCH NEXT @fetchCount ROWS ONLY';

    EXEC sp_executesql @sql, N'@searchText NVARCHAR(MAX), @offset INT, @fetchCount INT, @versionLocaleText NVARCHAR(100), @activityType INT',
                       @searchText, @offset, @fetchCount, @versionLocaleText, @activityType;
END
GO