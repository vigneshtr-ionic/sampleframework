CREATE OR ALTER TRIGGER [dbo].[TR_Module_Audiences_Delete]
ON [dbo].[Module_Audiences]
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Delete from Module_Audience_Metadata
    DELETE mam
    FROM [dbo].[Module_Audience_Metadata] mam
    INNER JOIN deleted d ON d.Module_ID = mam.Module_ID AND d.User_Id = mam.User_Id;
    
    -- Delete from Module_Participation_Log
    DELETE mpl
    FROM [dbo].[Module_Participation_Log] mpl
    INNER JOIN deleted d ON d.Module_ID = mpl.Module_ID AND d.User_Id = mpl.User_Id;
    
    -- Delete from Module_Session_Participation_Log
    DELETE mspl
    FROM [dbo].[Module_Session_Participation_Log] mspl
    INNER JOIN deleted d ON d.Module_ID = mspl.Module_ID AND d.User_Id = mspl.User_Id;
END;
