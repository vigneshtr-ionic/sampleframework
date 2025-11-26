CREATE OR REPLACE FUNCTION public.skillscoring_archive_and_recompute_role_score(par_userid integer)
 RETURNS TABLE(archivedrolescore numeric, newrolescore numeric)
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_ArchivedRoleScore NUMERIC(18, 2) DEFAULT (SELECT
        role_fitment_score
        FROM public.user_role_scores
        WHERE user_id = par_UserId);
    var_NewRoleScore NUMERIC(18, 2) DEFAULT (SELECT
        role_fitment_score
        FROM public.user_role_scores
        WHERE user_id = par_UserId);
BEGIN
    /* Check if record exists in User_Role_Scores_History */
    IF EXISTS (SELECT
        1
        FROM public.user_role_scores_history
        WHERE user_id = par_UserId AND  updated_on::date = CURRENT_DATE) THEN
        /* Update User_Role_Scores_History with new values */
        UPDATE public.user_role_scores_history
        SET role_fitment_score = var_ArchivedRoleScore, updated_on = CURRENT_TIMESTAMP(6)
		WHERE user_id = par_UserId AND  updated_on::date = CURRENT_DATE;
    ELSE
        /* Else if no User_Role_Scores_History record exists */
        /* INSERT INTO User_Role_Scores_History */
        INSERT INTO public.user_role_scores_history (user_id, role_fitment_score, updated_on)
        VALUES (par_UserId, var_ArchivedRoleScore, CURRENT_TIMESTAMP(6));
    END IF;
    /* Execute stored procedure to recompute the RoleScore */
    CALL public.skillscoring_check_and_update_role_score_for_user(par_UserId);
    return query 
    SELECT
        var_ArchivedRoleScore AS archivedrolescore, var_NewRoleScore AS newrolescore;
END;
$function$
;