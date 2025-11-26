ALTER TABLE Constants_User_Contexts 
    ALTER COLUMN User_Context_Name nvarchar(25) NOT NULL;
GO

UPDATE Constants_User_Contexts
    SET User_Context_Name = N'{term_administrator_1}'
    WHERE User_Context_Id = 3 and User_Context_Name = 'Administrator' and User_Context_Segment = 'Corporate'
GO