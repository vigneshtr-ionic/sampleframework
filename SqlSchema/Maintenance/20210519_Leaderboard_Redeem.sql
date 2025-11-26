IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Available_Points'

          AND Object_ID = Object_ID(N'dbo.leaderboard'))

BEGIN



ALTER TABLE Leaderboard 

ADD Available_Points decimal(18,2) NOT NULL

CONSTRAINT DF_LeaderBoard_Available_Points DEFAULT 0

END

IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Available_Points'

          AND Object_ID = Object_ID(N'dbo.leaderboard_Deleted'))

BEGIN



ALTER TABLE Leaderboard_Deleted 

ADD Available_Points decimal(18,2) NOT NULL

CONSTRAINT DF_LeaderBoard_Deleted_Available_Points DEFAULT 0

END



IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Redeemed_Points'

          AND Object_ID = Object_ID(N'dbo.leaderboard'))

BEGIN



ALTER TABLE Leaderboard 

ADD Redeemed_Points decimal(18,2) NOT NULL

CONSTRAINT DF_LeaderBoard_Redeemed_Points DEFAULT 0

END

IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Redeemed_Points'

          AND Object_ID = Object_ID(N'dbo.leaderboard_Deleted'))

BEGIN



ALTER TABLE Leaderboard_Deleted 

ADD Redeemed_Points decimal(18,2) NOT NULL

CONSTRAINT DF_LeaderBoard_Deleted_Redeemed_Points DEFAULT 0

END

IF (NOT EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = 'dbo' 
                 AND  TABLE_NAME = 'Leaderboard_Redemption_Log'))
BEGIN
CREATE TABLE [dbo].[Leaderboard_Redemption_Log](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Redeemed_Points] [decimal](18, 2) NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Points_MetaData] [nvarchar](max) NOT NULL,
 CONSTRAINT [PK_Leaderboard_Redemption_Log] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]


ALTER TABLE [dbo].[Leaderboard_Redemption_Log] ADD  CONSTRAINT [DF_Leaderboard_Redemption_Log_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]


ALTER TABLE [dbo].[Leaderboard_Redemption_Log]  WITH CHECK ADD  CONSTRAINT [FK_Leaderboard_Redemption_Log_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])


ALTER TABLE [dbo].[Leaderboard_Redemption_Log] CHECK CONSTRAINT [FK_Leaderboard_Redemption_Log_Users]



END


GO
