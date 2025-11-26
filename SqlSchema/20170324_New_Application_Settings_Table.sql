
/****** Object:  Table [dbo].[Application_Settings]    Script Date: 24-03-2017 15:36:08 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Application_Settings](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Setting_Id] [int] NOT NULL,
	[Setting_Name] [nvarchar](500) NOT NULL,
	[Setting_Value] [nvarchar](max) NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Application_Settings] PRIMARY KEY CLUSTERED 
(
	[Setting_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

GO

ALTER TABLE [dbo].[Application_Settings] ADD  CONSTRAINT [DF_Application_Settings_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
GO


---------------------


INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value])
     VALUES
           (1
           ,'Access Management Configuration'
           ,N'{"StartTime":"10:15","EndTime":"12:30","SchoolName":"Learntron Academy","EmergencyPassword":"123456","DialerPassword":"654321","DeviceAdminPassword":"098765","DisableSettingsApp":true,"Weekend":"","AppList":[{"ApplicationName":"WhatsApp","IsAllowed":false,"PackageName":"com.whatsapp"},{"ApplicationName":"Phone","IsAllowed":false,"PackageName":"com.android.contacts"}],"holidayList":["Fri Apr 14 2017"],"appToLock":"net.learntron.learntron6","configState":2}')
GO
