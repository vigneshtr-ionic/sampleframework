SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Module_Completion_Analytics_Archive', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[Module_Completion_Analytics_Archive](
	[Global_Row_Id] [timestamp] NOT NULL,
	[ModuleId] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Analytics] [nvarchar](max) NOT NULL,
	[Archived_On] [datetime] NOT NULL
 CONSTRAINT [PK_Module_Completion_Analytics_Archive] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]


ALTER TABLE [dbo].[Module_Completion_Analytics_Archive] ADD  CONSTRAINT [DF_Module_Completion_Analytics_Archive_Updated_On]  DEFAULT (getutcdate()) FOR [Archived_On]

END
GO
