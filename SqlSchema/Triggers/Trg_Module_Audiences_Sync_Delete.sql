/****** Object:  Trigger [dbo].[Trg_Module_Audiences_Sync_Delete]    Script Date: 1/30/2020 3:16:40 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER TRIGGER [dbo].[Trg_Module_Audiences_Sync_Delete] ON [dbo].[Module_Audiences] 
FOR DELETE  AS
BEGIN
	DELETE MAC FROM 
		Module_Audiences_Copy MAC 
		INNER JOIN deleted
		ON MAC.Module_ID = deleted.Module_ID 
			AND MAC.User_Id = deleted.User_Id
END
GO

ALTER TABLE [dbo].[Module_Audiences] ENABLE TRIGGER [Trg_Module_Audiences_Sync_Delete]
GO
