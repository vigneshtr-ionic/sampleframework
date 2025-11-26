SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Assignment_Rubrics_DELETED', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[Assignment_Rubrics_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Rubric_Id] [int] NOT NULL,
	[Question_Id] [int] NOT NULL,
	[Rubric_Definition] [nvarchar](max) NOT NULL,
	[Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Target_Score] [decimal](18, 2) NOT NULL,
	[Weightage] [decimal](18, 2) NOT NULL,
 CONSTRAINT [PK_Assignment_Rubrics_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]


ALTER TABLE [dbo].[Assignment_Rubrics_DELETED] ADD  CONSTRAINT [DF_Assignment_Rubrics_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

END
GO
