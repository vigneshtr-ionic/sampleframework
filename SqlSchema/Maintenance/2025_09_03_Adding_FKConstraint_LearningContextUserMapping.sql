-- Remove the affected entries
DELETE lm
FROM Learning_Context_User_Mapping lm
LEFT JOIN users u ON lm.User_Id = u.User_Id
WHERE u.User_Id IS NULL;
GO

-- Adding Foreign Key Constraint
IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = 'fk_learning_context_user'
      AND parent_object_id = OBJECT_ID('Learning_Context_User_Mapping')
)
BEGIN
    ALTER TABLE Learning_Context_User_Mapping
    ADD CONSTRAINT fk_learning_context_user
    FOREIGN KEY (User_Id) 
    REFERENCES Users(User_Id);
END
GO