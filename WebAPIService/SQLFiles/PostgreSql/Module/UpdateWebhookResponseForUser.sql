-- Update the Audience_Metadata with the webhook response and set the updated timestamp
UPDATE Module_Audiences
SET 
    Audience_Metadata = jsonb_set(
        COALESCE(NULLIF(Audience_Metadata::text, '')::jsonb, '{}'::jsonb),
        '{webhookResponse}',
        @webhookResponseJson::jsonb
    ),
    Updated_On = current_timestamp
WHERE 
    Module_Id = @moduleId 
    AND User_Id = @userId;