DECLARE @tblPartnerCourseId TABLE (partnerCourseId nvarchar(300))
INSERT INTO
    @tblPartnerCourseId
SELECT
    value
FROM
    string_split(@partnerCourseIds, ',')
SELECT
    M.module_id AS moduleId,
    M.skill_id AS skillId,
    Mcc.partner_id AS partnerId,
    Mcc.Partner_Course_ID AS partnerCourseId,
    Mcc.MOOC_Course_ID AS moocCourseId
FROM
    Modules AS M
    JOIN MOOC_Course_Catalog AS Mcc ON M.Module_LessonId = Mcc.MOOC_Course_ID
    JOIN @tblPartnerCourseId AS PCIds ON Mcc.Partner_Course_ID = PCIds.partnerCourseId
WHERE
    Mcc.Partner_ID = @partnerId
    AND M.module_type = @moocModuleType