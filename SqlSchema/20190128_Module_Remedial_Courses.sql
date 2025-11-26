/****** Object:  Table [dbo].[Module_Remedial_Courses]    Script Date: 24-01-2019 16:24:01 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Module_Remedial_Courses](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Remedial_Module_Id] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Module_Remedial_Courses] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO


ALTER TABLE [dbo].[Module_Remedial_Courses] ADD  CONSTRAINT [DF_Module_Remedial_Courses_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO

ALTER TABLE [dbo].[Module_Remedial_Courses]  WITH CHECK ADD  CONSTRAINT [FK_Module_Remedial_Courses] FOREIGN KEY([Module_Id])
REFERENCES [dbo].[Modules] ([Module_ID])
GO

ALTER TABLE [dbo].[Module_Remedial_Courses]  WITH CHECK ADD  CONSTRAINT [FK_Module_Remedial_Courses_Remedial] FOREIGN KEY([Remedial_Module_Id])
REFERENCES [dbo].[Modules] ([Module_ID])
GO

ALTER TABLE [dbo].[Module_Remedial_Courses] CHECK CONSTRAINT [FK_Module_Remedial_Courses]
GO
