GO
IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name = 'IX_Journey_Mandatory_Learning_LearningItemType' AND object_id = OBJECT_ID('Journey_Mandatory_Learning'))
    BEGIN
		CREATE NONCLUSTERED INDEX IX_Journey_Mandatory_Learning_LearningItemType
		ON [dbo].[Journey_Mandatory_Learning] ([Learning_Item_Type])
END
GO