
IF NOT EXISTS(SELECT * FROM sys.objects WHERE [Type] = 'U' AND [Name] = 'Content_Provider_Permissions')
BEGIN
	CREATE TABLE Content_Provider_Permissions (
		Id UNIQUEIDENTIFIER NOT NULL,
		Rule_Id INT IDENTITY(1,1) NOT NULL,
		[Name] VARCHAR(255) NOT NULL,
		Mooc_Access NVARCHAR(MAX),
		Artifact_Access NVARCHAR(MAX),
		[Version] INT NOT NULL DEFAULT 1
	);

	ALTER TABLE Content_Provider_Permissions
	ADD CONSTRAINT PK_Content_Provider_Permissions_Id PRIMARY KEY (Id),
		CONSTRAINT UK_Content_Provider_Permissions_Rule_Id UNIQUE (Rule_Id),
		CONSTRAINT UK_Content_Provider_Permissions_Name UNIQUE ([Name]);
	
	DECLARE @columnId INT = (SELECT column_id FROM sys.all_columns WHERE object_id = OBJECT_ID('Entity_User_Defined_Field_Associations') AND Name = 'Context_Type')	
	IF EXISTS (SELECT 1 FROM SYS.EXTENDED_PROPERTIES WHERE [major_id] = OBJECT_ID('Entity_User_Defined_Field_Associations') AND [name] = N'MS_Description' AND minor_id = @columnId)
	BEGIN
		EXEC sys.sp_updateextendedproperty
		@name=N'MS_Description', 
		@value=N'1- Banner; 2 - Journey; 3 - Team; 4 - Content Provider' , 
		@level0type=N'SCHEMA',
		@level0name=N'dbo', 
		@level1type=N'TABLE',
		@level1name=N'Entity_User_Defined_Field_Associations',
		@level2type=N'COLUMN',
		@level2name=N'Context_Type'
	END
	ELSE
	BEGIN
		EXEC sys.sp_addextendedproperty
		@name=N'MS_Description', 
		@value=N'1- Banner; 2 - Journey; 3 - Team; 4 - Content Provider' , 
		@level0type=N'SCHEMA',
		@level0name=N'dbo', 
		@level1type=N'TABLE',
		@level1name=N'Entity_User_Defined_Field_Associations',
		@level2type=N'COLUMN',
		@level2name=N'Context_Type'
	END
END