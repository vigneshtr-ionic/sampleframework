IF OBJECT_ID ('User_Sessions_Archived', 'U') IS NULL
BEGIN

CREATE TABLE [dbo].[User_Sessions_Archived](
	[Global_Row_id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Session_Identifier] [nvarchar](100) NOT NULL,
	[Login_Time] [datetime] NOT NULL,
	[Logout_Time] [datetime] NOT NULL,
	[Performed_Logout] [bit] NOT NULL,
	[Browser_Details] [nvarchar](max) NULL,
	[Updated_On] [datetime] NOT NULL,
	[Client_IP] [nvarchar](100) NULL,
 CONSTRAINT [PK_User_Sessions_Archived] PRIMARY KEY CLUSTERED 
(
	[Global_Row_id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

END