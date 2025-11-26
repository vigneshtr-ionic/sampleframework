/****** Object:  Table [dbo].[Client_Proficiency_Mapping]    Script Date: 1/21/2022 11:17:30 AM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Client_Proficiency_Mapping', 'U') IS NULL

BEGIN

CREATE TABLE [dbo].[Client_Proficiency_Mapping](
	[Proficiency_Mapping_Id] [bigint] IDENTITY(1,1) NOT NULL,
	[Client_Proficiency_Level] [int] NOT NULL,
	[Disprz_Proficiency_Level] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL
)

END

GO