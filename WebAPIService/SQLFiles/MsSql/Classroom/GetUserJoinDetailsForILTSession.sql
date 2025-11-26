DECLARE @disprzLiveV2 INT = 50002;
-- DECLARE @moduleId INT = 10681;
-- DECLARE @batchId INT = 331;
-- DECLARE @userId INT = NULL;
-- DECLARE @isInstantAppEnabled INT = 1;

IF (@userId IS NOT NULL)
BEGIN
    SELECT 
        @userId AS userId,
        lstem.Entity_Id AS sessionId,
        lstem.Live_Session_Provider_Type AS providerType,
        IIF(lstem.Live_Session_Provider_Type = @disprzLiveV2, 
            JSON_VALUE(lstem.Mapping_Meta_Data, '$.guestUrl'), 
            IIF(@isInstantAppEnabled = 1, JSON_VALUE(lstema.Audience_Metadata, '$.joinUrl'), NULL)
        ) AS joinUrl
    FROM Batch_Sessions bs 
    JOIN Live_Session_To_Entity_Mappings lstem 
        ON lstem.Entity_Id = bs.Module_SessionRecord_Id
    LEFT JOIN Live_Session_To_Entity_Module_Audiences lstema 
        ON @isInstantAppEnabled = 1 
        AND lstema.Entity_Id = lstem.Entity_ID 
        AND lstema.User_Id = @userId
    WHERE bs.Batch_id = @batchId 
        AND ISJSON(lstem.Mapping_Meta_Data) = 1;
END
ELSE
BEGIN    
    SELECT 
        mam.User_Id AS userId,
        lstem.Entity_Id AS sessionId,
        lstem.Live_Session_Provider_Type AS providerType,
        IIF(
            lstem.Live_Session_Provider_Type = @disprzLiveV2, 
            JSON_VALUE(lstem.Mapping_Meta_Data, '$.guestUrl'), 
            IIF(@isInstantAppEnabled = 1, JSON_VALUE(lstema.Audience_Metadata, '$.joinUrl'), NULL)
        ) AS joinUrl
    FROM 
        Module_Audience_Metadata mam
    JOIN 
        Batch_Sessions bs ON bs.Batch_id = mam.Batch_Id
    JOIN 
        Live_Session_To_Entity_Mappings lstem 
        ON lstem.Entity_Id = bs.Module_SessionRecord_Id
    LEFT JOIN 
        Live_Session_To_Entity_Module_Audiences lstema 
        ON @isInstantAppEnabled = 1 
        AND lstema.Entity_Id = lstem.Entity_ID 
        AND lstema.User_Id = mam.User_Id
    WHERE 
        mam.Module_Id = @moduleId 
        AND mam.Batch_Id = @batchId
        AND ISJSON(lstem.Mapping_Meta_Data) = 1;
END