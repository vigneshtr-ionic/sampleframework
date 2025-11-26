IF NOT EXISTS (
    SELECT 1 
    FROM sys.objects 
    WHERE object_id = OBJECT_ID(N'dbo.Reclassified_Skill_User_Content_Mapping') 
      AND type = N'U'
)
BEGIN
    CREATE TABLE dbo.Reclassified_Skill_User_Content_Mapping
    (
        User_Id INT NOT NULL,
        Content_Id NVARCHAR(50) NOT NULL,
        Content_Type NVARCHAR(50) NOT NULL, -- e.g., 'module', 'artifact', etc.
        Skill_Id INT NOT NULL,
        Disprz_Skill_Id INT NOT NULL,
        Created_On DATETIME NOT NULL DEFAULT GETDATE(),

        CONSTRAINT PK_Reclassified_Skill_User_Content_Mapping 
            PRIMARY KEY (User_Id, Content_Id, Content_Type, Skill_Id, Disprz_Skill_Id),

        CONSTRAINT FK_reclassified_user 
            FOREIGN KEY (User_Id) REFERENCES dbo.Users(User_Id),

        CONSTRAINT FK_reclassified_skill 
            FOREIGN KEY (Skill_Id) REFERENCES dbo.Skills(Skill_Id)
    );
END;
