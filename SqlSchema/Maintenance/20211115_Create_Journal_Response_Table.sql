/****** Object:  Table [dbo].[Journal_Responses]    Script Date: 11/15/2021 12:12:34 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journal_Responses', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journal_Responses](
	[Question_Id] [int] NOT NULL,
	[Journal_Id] [int] NOT NULL,
	[Response] [nvarchar](max) NULL,
	[Responded_On] [datetime] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Journal_Response_Id] [int] IDENTITY(1,1) NOT NULL,
 CONSTRAINT [PK_Journal_Responses] PRIMARY KEY CLUSTERED 
(
	[Journal_Response_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

ALTER TABLE [dbo].[Journal_Responses]  WITH CHECK ADD  CONSTRAINT [FK_Journal_Responses_Journal_Questions] FOREIGN KEY([Question_Id])
REFERENCES [dbo].[Journal_Questions] ([Question_Id])

ALTER TABLE [dbo].[Journal_Responses] CHECK CONSTRAINT [FK_Journal_Responses_Journal_Questions]

END

GO