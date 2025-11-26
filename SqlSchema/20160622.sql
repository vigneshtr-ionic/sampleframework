Drop Table  Activity_Participant_Completion
GO

/****** Object:  Table [dbo].[Activities_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Activities_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Activity_Type_ID] [int] NOT NULL,
	[Activity_ID] [int] NOT NULL,
	[Activity_Name] [nvarchar](500) NOT NULL,
	[Activity_Meta_Information] [nvarchar](max) NULL,
	[Activity_Volume] [int] NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Activities_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Batches_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Batches_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Batch_ID] [int] NOT NULL,
	[Course_ID] [int] NULL,
	[Batch_Name] [nvarchar](150) NULL,
	[Batch_Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Batches_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Batches_Users_Mapping_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Batches_Users_Mapping_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Batch_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Mapping_Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[User_Engagement_Type] [int] NULL,
 CONSTRAINT [PK_Batches_Users_Mapping_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Courses_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Courses_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Course_Id] [int] NOT NULL,
	[Course_Name] [nvarchar](150) NULL,
	[Teachers_Count] [int] NOT NULL,
	[Learners_Count] [int] NOT NULL,
	[Course_Image_URL] [nvarchar](500) NULL,
	[Course_Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Courses_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Document_Activity_Details_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Document_Activity_Details_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Activity_Id] [int] NOT NULL,
	[Original_File_Url] [nvarchar](300) NOT NULL,
	[File_Extn] [nvarchar](150) NOT NULL,
	[Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Document_Activity_Details_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Document_Activity_Pages_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Document_Activity_Pages_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Activity_Id] [int] NOT NULL,
	[Page_Sequence] [int] NOT NULL,
	[Page_Url] [nvarchar](300) NOT NULL,
	[Page_Preview_Url] [nvarchar](300) NOT NULL,
	[Page_Size] [nvarchar](100) NOT NULL,
	[Preview_Size] [nvarchar](100) NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Document_Activity_Pages_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Learner_Activity_Analytics_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Learner_Activity_Analytics_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Analytics_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Activity_Id] [int] NOT NULL,
	[Start_Time] [datetime] NOT NULL,
	[End_Time] [datetime] NOT NULL,
	[Meta_Data] [nvarchar](max) NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Learner_Activity_Analytics_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Learner_Activity_Completion_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Learner_Activity_Completion_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Activity_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Completion_Metadata] [nvarchar](max) NULL,
	[Is_Complete] [bit] NOT NULL,
	[Completed_On] [datetime] NULL,
	[Cumulative_Time_Spent] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Learner_Activity_Completion_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Learner_Module_Summary_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Learner_Module_Summary_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Completed_Activities] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Learner_Module_Summary_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Learner_Skill_Analytics_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Learner_Skill_Analytics_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Skill_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Completed_Activities_Count] [int] NOT NULL,
	[Percentage_Complete] [float] NOT NULL,
	[Cumulative_Time_Spent] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Learner_Skill_Analytics_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Module_Activities_Mapping_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Module_Activities_Mapping_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Module_ID] [int] NOT NULL,
	[Activity_ID] [int] NOT NULL,
	[Activity_Order] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Module_Activities_Mapping_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Module_Audiences_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Module_Audiences_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Module_ID] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Completion_Due_Date] [datetime] NOT NULL,
	[Published_On] [datetime] NOT NULL,
	[Is_Complete] [bit] NOT NULL,
	[Completed_On] [datetime] NULL,
	[Updated_On] [datetime] NULL,
 CONSTRAINT [PK_Module_Audiences_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Modules_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Modules_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Skill_ID] [int] NOT NULL,
	[Topic_ID] [int] NOT NULL,
	[Module_ID] [int] NOT NULL,
	[Module_Type] [int] NOT NULL,
	[Module_Est_Time] [int] NOT NULL,
	[Module_Activity_Count] [int] NOT NULL,
	[Module_Author] [int] NOT NULL,
	[Module_Name] [nvarchar](150) NOT NULL,
	[Module_Description] [nvarchar](500) NULL,
	[Module_LessonId] [int] NULL,
	[Module_State] [int] NOT NULL,
	[Module_Metadata] [nvarchar](max) NULL,
	[Module_Publish_Date] [datetime] NULL,
	[Module_Completion_Days] [int] NOT NULL,
	[Module_Auto_Publish] [bit] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Modules_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Organisation_Meta_Data_Definitions_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Organisation_Meta_Data_Definitions_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Field_ID] [int] NOT NULL,
	[Field_Name] [nvarchar](150) NOT NULL,
	[Field_Type] [nvarchar](50) NOT NULL,
 CONSTRAINT [PK_Organisation_Meta_Data_Definitions_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Organization_Information_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Organization_Information_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Organization_Identifier] [nvarchar](50) NOT NULL,
	[Organization_Name] [nvarchar](200) NOT NULL,
	[Address1] [nvarchar](150) NULL,
	[Address2] [nvarchar](150) NULL,
	[City] [nvarchar](150) NULL,
	[State] [nvarchar](150) NULL,
	[Country] [nvarchar](150) NULL,
	[Logo] [nvarchar](250) NULL,
	[Meta_Identifier] [int] NULL,
	[Client_Segment] [nvarchar](50) NOT NULL,
 CONSTRAINT [PK_Organization_Information_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Participant_Activity_Engagement_Analytics_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Participant_Activity_Engagement_Analytics_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Participant_Id] [int] NOT NULL,
	[Participant_Session_Id] [int] NOT NULL,
	[Activity_Id] [int] NOT NULL,
	[Activity_Engagement_Metadata] [nvarchar](max) NULL,
	[Activity_Current_Engagement_Metadata] [nvarchar](max) NULL,
 CONSTRAINT [PK_Participant_Activity_Engagement_Analytics_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Quiz_Participant_Answers_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Quiz_Participant_Answers_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Quiz_Id] [int] NOT NULL,
	[Question_No] [int] NOT NULL,
	[Participant_User_Id] [int] NOT NULL,
	[Participant_Answer] [int] NOT NULL,
	[Is_Correct] [bit] NOT NULL,
	[Participant_Workings] [nvarchar](max) NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Quiz_Participant_Answers_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Quiz_Participants_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Quiz_Participants_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Quiz_ID] [int] NOT NULL,
	[Participant_User_Id] [int] NOT NULL,
	[Participant_Status] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Quiz_Participants_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Quiz_Question_Objects_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Quiz_Question_Objects_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Quiz_Id] [int] NOT NULL,
	[Question_No] [int] NOT NULL,
	[Question_Type] [int] NOT NULL,
	[Difficulty_Level] [int] NOT NULL,
	[Question_Ser_String] [nvarchar](max) NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Quiz_Question_Objects_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Quizzes_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Quizzes_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Quiz_ID] [int] NOT NULL,
	[Quiz_Status] [int] NOT NULL,
	[Quiz_Type] [int] NOT NULL,
	[Quiz_Time_Limit] [int] NOT NULL,
	[Quiz_Author] [int] NOT NULL,
	[Quiz_Created_On] [datetime] NOT NULL,
	[Quiz_Launched_On] [datetime] NULL,
	[Is_Revealed] [bit] NOT NULL,
	[Is_Published] [bit] NOT NULL,
	[Questions_Count] [int] NOT NULL,
	[Quiz_Metadata] [nvarchar](max) NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Quizzes_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Skill_Topics_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Skill_Topics_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Skill_ID] [int] NOT NULL,
	[Topic_Id] [int] NOT NULL,
	[Topic_Name] [nvarchar](200) NOT NULL,
	[Topic_Level] [int] NOT NULL,
	[Topic_Parent_ID] [int] NULL,
	[Sort_Order] [int] NOT NULL,
	[Modules_Count] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Skill_Topics_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Skill_Users_Mapping_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Skill_Users_Mapping_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Skill_ID] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[User_Engagement_Type] [int] NOT NULL,
	[Is_User_Self_Enrolled] [bit] NOT NULL,
 CONSTRAINT [PK_Skill_Users_Mapping_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Skills_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Skills_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Skill_ID] [int] NOT NULL,
	[Skill_Name] [nvarchar](150) NOT NULL,
	[Skill_Image_URL] [nvarchar](500) NULL,
	[Skill_Modules_Count] [int] NOT NULL,
	[Skill_Masters_Count] [int] NOT NULL,
	[Skill_Learners_Count] [int] NOT NULL,
	[Skill_Created_By] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Skills_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[User_Meta_Data_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[User_Meta_Data_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Field_Id] [int] NOT NULL,
	[Field_Value] [nvarchar](150) NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Meta_Data_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[User_Preference_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[User_Preference_DELETED](
	[Global_Row_id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[User_Preference] [nvarchar](max) NOT NULL,
 CONSTRAINT [PK_User_Preference_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[User_Roles_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[User_Roles_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Role_Name] [nvarchar](200) NOT NULL,
	[User_Role_Permission_Id] [int] NOT NULL,
	[Updated_On] [datetime] NULL,
 CONSTRAINT [PK_User_Roles_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[User_Sessions_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[User_Sessions_DELETED](
	[Global_Row_id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Session_Identifier] [nvarchar](100) NOT NULL,
	[Login_Time] [datetime] NOT NULL,
	[Logout_Time] [datetime] NOT NULL,
	[Performed_Logout] [bit] NOT NULL,
	[Browser_Details] [nvarchar](max) NULL,
 CONSTRAINT [PK_User_Sessions_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
/****** Object:  Table [dbo].[Users_DELETED]    Script Date: 22-06-2016 15:34:44 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Users_DELETED](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[User_Name] [nvarchar](150) NOT NULL,
	[First_Name] [nvarchar](100) NULL,
	[Last_Name] [nvarchar](100) NULL,
	[Password] [nvarchar](20) NULL,
	[Email] [nvarchar](150) NULL,
	[Role_Name] [nvarchar](200) NOT NULL,
	[Profile_Pic] [nvarchar](500) NULL,
	[Created_On] [datetime] NOT NULL,
	[User_Status] [int] NOT NULL,
	[Tags] [nvarchar](max) NULL,
	[Organization_Identifier] [nvarchar](50) NOT NULL,
 CONSTRAINT [PK_Users_DELETED] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF)
)

GO
