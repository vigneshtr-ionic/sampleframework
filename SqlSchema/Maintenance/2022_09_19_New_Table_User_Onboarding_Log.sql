SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('User_Onboarding_Log', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[User_Onboarding_Log](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Step_Id] [int] NOT NULL,
	[Skip] [bit] NOT NULL,
	[User_Action] [nvarchar](max) NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Onboarding_Log] PRIMARY KEY CLUSTERED 
(
	User_Id, Step_Id
)
) ON [PRIMARY]


ALTER TABLE [dbo].[User_Onboarding_Log] ADD  CONSTRAINT [DF_User_Onboarding_Log_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

ALTER TABLE [dbo].[User_Onboarding_Log]  WITH CHECK ADD CONSTRAINT [FK_User_Onboarding_Log_User_Onboarding_Steps] FOREIGN KEY([Step_Id])
REFERENCES [dbo].[User_Onboarding_Steps] ([Step_Id])

ALTER TABLE [dbo].[User_Onboarding_Log] CHECK CONSTRAINT [FK_User_Onboarding_Log_User_Onboarding_Steps]

END
GO