SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Module_Audiences_Archive', 'U') IS NULL
BEGIN

--create Archive table for module_audience
CREATE TABLE [dbo].[Module_Audiences_Archive](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Module_ID] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Completion_Due_Date] [datetime] NOT NULL,
	[Published_On] [datetime] NOT NULL,
	[Is_Complete] [bit] NOT NULL,
	[Completed_On] [datetime] NULL,
	[Updated_On] [datetime] NULL,
	[Is_Replay_Accessible] [bit] NULL,
	[Participant_Duration] [int] NULL,
	[Participation_Log] [nvarchar](max) NULL,
	[Audience_Metadata] [nvarchar](max) NULL,
	[Completion_Percentage] [float] NOT NULL,
	[Cumulative_Time_Spent] [int] NOT NULL,
	[Enrollment_Type] [int] NOT NULL,
	[Archived_On] [datetime] NOT NULL
 CONSTRAINT [PK_Module_Audiences_Archive] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

ALTER TABLE [dbo].[Module_Audiences_Archive] ADD  CONSTRAINT [DF_Module_Audiences_Archive_Archived_On]  DEFAULT (getutcdate()) FOR [Archived_On]

END
GO

--add additional column Is_Processed for Learning_Context_User_Mapping
ALTER TABLE Learning_Context_User_Mapping ADD Is_Processed BIT 
CONSTRAINT DF_Learning_Context_User_Mapping_Is_Processed default (0) NOT NULL;

GO

--add additional column Processed_On for Learning_Context_User_Mapping
ALTER TABLE Learning_Context_User_Mapping ADD Processed_On DATETIME NULL;

GO


--Delete Module_Completion_Analytics_Archive table as it is not required
DROP TABLE IF EXISTS Module_Completion_Analytics_Archive;
GO