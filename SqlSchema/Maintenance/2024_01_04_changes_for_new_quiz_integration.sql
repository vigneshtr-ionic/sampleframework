IF NOT EXISTS (SELECT TYPE_ID From Constants_Activity_Types where Type_Id = 13) 
    BEGIN
        INSERT INTO Constants_Activity_Types values (13, 'New Objective Quiz')
    END
GO