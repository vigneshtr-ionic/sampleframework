/****** Object:  Table [dbo].[Journal_Edit_History]    Script Date: 11/15/2021 12:13:00 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Journal_Edit_History', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[Journal_Edit_History](
	[Log_Id] [int] IDENTITY(1,1) NOT NULL,
	[Journal_Response_Id] [int] NOT NULL,
	[Response] [nvarchar](max) NULL,
	[Edited_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Journal_Edit_History] PRIMARY KEY CLUSTERED 
(
	[Log_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
)

ALTER TABLE [dbo].[Journal_Edit_History]  WITH CHECK ADD  CONSTRAINT [FK_Journal_Edit_History_Journal_Responses] FOREIGN KEY([Journal_Response_Id])
REFERENCES [dbo].[Journal_Responses] ([Journal_Response_Id])


ALTER TABLE [dbo].[Journal_Edit_History] CHECK CONSTRAINT [FK_Journal_Edit_History_Journal_Responses]

END

GO