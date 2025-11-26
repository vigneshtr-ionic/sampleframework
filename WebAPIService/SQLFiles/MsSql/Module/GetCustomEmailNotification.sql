SELECT 
CASE 
    WHEN EXISTS (
        SELECT 1
        FROM 
            Custom_email_notification CEN
        JOIN 
            Modules M ON M.Module_ID = CEN.Module_Id
        WHERE
            M.Module_ID = @moduleId
            ) 
    THEN 1 
    ELSE 0 
END AS Result;