SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Module_Audiences_Copy', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Module_Audiences_Copy](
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
		[Started_On] [datetime] NULL,
		[Last_Accessed_On] [datetime] NULL,
		[Average_Score] [decimal](18, 2) NULL
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
	

/****** Object:  Index [clmStIndx_Module_Audiences_Copy]    Script Date: 2/16/2022 11:45:46 AM ******/
CREATE CLUSTERED COLUMNSTORE INDEX [clmStIndx_Module_Audiences_Copy] ON [dbo].[Module_Audiences_Copy] WITH (DROP_EXISTING = OFF, COMPRESSION_DELAY = 0) ON [PRIMARY]

INSERT INTO [dbo].[Module_Audiences_Copy]
           ([Module_ID]
           ,[User_Id]
           ,[Completion_Due_Date]
           ,[Published_On]
           ,[Is_Complete]
           ,[Completed_On]
           ,[Updated_On]
           ,[Is_Replay_Accessible]
           ,[Participant_Duration]
           ,[Participation_Log]
           ,[Audience_Metadata]
           ,[Completion_Percentage]
           ,[Cumulative_Time_Spent]
           ,[Enrollment_Type]
           ,[Started_On]
           ,[Last_Accessed_On]
           ,[Average_Score])
     SELECT 
            [Module_ID]
           ,[User_Id]
           ,[Completion_Due_Date]
           ,[Published_On]
           ,[Is_Complete]
           ,[Completed_On]
           ,[Updated_On]
           ,[Is_Replay_Accessible]
           ,[Participant_Duration]
           ,[Participation_Log]
           ,[Audience_Metadata]
           ,[Completion_Percentage]
           ,[Cumulative_Time_Spent]
           ,[Enrollment_Type]
           ,[Started_On]
           ,[Last_Accessed_On]
           ,[Average_Score]
	FROM [dbo].[Module_Audiences]

END
GO

