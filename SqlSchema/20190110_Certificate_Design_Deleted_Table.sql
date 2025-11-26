SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Certificate_Designs_DELETED](
	[Template_Id] [int] NOT NULL,
	[Template_Name] [nvarchar](200) NOT NULL,
	[Thumbnail_Image_Url] [nvarchar](1000) NOT NULL,
	[Design_Configuration] [nvarchar](max) NOT NULL,
	[Template_Url] [nvarchar](1000) NOT NULL,
 CONSTRAINT [PK_Certificate_Designs_DELETED] PRIMARY KEY CLUSTERED 
(
	[Template_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

GO