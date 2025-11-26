UPDATE Module_Audiences
SET 
    Completion_Due_Date = CASE 
        WHEN @isRepublish = 1 AND Completion_Due_Date = '1753-01-01 00:00:00' THEN @newModuleDue
        WHEN @isRepublish = 0 THEN @newModuleDue
        ELSE Completion_Due_Date 
    END,
    Updated_On = CURRENT_TIMESTAMP
WHERE 
    Module_Id = @moduleId;