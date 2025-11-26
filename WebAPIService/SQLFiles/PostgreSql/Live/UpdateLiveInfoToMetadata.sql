UPDATE Modules
SET Module_Metadata = jsonb_set(Module_Metadata, '{meetingEndTime}', to_jsonb(@meetingEndTime::text), true)
WHERE Module_id = @moduleId;

UPDATE Modules
SET Module_Metadata = jsonb_set(Module_Metadata, '{participantsCount}', to_jsonb(@participantsCount::text), true)
WHERE Module_id = @moduleId;