CREATE OR REPLACE PROCEDURE public.user_otp_limit(IN par_userid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_count integer;
begin
    select
        otp_count
        into var_count
        from public.user_otp_logs
        where user_id = par_userid and otp_date = aws_sqlserver_ext.conv_string_to_date(timezone('utc', current_timestamp(6)));

    if (var_count is null) then
        delete from public.user_otp_logs
            where user_id = par_userid;
        insert into public.user_otp_logs
        values (par_userid, 1, timezone('utc', current_timestamp(6)));
        open p_refcur for
        select
            1;
    else
        update public.user_otp_logs
        set otp_count = otp_count + 1
            where user_id = par_userid and otp_date = aws_sqlserver_ext.conv_string_to_date(timezone('utc', current_timestamp(6)));
        open p_refcur for
        select
            var_count + 1;
    end if;
end;
$procedure$
;