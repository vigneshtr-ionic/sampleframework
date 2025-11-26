/****** Object:  Table [dbo].[Module_Remedial_Courses_DELETED]    Script Date: 24-01-2019 16:24:27 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Module_Remedial_Courses_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Remedial_Module_Id] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Module_Remedial_Courses_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO


