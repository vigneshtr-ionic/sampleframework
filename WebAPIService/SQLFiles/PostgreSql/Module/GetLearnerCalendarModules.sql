DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS tblUsers;

CREATE TEMP TABLE tblParams AS 
    SELECT 
	@isFilter AS isFilter,
    @startdate AS startdate,
	@enddate AS enddate;
    
CREATE TEMP TABLE tblUsers AS (
   SELECT value::INT AS userId
    FROM json_array_elements_text(@userIds::json)
);

DO $$ 
DECLARE
    live INTEGER := 2;
    classroom INTEGER := 4;
    published INTEGER := 2;
    rePublished INTEGER := 4;
    v_isFilter BOOLEAN ;
    v_startdate DATE;
    v_enddate DATE;
   
BEGIN
    SELECT isFilter,startdate,enddate INTO v_isFilter,v_startdate,v_enddate FROM tblParams LIMIT 1;

    CREATE TEMP TABLE temp_results AS
    SELECT
    DISTINCT u.User_Id AS userId,
    u.Display_Name AS userFullName,
    u.Profile_Pic AS userImageUrl,
    m.Module_ID AS moduleId,
    m.Module_Name AS moduleName,
    m.Module_Description AS moduleDescription,
    m.Module_Metadata AS metaInformation,
    m.Module_Type AS moduleType,
    m.Module_Image_URL AS moduleImageUrl,
    m.Module_Publish_Date AS publishDate,
    m.Module_LessonId AS lessonId,
    m.Module_State AS state,
    ma.Is_Complete AS isComplete,
    (
        SELECT
            Count(1)
        FROM
            Module_Audiences
        WHERE
            Module_Id = m.Module_Id
    ) AS allLearnersCount,
    (
        SELECT
            Count(1)
        FROM
            Module_Audiences
        WHERE
            Module_Id = m.Module_Id
            AND Is_Complete = TRUE
    ) AS completedLearnersCount,
    ma.Audience_Metadata AS audienceMeta,
    ma.Completion_Due_Date AS moduleDate,
    ma.Enrollment_Type AS enrollmentType,
    (mdv.Discoverability_Settings::JSONB) AS discoverabilityData,
    ma.Participation_Log AS participationLog,
    s.Skill_ID AS skillId,
    s.Skill_Name AS skillName,
    m.Module_Cost AS moduleCost
FROM
    Module_Audiences ma
    INNER JOIN tblUsers ON tblUsers.userId = ma.User_Id
    INNER JOIN Modules m ON m.Module_ID = ma.Module_ID
    INNER JOIN Skills s ON s.Skill_ID = m.Skill_ID
    INNER JOIN Modules_Discoverability_View mdv ON mdv.Module_Id = m.Module_ID
    INNER JOIN Users u ON u.User_Id = ma.User_Id
    LEFT JOIN Module_Batches mb ON mb.Module_Id = m.Module_ID
    AND m.Module_Type = live
    WHERE
        (
            m.Module_Type IN (classroom, live)
            OR m.Module_State IN (published, rePublished)
        )
        AND (
            v_isFilter = false
            OR (
                v_isFilter = true
                AND (
                    CASE
                        WHEN m.Module_Type = classroom
                        AND mb.Batch_Start_Date BETWEEN startdate AND enddate THEN 1
                        WHEN m.Module_Type = live
                        AND (m.Module_Metadata ->> 'scheduledDate')::DATE BETWEEN startdate AND enddate THEN 1
                        ELSE CASE
                            WHEN ma.Completion_Due_Date BETWEEN startdate AND enddate THEN 1
                            ELSE 0
                        END
                    END
                ) = 1
            )
        );
END $$;

SELECT * FROM temp_results;