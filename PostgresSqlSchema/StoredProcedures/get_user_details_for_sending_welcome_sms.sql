CREATE OR REPLACE PROCEDURE public.get_user_details_for_sending_welcome_sms(IN par_userids text, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
/* --- */
begin
    open p_refcur for
    select
        first_name as firstname, last_name as lastname, user_name as username, password, (select
            field_value
            from public.user_meta_data
            where user_id = users.user_id and field_id = 8
            limit 1) as mobilenumber
        from public.users
        where (user_status = 1 or user_status = 3) and user_id in (select
            item
            from public.util_splitstring(par_userids, ',')) and (select
            field_value
            from public.user_meta_data
            where user_id = users.user_id and field_id = 8
            limit 1) <> '';
end;
$procedure$
;