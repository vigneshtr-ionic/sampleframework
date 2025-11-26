CREATE OR REPLACE FUNCTION public.get_batch_overlaps(par_userids text, par_startdate timestamp without time zone, par_enddate timestamp without time zone, par_batchid integer)
 RETURNS TABLE(userid integer, username character varying, userfullname character varying, batchid integer, batchname character varying, modulename character varying, batchstartdate timestamp without time zone, batchenddate timestamp without time zone)
 LANGUAGE plpgsql
AS $function$
BEGIN
    CREATE TEMPORARY TABLE t$tbluserids
    (userid INTEGER);
    INSERT INTO t$tbluserids
    SELECT
        value
        FROM string_split(par_userIds, ',');
    return query
    SELECT
        u.user_id AS userid, u.user_name AS username, u.display_name AS userfullname, mb.batch_id AS batchid, mb.batch_name AS batchname, m.module_name AS modulename, mb.batch_start_date AS batchstartdate, mb.batch_end_date AS batchenddate
        FROM public.classroom_module_users AS cmu
        JOIN public.module_batches AS mb
            ON cmu.batch_id = mb.batch_id
        JOIN t$tbluserids
            ON cmu.user_id = t$tbluserids.userid
        JOIN public.modules AS m
            ON mb.module_id = m.module_id
        JOIN public.users AS u
            ON cmu.user_id = u.user_id
        WHERE mb.batch_start_date BETWEEN par_startDate AND par_endDate OR mb.batch_end_date BETWEEN par_startDate AND par_endDate OR mb.batch_start_date < par_startDate AND mb.batch_end_date > par_endDate AND cmu.batch_id != par_batchId;
    
    DROP TABLE IF EXISTS t$tbluserids;

END;
$function$
;