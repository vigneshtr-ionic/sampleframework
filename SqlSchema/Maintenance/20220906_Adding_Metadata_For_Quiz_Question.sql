ALTER TABLE [dbo].[Quiz_Question_Objects]
	ADD [Quiz_Question_Metadata] [nvarchar](max) NOT NULL
	CONSTRAINT [DF_Quiz_Question_Metadata] DEFAULT '';
GO
ALTER TABLE [dbo].[Quiz_Question_Objects_DELETED]
	ADD [Quiz_Question_Metadata] [nvarchar](max) NOT NULL DEFAULT '';
GO
ALTER TABLE [dbo].[Quiz_Question_Objects_Archive]
	ADD [Quiz_Question_Metadata] [nvarchar](max) NOT NULL DEFAULT '';
GO