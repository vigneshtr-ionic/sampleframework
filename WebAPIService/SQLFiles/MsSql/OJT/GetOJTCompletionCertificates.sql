SELECT
    ojt.OJT_id AS ojtId,
    ojt.OJT_Name AS ojtName,
    ojt.OJT_Meta_Data AS metaData,
    ojtUser.Completed_On AS completedOn
FROM
    OJT_Audience_Summary AS ojtUser
INNER JOIN
    OJT AS ojt ON ojtUser.OJT_id = ojt.OJT_id
WHERE
    ojtUser.Audience_User_Id = @userId
    AND ojt.OJT_Meta_Data IS NOT NULL;