ALTER TABLE [dbo].[FlashCard_Page_Items]
	ADD [Item_Metadata] [nvarchar](max) NOT NULL
	CONSTRAINT [DF_Item_MetaData] DEFAULT '';
GO
ALTER TABLE [dbo].[FlashCard_Page_Items_Archive]
	ADD [Item_MetaData] [nvarchar](max) NOT NULL DEFAULT '';
GO
ALTER TABLE [dbo].[FlashCard_Page_Items_DELETED]
	ADD [Item_MetaData] [nvarchar](max) NOT NULL DEFAULT '';
GO