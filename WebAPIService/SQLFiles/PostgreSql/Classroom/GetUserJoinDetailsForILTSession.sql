-- DROP TABLE IF EXISTS tblInputParameters;
-- DROP TABLE IF EXISTS tblIltUserJoinDetails;
CREATE TEMP TABLE tblInputParameters AS 
    SELECT @isInstantAppEnabled as isInstantAppEnabled;

CREATE TEMP TABLE tblIltUserJoinDetails (
    userId INT,
    sessionId INT,
    providerType INT,
    joinUrl TEXT
);

DO $$
DECLARE 
    disprzLiveV2 INT := 50002;
    isInstantAppEnabled BOOLEAN := (SELECT isInstantAppEnabled FROM tblInputParameters);
BEGIN
    IF @userId IS NOT NULL THEN
        INSERT INTO tblIltUserJoinDetails(userId, sessionId, providerType, joinUrl)
        SELECT 
            @userId AS userId,
            lstem.Entity_Id AS sessionId,
            lstem.Live_Session_Provider_Type AS providerType,
            CASE 
                WHEN lstem.Live_Session_Provider_Type = disprzLiveV2 THEN jsonb_extract_path_text(lstem.Mapping_Meta_Data::jsonb, 'guestUrl')
                WHEN isInstantAppEnabled THEN jsonb_extract_path_text(lstema.Audience_Metadata::jsonb, 'joinUrl')
                ELSE NULL
            END AS joinUrl
        FROM Batch_Sessions bs 
        JOIN Live_Session_To_Entity_Mappings lstem 
            ON lstem.Entity_Id = bs.Module_SessionRecord_Id
        LEFT JOIN Live_Session_To_Entity_Module_Audiences lstema 
            ON isInstantAppEnabled 
            AND lstema.Entity_Id = lstem.Entity_ID 
            AND lstema.User_Id = @userId
        WHERE bs.Batch_id = @batchId 
        AND lstem.Mapping_Meta_Data IS JSON;
    ELSE
        WITH AudienceBatchUserIds AS (
            SELECT 
                User_Id AS userId,  
                (audmeta.batchId)::INT AS batchId  
            FROM Module_Audiences   
            CROSS JOIN LATERAL (
                SELECT (Audience_Metadata->>'batchId')::INT AS batchId   
                UNION ALL  
                SELECT (value->>'batchId')::INT
                FROM jsonb_array_elements(Audience_Metadata->'additionalBatches') AS additionalBatches(value)
            ) AS audMeta  
            WHERE Module_ID = @moduleId AND audMeta.batchId = @batchId
        )
        INSERT INTO tblIltUserJoinDetails(userId, sessionId, providerType, joinUrl)
        SELECT 
            abui.userId AS userId,
            lstem.Entity_Id AS sessionId,
            lstem.Live_Session_Provider_Type AS providerType,
            CASE 
                WHEN lstem.Live_Session_Provider_Type = disprzLiveV2 THEN jsonb_extract_path_text(lstem.Mapping_Meta_Data::jsonb, 'guestUrl')
                WHEN isInstantAppEnabled THEN jsonb_extract_path_text(lstema.Audience_Metadata::jsonb, 'joinUrl')
                ELSE NULL
            END AS joinUrl
        FROM AudienceBatchUserIds abui
        JOIN Batch_Sessions bs ON bs.Batch_id = abui.batchId
        JOIN Live_Session_To_Entity_Mappings lstem ON lstem.Entity_Id = bs.Module_SessionRecord_Id
        LEFT JOIN Live_Session_To_Entity_Module_Audiences lstema 
            ON isInstantAppEnabled 
            AND lstema.Entity_Id = lstem.Entity_ID 
            AND lstema.User_Id = abui.userId
        WHERE lstem.Mapping_Meta_Data IS JSON;
    END IF;
END $$;
SELECT * FROM tblIltUserJoinDetails