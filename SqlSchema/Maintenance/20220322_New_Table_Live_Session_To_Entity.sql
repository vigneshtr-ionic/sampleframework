IF NOT EXISTS (SELECT *
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = N'Live_Session_To_Entity_Mappings')
CREATE TABLE Live_Session_To_Entity_Mappings(
	Global_Row_Id TIMESTAMP NOT NULL,
	Entity_Id INT NOT NULL PRIMARY KEY,
	Entity_Type INT NOT NULL,
	Live_Session_Provider_Id NVARCHAR (100) NOT NULL,
	Live_Session_Provider_Type INT NOT NULL,
	Mapping_Meta_Data NVARCHAR (MAX) NULL,
	Created_On DATETIME DEFAULT GETUTCDATE(),
        Updated_On DATETIME DEFAULT GETUTCDATE()
);
GO

IF NOT EXISTS (SELECT *
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = N'Live_Session_To_Entity_Module_Audiences')
BEGIN
CREATE TABLE Live_Session_To_Entity_Module_Audiences
(
    Global_Row_Id TIMESTAMP NOT NULL,
	Entity_ID INT NOT NULL,
	User_Id INT NOT NULL,
	Audience_Metadata NVARCHAR(MAX) NULL,
	Is_Complete BIT NOT NULL DEFAULT 0,
	Completed_On DATETIME NULL,
	Participant_Duration INT NULL DEFAULT 0,
    Created_On DATETIME DEFAULT GETUTCDATE(),
    Updated_On DATETIME DEFAULT GETUTCDATE(),
CONSTRAINT [PK_Live_Session_To_Entity_Module_Audiences] PRIMARY KEY CLUSTERED 
(
	Entity_ID ASC,
	User_Id ASC
)
)

ALTER TABLE Live_Session_To_Entity_Module_Audiences  WITH CHECK ADD  CONSTRAINT FK_Live_Session_To_Entity_Module_Audiences_Users FOREIGN KEY(User_Id)
REFERENCES Users (User_Id)

ALTER TABLE Live_Session_To_Entity_Module_Audiences CHECK CONSTRAINT [FK_Live_Session_To_Entity_Module_Audiences_Users]

ALTER TABLE Live_Session_To_Entity_Module_Audiences  WITH CHECK ADD  CONSTRAINT FK_Live_Session_To_Entity_Module_Audiences_Entity_Mappings FOREIGN KEY(Entity_ID)
REFERENCES Live_Session_To_Entity_Mappings (Entity_ID)

ALTER TABLE Live_Session_To_Entity_Module_Audiences CHECK CONSTRAINT FK_Live_Session_To_Entity_Module_Audiences_Entity_Mappings

END
GO