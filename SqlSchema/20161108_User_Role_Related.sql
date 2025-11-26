/* To prevent any potential data loss issues, you should review this script in detail before running it outside the context of the database designer.*/

-- 1.  User Role Permissions

BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
ALTER TABLE dbo.Constants_Role_Permissions ADD
	User_Role_Permission_Level nvarchar(20) NOT NULL CONSTRAINT DF_Constants_Role_Permissions_User_Role_Permission_Level DEFAULT 'Product',
	User_Role_Permission_Context_Id int NOT NULL CONSTRAINT DF_Constants_Role_Permissions_User_Role_Permission_Context_Id DEFAULT 3
GO
ALTER TABLE dbo.Constants_Role_Permissions SET (LOCK_ESCALATION = TABLE)
GO
COMMIT


UPDATE Constants_Role_Permissions SET User_Role_Permission_Level = 'Product' WHERE User_Role_Permission_ID IN (1, 5, 6,  12, 18)
UPDATE Constants_Role_Permissions SET User_Role_Permission_Level = 'Skill' WHERE User_Role_Permission_ID IN (2, 3, 4, 13, 14, 15, 16, 17)
UPDATE Constants_Role_Permissions SET User_Role_Permission_Level = 'Course' WHERE User_Role_Permission_ID IN (7)
UPDATE Constants_Role_Permissions SET User_Role_Permission_Level = 'Network' WHERE User_Role_Permission_ID IN (8, 9, 10, 11)

UPDATE Constants_Role_Permissions SET User_Role_Permission_Context_Id = 1 WHERE User_Role_Permission_ID IN (1, 2, 13, 14, 15, 16, 17)
UPDATE Constants_Role_Permissions SET User_Role_Permission_Context_Id = 2 WHERE User_Role_Permission_ID IN (3, 4)
UPDATE Constants_Role_Permissions SET User_Role_Permission_Context_Id = 3 WHERE User_Role_Permission_ID IN (5, 18)
UPDATE Constants_Role_Permissions SET User_Role_Permission_Context_Id = 4 WHERE User_Role_Permission_ID IN (6, 7, 8, 9, 11 )
UPDATE Constants_Role_Permissions SET User_Role_Permission_Context_Id = 5 WHERE User_Role_Permission_ID IN (10)
UPDATE Constants_Role_Permissions SET User_Role_Permission_Context_Id = 7 WHERE User_Role_Permission_ID IN (12)


--2. Users

/* To prevent any potential data loss issues, you should review this script in detail before running it outside the context of the database designer.*/
BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
ALTER TABLE dbo.Users ADD
	User_Contexts nvarchar(50) NOT NULL CONSTRAINT DF_Users_User_Contexts DEFAULT '[]'
GO
ALTER TABLE dbo.Users SET (LOCK_ESCALATION = TABLE)
GO
COMMIT


-- 3. Users Deleted
BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
ALTER TABLE dbo.Users_DELETED ADD
	User_Contexts nvarchar(50) NOT NULL CONSTRAINT DF_Users_DELETED_User_Contexts DEFAULT '[]'
GO
ALTER TABLE dbo.Users_DELETED SET (LOCK_ESCALATION = TABLE)
GO
COMMIT



GO

--4. New Table User_Product_Permissions

GO

/****** Object:  Table [dbo].[User_Product_Permissions]    Script Date: 11/9/2016 12:28:49 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[User_Product_Permissions](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[User_Role_Permission_Id] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Product_Permissions] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO

ALTER TABLE [dbo].[User_Product_Permissions] ADD  CONSTRAINT [DF_User_Product_Permissions_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO

ALTER TABLE [dbo].[User_Product_Permissions]  WITH CHECK ADD  CONSTRAINT [FK_User_Product_Permissions_Constants_Role_Permissions] FOREIGN KEY([User_Role_Permission_Id])
REFERENCES [dbo].[Constants_Role_Permissions] ([User_Role_Permission_Id])
GO

ALTER TABLE [dbo].[User_Product_Permissions] CHECK CONSTRAINT [FK_User_Product_Permissions_Constants_Role_Permissions]
GO

ALTER TABLE [dbo].[User_Product_Permissions]  WITH CHECK ADD  CONSTRAINT [FK_User_Product_Permissions_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO

ALTER TABLE [dbo].[User_Product_Permissions] CHECK CONSTRAINT [FK_User_Product_Permissions_Users]
GO

--5. Skill_Users_Mapping
BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
EXECUTE sp_rename N'dbo.Skill_Users_Mapping.User_Engagement_Type', N'Tmp_User_Context_Id_4', 'COLUMN' 
GO
EXECUTE sp_rename N'dbo.Skill_Users_Mapping.Tmp_User_Context_Id_4', N'User_Context_Id', 'COLUMN' 
GO
ALTER TABLE dbo.Skill_Users_Mapping ADD
	Skill_User_Role_Name nvarchar(200) NOT NULL CONSTRAINT DF_Skill_Users_Mapping_Skill_User_Role_Name DEFAULT ''
GO
ALTER TABLE dbo.Skill_Users_Mapping SET (LOCK_ESCALATION = TABLE)
GO
COMMIT





--6. Skill_Users_Mapping_Deleted
/* To prevent any potential data loss issues, you should review this script in detail before running it outside the context of the database designer.*/
BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
EXECUTE sp_rename N'dbo.Skill_Users_Mapping_DELETED.User_Engagement_Type', N'Tmp_User_Context_Id_5', 'COLUMN' 
GO
EXECUTE sp_rename N'dbo.Skill_Users_Mapping_DELETED.Tmp_User_Context_Id_5', N'User_Context_Id', 'COLUMN' 
GO
ALTER TABLE dbo.Skill_Users_Mapping_DELETED ADD
	Skill_User_Role_Name nvarchar(200) NOT NULL CONSTRAINT DF_Skill_Users_Mapping_DELETED_Skill_User_Role_Name DEFAULT ''
