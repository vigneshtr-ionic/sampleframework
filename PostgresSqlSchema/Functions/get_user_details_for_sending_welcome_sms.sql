CREATE OR REPLACE FUNCTION public.get_user_details_for_sending_welcome_sms(par_userids text)
 RETURNS TABLE(firstname text, lastname text, username text, password text, mobilenumber text)
 LANGUAGE plpgsql
AS $function$
/* --- */
begin
    return query
    select
        first_name as firstname, last_name as lastname, user_name as username, password, (select
            field_value
            from public.user_meta_data
            where user_id = users.user_id and field_id = 8
            limit 1) as mobilenumber
        from public.users
        where (user_status = 1 or user_status = 3) and user_id in (select
             unnest(STRING_TO_ARRAY(par_userids, ','))::int) and (select
            field_value
            from public.user_meta_data
            where user_id = users.user_id and field_id = 8
            limit 1) <> '';
end;
$function$
;