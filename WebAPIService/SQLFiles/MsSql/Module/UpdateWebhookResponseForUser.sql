-- Update the Audience_Metadata with the webhook response and set the updated timestamp
UPDATE Module_Audiences
SET 
    Audience_Metadata = JSON_MODIFY(
        ISNULL(NULLIF(Audience_Metadata, ''), '{}'),
        '$.webhookResponse',
        @webhookResponseJson
    ),
    Updated_On = GETUTCDATE()
WHERE 
    Module_Id = @moduleId 
    AND User_Id = @userId;