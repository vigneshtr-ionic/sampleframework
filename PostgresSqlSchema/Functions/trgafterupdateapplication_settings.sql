CREATE OR REPLACE FUNCTION public.trgafterupdateapplication_settings()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
--     insert into public.application_settings_log (setting_id, setting_name, setting_value_old, setting_value_new, updated_on)
--     select
--         inserted.setting_id, inserted.setting_name, deleted.setting_value, inserted.setting_value, timezone('utc', current_timestamp(6))
--         from inserted
--         inner join deleted
--             on inserted.setting_id = deleted.setting_id;
    return null;
end;
$function$
;