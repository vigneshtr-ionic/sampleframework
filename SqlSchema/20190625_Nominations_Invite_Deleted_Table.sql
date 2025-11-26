SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [dbo].[Module_Nomination_Invitees_Deleted](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[User_Status] [int] NOT NULL,
	[User_Status_Date] [datetime] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_Module_Nomination_Invitees_Deleted] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY]

GO