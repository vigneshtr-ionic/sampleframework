/****** Object:  Table [dbo].[Journals]    Script Date: 11/15/2021 12:11:48 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journals', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journals](
	[Journal_Id] [int] IDENTITY(1,1) NOT NULL,
	[Journal_Name] [nvarchar](max) NOT NULL,
	[Journal_Description] [nvarchar](max) NULL,
	[Journal_Type] [int] NOT NULL,
	[Journal_Category] [int] NOT NULL,
	[Journal_Meta_Data] [nvarchar](max) NULL,
	[Created_On] [datetime] NULL,
	[Updated_On] [datetime] NULL,
 CONSTRAINT [PK_Journals] PRIMARY KEY CLUSTERED 
(
	[Journal_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

END

GO