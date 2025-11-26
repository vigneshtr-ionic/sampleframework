ALTER TABLE [dbo].[Batch_Sessions] Alter column Batch_id  [int]NOT  NULL
ALTER TABLE [dbo].[Batch_Sessions_DELETED] Alter column Batch_id  [int]NOT  NULL
GO

ALTER TABLE [dbo].[Batch_Sessions] Alter column [Session_metadata] [nvarchar](max) NULL
ALTER TABLE [dbo].[Batch_Sessions_Deleted] Alter column [Session_metadata] [nvarchar](max) NULL
GO

ALTER TABLE [dbo].[Batch_Sessions]  WITH CHECK ADD  CONSTRAINT [FK_Batch_Sessions_Module_Batches] FOREIGN KEY([Batch_id])
REFERENCES [dbo].[Module_Batches] ([Batch_Id])
GO

ALTER TABLE [dbo].[Batch_Sessions] CHECK CONSTRAINT [FK_Batch_Sessions_Module_Batches]
GO

