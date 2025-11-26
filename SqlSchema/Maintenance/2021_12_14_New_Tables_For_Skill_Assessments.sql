IF NOT EXISTS (SELECT *
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = N'Skill_Assessments')
CREATE TABLE Skill_Assessments
(
    Skill_Assessment_Id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    Skill_Id INT NOT NULL,
    Assessment_Type INT NOT NULL,
    Assessment_Config NVARCHAR(MAX) NOT NULL,
    Target_Proficiency INT NULL,
    Created_On DATETIME DEFAULT GETUTCDATE(),
    Updated_On DATETIME DEFAULT GETUTCDATE()
);
GO


IF NOT EXISTS (SELECT *
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = N'Skill_User_Assessments')
CREATE TABLE Skill_User_Assessments
(
    Skill_User_Assessment_Id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    Skill_Id INT NOT NULL,
    Assessment_Type INT NOT NULL,
    Assessment_Config NVARCHAR(MAX) NOT NULL,
    User_Id INT NOT NULL,
    Assessment_Entity_Id NVARCHAR(200) NULL,
    Status INT NOT NULL DEFAULT 0,
    Assessment_Result NVARCHAR(200),
    Created_On DATETIME DEFAULT GETUTCDATE(),
    Updated_On DATETIME DEFAULT GETUTCDATE()
);
GO


EXEC sys.sp_addextendedproperty 
@name=N'MS_Description', 
@value=N'1-CODERBYTE, 2-QUIZ, 3-EVALUATION, 4-ADAPTIVE_ASSESSMENT, 5-HACKEREARTH' , 
@level0type=N'SCHEMA',
@level0name=N'dbo', 
@level1type=N'TABLE',
@level1name=N'Skill_Assessments',
@level2type=N'COLUMN',
@level2name=N'Assessment_Type'


EXEC sys.sp_addextendedproperty 
@name=N'MS_Description', 
@value=N'1-CODERBYTE, 2-QUIZ, 3-EVALUATION, 4-ADAPTIVE_ASSESSMENT, 5-HACKEREARTH' , 
@level0type=N'SCHEMA',
@level0name=N'dbo', 
@level1type=N'TABLE',
@level1name=N'Skill_User_Assessments',
@level2type=N'COLUMN',
@level2name=N'Assessment_Type'