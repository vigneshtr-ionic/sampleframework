/****** Object:  Table [dbo].[Assignment_Participants_Past_Attempts_DELETED]    Script Date: 08-08-2022 17:00:03 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
IF OBJECT_ID ('Assignment_Participants_Past_Attempts_DELETED', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Assignment_Participants_Past_Attempts_DELETED](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Assignment_Id] [int] NOT NULL,
		[Participant_User_Id] [int] NOT NULL,
		[Participant_Status] [int] NOT NULL,
		[Submitted_On] [datetime] NOT NULL,
		[Timespent] [int] NULL,
		[Attempt_Number] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Assignment_Participants_Past_Attempts_DELETED] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Assignment_Participants_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Assignment_Participants_Past_Attempts_DELETED_Participant_Status]  DEFAULT ((1)) FOR [Participant_Status]

	ALTER TABLE [dbo].[Assignment_Participants_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Assignment_Participants_Past_Attempts_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

	ALTER TABLE [dbo].[Assignment_Participants_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Assignment_Participants_Past_Attempts_DELETED_Attempt_Number]  DEFAULT ((1)) FOR [Attempt_Number]
	
END
GO


