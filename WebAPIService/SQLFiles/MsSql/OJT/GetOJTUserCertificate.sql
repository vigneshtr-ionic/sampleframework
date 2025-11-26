SELECT 
    OJT.OJT_Name AS ojtName,
    End_Date AS completedOn,
    OJT.OJT_Meta_Data AS metaData 
FROM 
    OJT_Audience_Summary
JOIN 
    OJT ON OJT_Audience_Summary.OJT_Id = OJT.OJT_Id
WHERE 
    OJT.OJT_Id = @ojtId 
    AND Audience_User_Id = @userId
