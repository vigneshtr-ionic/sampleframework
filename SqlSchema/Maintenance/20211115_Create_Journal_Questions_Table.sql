/****** Object:  Table [dbo].[Journal_Questions]    Script Date: 11/15/2021 12:12:18 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journal_Questions', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journal_Questions](
	[Question_Id] [int] IDENTITY(1,1) NOT NULL,
	[Journal_Category] [int] NOT NULL,
	[Question] [nvarchar](max) NULL,
	[Is_Deleted] [bit] NOT NULL,
	[Skill_Id] [int] NULL,
 CONSTRAINT [PK_Journal_Questions] PRIMARY KEY CLUSTERED 
(
	[Question_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

END

GO