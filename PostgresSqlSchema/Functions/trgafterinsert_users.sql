CREATE OR REPLACE FUNCTION public.trgafterinsert_users()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
    UPDATE public.users
    SET display_name = CONCAT(first_name, ' ', last_name)
        WHERE user_id IN (SELECT
            inserted.user_id
            FROM inserted);
    RETURN NULL;
END;
$function$
;