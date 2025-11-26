CREATE OR REPLACE FUNCTION public.fn_trg_module_audiences_sync_delete()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
/* Create or Alter Delete Trigger */
BEGIN
    DELETE FROM public.module_audiences_copy AS mac
    USING deleted
        WHERE mac.module_id = deleted.module_id AND mac.user_id = deleted.user_id;
    RETURN NULL;
END;
$function$
;