IF (NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND  TABLE_NAME = 'Entity_Context_Tags'))

BEGIN
	CREATE TABLE [dbo].[Entity_Context_Tags](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Tag_Id] [int] IDENTITY(1,1) NOT NULL,
		[Tag_Name] [nvarchar](500) NOT NULL,
		[Updated_On] [datetime] NOT NULL
	 CONSTRAINT [PK_Entity_Context_Tags] PRIMARY KEY CLUSTERED 
	(
		[Tag_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Entity_Context_Tags] ADD  CONSTRAINT [DF_Entity_Context_Tags_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
END
GO

IF (NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'dbo' AND  TABLE_NAME = 'Entity_Context_Tag_Mapping'))
BEGIN
	CREATE TABLE [dbo].[Entity_Context_Tag_Mapping](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Tag_Id] [int] NOT NULL,
		[Context_Id] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
		[Is_Primary] [bit] NOT NULL,
		[Context_Type] [int] NOT NULL
	 CONSTRAINT [PK_Entity_Context_Tag_Mapping] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]


	ALTER TABLE [dbo].[Entity_Context_Tag_Mapping] ADD  CONSTRAINT [DF_Entity_Context_Tag_Mapping_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

	ALTER TABLE [dbo].[Entity_Context_Tag_Mapping] ADD  CONSTRAINT [DF_Entity_Context_Tag_Mapping_Is_Primary]  DEFAULT ((1)) FOR [Is_Primary]

	ALTER TABLE [dbo].[Entity_Context_Tag_Mapping]  WITH CHECK ADD  CONSTRAINT [FK_Entity_Context_Tag_Mapping_Module_Tags] FOREIGN KEY([Tag_Id])
	REFERENCES [dbo].[Entity_Context_Tags] ([Tag_Id])

	ALTER TABLE [dbo].[Entity_Context_Tag_Mapping] CHECK CONSTRAINT [FK_Entity_Context_Tag_Mapping_Module_Tags]

END

GO

