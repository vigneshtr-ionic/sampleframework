SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('User_Onboarding_Steps', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[User_Onboarding_Steps](
	[Step_Id] [int] IDENTITY(1,1) NOT NULL,
	[Step_Name] [nvarchar](1000) NOT NULL,
 CONSTRAINT [PK_User_Onboarding_Steps] PRIMARY KEY CLUSTERED 
(
	[Step_Id] ASC
)
) ON [PRIMARY]

Insert into User_Onboarding_Steps(Step_Name) values('Role Selection')
Insert into User_Onboarding_Steps(Step_Name) values('Skill Selection')
Insert into User_Onboarding_Steps(Step_Name) values('Avatar Selection')

END
GO