CREATE OR REPLACE PROCEDURE public.skill_scoring_archive_and_recompute_role_score(IN par_userid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_archivedrolescore numeric(18, 2) default (select
        role_fitment_score
        from public.user_role_scores
        where user_id = par_userid);
    var_newrolescore numeric(18, 2) default (select
        role_fitment_score
        from public.user_role_scores
        where user_id = par_userid);
begin
    /* check if record exists in user_role_scores_history */
    if exists (select
        1
        from public.user_role_scores_history
        where user_id = par_userid and aws_sqlserver_ext.conv_string_to_date(updated_on) = aws_sqlserver_ext.conv_string_to_date(timezone('utc', current_timestamp(6)))) then
        /* update user_role_scores_history with new values */
        update public.user_role_scores_history
        set role_fitment_score = var_archivedrolescore, updated_on = timezone('utc', current_timestamp(6))
            where user_id = par_userid and aws_sqlserver_ext.conv_string_to_date(updated_on) = aws_sqlserver_ext.conv_string_to_date(timezone('utc', current_timestamp(6)));
    else
        /* else if no user_role_scores_history record exists */
        /* insert into user_role_scores_history */
        insert into public.user_role_scores_history (user_id, role_fitment_score, updated_on)
        values (par_userid, var_archivedrolescore, timezone('utc', current_timestamp(6)));
    end if;
    /* execute stored procedure to recompute the rolescore */
    call public.skillscoring_checkandupdaterolescoreforuser(par_userid);
    open p_refcur for
    select
        var_archivedrolescore as archivedrolescore, var_newrolescore as newrolescore;
end;
$procedure$
;