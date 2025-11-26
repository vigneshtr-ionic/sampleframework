IF OBJECT_ID ('Module_Attribute_Definitions', 'U') IS NULL
BEGIN
CREATE TABLE Module_Attribute_Definitions
(
	Attribute_Id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
	Attribute_Name NVARCHAR(150),
	Attribute_Description NVARCHAR(MAX),
	Attribute_Type NVARCHAR(50),
	Attribute_MetaData NVARCHAR(MAX),
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Module_Attribute_Definitions] ADD  CONSTRAINT [DF_SKI_Module_Attribute_Definitions_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO

IF OBJECT_ID ('Module_Attribute_Definitions_DELETED', 'U') IS NULL
BEGIN
CREATE TABLE Module_Attribute_Definitions_DELETED
(
	Attribute_Id INT NOT NULL PRIMARY KEY,
	Attribute_Name NVARCHAR(150),
	Attribute_Description NVARCHAR(MAX),
	Attribute_Type NVARCHAR(50),
	Attribute_MetaData NVARCHAR(MAX),
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Module_Attribute_Definitions_DELETED] ADD  CONSTRAINT [DF_SKI_Module_Attribute_Definitions_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO

IF OBJECT_ID ('Module_Attribute_Values', 'U') IS NULL
BEGIN
CREATE TABLE Module_Attribute_Values
(
	Global_Row_Id TIMESTAMP NOT NULL PRIMARY KEY,
	Module_Id INT NOT NULL FOREIGN KEY REFERENCES Modules(Module_Id),
	Attribute_Id INT NOT NULL  FOREIGN KEY REFERENCES Module_Attribute_Definitions(Attribute_Id),
	Attribute_Value NVARCHAR(MAX),
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Module_Attribute_Values] ADD  CONSTRAINT [DF_SKI_Module_Attribute_Values_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO

IF OBJECT_ID ('Module_Attribute_Values_DELETED', 'U') IS NULL
BEGIN
CREATE TABLE Module_Attribute_Values_DELETED
(
	Global_Row_Id TIMESTAMP NOT NULL PRIMARY KEY,
	Module_Id INT NOT NULL,
	Attribute_Id INT NOT NULL,
	Attribute_Value NVARCHAR(MAX),
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Module_Attribute_Values_DELETED] ADD  CONSTRAINT [DF_SKI_Module_Attribute_Values_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO