/****** Object:  Table [dbo].[Question_User_Responses_Past_Attempts_DELETED]    Script Date: 08-08-2022 17:11:49 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
IF OBJECT_ID ('Question_User_Responses_Past_Attempts_DELETED', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Question_User_Responses_Past_Attempts_DELETED](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Question_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[User_Response] [nvarchar](max) NOT NULL,
		[User_Response_MetaData] [nvarchar](max) NOT NULL,
		[Attempt_Number] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Question_User_Responses_Past_Attempts_DELETED] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
	

	ALTER TABLE [dbo].[Question_User_Responses_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Question_User_Responses_Past_Attempts_DELETED_User_Response_MetaData]  DEFAULT (N'') FOR [User_Response_MetaData]
	

	ALTER TABLE [dbo].[Question_User_Responses_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Question_User_Responses_Past_Attempts_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	

	ALTER TABLE [dbo].[Question_User_Responses_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Question_User_Responses_Past_Attempts_DELETED_Attempt_Number]  DEFAULT ((1)) FOR [Attempt_Number]
END
GO
