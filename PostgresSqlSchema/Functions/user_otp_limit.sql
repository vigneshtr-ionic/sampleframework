CREATE OR REPLACE FUNCTION public.user_otp_limit(par_userid integer)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
declare
    var_count integer;
begin
    select
        otp_count
        into var_count
       from public.user_otp_logs
        where user_id = par_userid and otp_date = CURRENT_DATE;

    if (var_count is null) then
        delete from public.user_otp_logs
            where user_id = par_userid;
        insert into public.user_otp_logs
        values (par_userid, 1, CURRENT_DATE);
        return 
            1;
    else
        update public.user_otp_logs
        set otp_count = otp_count + 1
            where user_id = par_userid and otp_date = CURRENT_DATE;
        return   var_count + 1;
    end if;
end;
$function$
;