GO
ALTER TABLE dbo.Skill_Users_Mapping_DELETED SET (LOCK_ESCALATION = TABLE)
GO
COMMIT


-- 7. Constants_User_Contexts


GO
/****** Object:  Table [dbo].[Constants_User_Contexts]    Script Date: 11/9/2016 11:56:25 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Constants_User_Contexts](
	[User_Context_Id] [int] NOT NULL,
	[User_Context_Name] [nvarchar](20) NOT NULL,
	[User_Context_Segment] [nvarchar](20) NOT NULL,
 CONSTRAINT [PK_Constants_User_Contexts] PRIMARY KEY CLUSTERED 
(
	[User_Context_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
INSERT [dbo].[Constants_User_Contexts] ([User_Context_Id], [User_Context_Name], [User_Context_Segment]) VALUES (1, N'Trainer', N'Corporate')
GO
INSERT [dbo].[Constants_User_Contexts] ([User_Context_Id], [User_Context_Name], [User_Context_Segment]) VALUES (2, N'Trainee', N'Corporate')
GO
INSERT [dbo].[Constants_User_Contexts] ([User_Context_Id], [User_Context_Name], [User_Context_Segment]) VALUES (3, N'Admin Corp', N'Corporate')
GO
INSERT [dbo].[Constants_User_Contexts] ([User_Context_Id], [User_Context_Name], [User_Context_Segment]) VALUES (4, N'Teacher', N'K12')
GO
INSERT [dbo].[Constants_User_Contexts] ([User_Context_Id], [User_Context_Name], [User_Context_Segment]) VALUES (5, N'Student', N'K12')
GO
INSERT [dbo].[Constants_User_Contexts] ([User_Context_Id], [User_Context_Name], [User_Context_Segment]) VALUES (6, N'Parent', N'K12')
GO
INSERT [dbo].[Constants_User_Contexts] ([User_Context_Id], [User_Context_Name], [User_Context_Segment]) VALUES (7, N'Admin K12', N'K12')
GO


-- 8. User Roles table

BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
ALTER TABLE dbo.User_Roles
	DROP CONSTRAINT FK_USR_Roles_GLM_Role_Permissions
GO
ALTER TABLE dbo.Constants_Role_Permissions SET (LOCK_ESCALATION = TABLE)
GO
COMMIT
BEGIN TRANSACTION
GO
ALTER TABLE dbo.User_Roles
	DROP CONSTRAINT DF_USR_Roles_Updated_On
GO
CREATE TABLE dbo.Tmp_User_Roles
	(
	Global_Row_Id timestamp NOT NULL,
	User_Role_Name nvarchar(200) NOT NULL,
	User_Role_Permission_Id int NOT NULL,
	Updated_On datetime NULL,
	User_Role_Context_Id int NOT NULL CONSTRAINT DF_User_Roles_User_Role_Context_Id DEFAULT 3
	)  ON [PRIMARY]
GO
ALTER TABLE dbo.Tmp_User_Roles SET (LOCK_ESCALATION = TABLE)
GO
ALTER TABLE dbo.Tmp_User_Roles ADD CONSTRAINT
	DF_USR_Roles_Updated_On DEFAULT (getutcdate()) FOR Updated_On
GO
IF EXISTS(SELECT * FROM dbo.User_Roles)
	 EXEC('INSERT INTO dbo.Tmp_User_Roles (User_Role_Name, User_Role_Permission_Id, Updated_On)
		SELECT User_Role_Name, User_Role_Permission_Id, Updated_On FROM dbo.User_Roles WITH (HOLDLOCK TABLOCKX)')
GO
DROP TABLE dbo.User_Roles
GO
EXECUTE sp_rename N'dbo.Tmp_User_Roles', N'User_Roles', 'OBJECT' 
GO
ALTER TABLE dbo.User_Roles ADD CONSTRAINT
	PK_USR_Roles PRIMARY KEY CLUSTERED 
	(
	User_Role_Name,
	User_Role_Permission_Id
	) WITH( STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]

GO
ALTER TABLE dbo.User_Roles ADD CONSTRAINT
	FK_USR_Roles_GLM_Role_Permissions FOREIGN KEY
	(
	User_Role_Permission_Id
	) REFERENCES dbo.Constants_Role_Permissions
	(
	User_Role_Permission_Id
	) ON UPDATE  NO ACTION 
	 ON DELETE  NO ACTION 
	
GO
COMMIT

