/****** Object:  Table [dbo].[Assignment_Participants]    Script Date: 23-03-2017 18:54:42 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Assignment_Participants](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Assignment_Id] [int] NOT NULL,
	[Participant_User_Id] [int] NOT NULL,
	[Participant_Status] [int] NOT NULL,
	[Submitted_On] [datetime] NOT NULL,
	[Timespent] [int] NULL,
 CONSTRAINT [PK_Assignment_Participants] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
/****** Object:  Table [dbo].[Assignment_Participants_DELETED]    Script Date: 23-03-2017 18:54:42 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Assignment_Participants_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Assignment_Id] [int] NOT NULL,
	[Participant_User_Id] [int] NOT NULL,
	[Participant_Status] [int] NOT NULL,
	[Submitted_On] [datetime] NOT NULL,
	[Timespent] [int] NULL,
 CONSTRAINT [PK_Assignment_Participants_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO
/****** Object:  Table [dbo].[Assignments]    Script Date: 23-03-2017 18:54:42 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Assignments](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Assignment_Id] [int] NOT NULL,
	[Created_By] [int] NOT NULL,
	[Grading_Settings] [nvarchar](max) NULL,
	[Response_Settings] [nvarchar](max) NULL,
	[Assignment_Due_Date] [datetime] NOT NULL,
 CONSTRAINT [PK_Assignments] PRIMARY KEY CLUSTERED 
(
	[Assignment_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

GO
/****** Object:  Table [dbo].[Assignments_DELETED]    Script Date: 23-03-2017 18:54:42 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Assignments_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Assignment_Id] [int] NOT NULL,
	[Created_By] [int] NOT NULL,
	[Grading_Settings] [nvarchar](max) NULL,
	[Response_Settings] [nvarchar](max) NULL,
	[Assignment_Due_Date] [datetime] NOT NULL,
 CONSTRAINT [PK_Assignments_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

GO
ALTER TABLE [dbo].[Assignment_Participants]  WITH CHECK ADD  CONSTRAINT [FK_Assignment_Participants_Assignments] FOREIGN KEY([Assignment_Id])
REFERENCES [dbo].[Assignments] ([Assignment_Id])
GO
ALTER TABLE [dbo].[Assignment_Participants] CHECK CONSTRAINT [FK_Assignment_Participants_Assignments]
GO
ALTER TABLE [dbo].[Assignment_Participants]  WITH CHECK ADD  CONSTRAINT [FK_Assignment_Participants_Users] FOREIGN KEY([Participant_User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Assignment_Participants] CHECK CONSTRAINT [FK_Assignment_Participants_Users]
GO
ALTER TABLE [dbo].[Assignments]  WITH CHECK ADD  CONSTRAINT [FK_Assignments_Activities] FOREIGN KEY([Assignment_Id])
REFERENCES [dbo].[Activities] ([Activity_ID])
GO
ALTER TABLE [dbo].[Assignments] CHECK CONSTRAINT [FK_Assignments_Activities]
GO
ALTER TABLE [dbo].[Assignments]  WITH CHECK ADD  CONSTRAINT [FK_Assignments_Users] FOREIGN KEY([Created_By])
REFERENCES [dbo].[Users] ([User_Id])
GO
ALTER TABLE [dbo].[Assignments] CHECK CONSTRAINT [FK_Assignments_Users]
GO
