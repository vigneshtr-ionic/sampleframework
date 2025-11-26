CREATE OR REPLACE FUNCTION public.getbuzzpostsfork12(par_programid integer, par_userid integer, par_courseid integer, par_latestbuzzid integer)
 RETURNS TABLE(buzzpostid integer, buzzpostcontent text, buzzpostcontextid integer, buzzpostsharetype integer, buzzpostcontexttype integer, buzzposttype integer, buzzpostmetadata text, createdon timestamp without time zone, updatedon timestamp without time zone, createdby integer, status integer, viewcount integer, audioreplycount integer, videoreplycount integer, textreplycount integer, hascurrentuserassigned boolean, contextname text, batchname text, attachmentsjson json, isunread boolean, authorname text, authorprofileimage text)
 LANGUAGE plpgsql
AS $function$
/* ---------------- */
begin
    return query
    with ctecourseids
    as (select
        courses.course_id
        from public.courses
        where program_id = par_programid and par_courseid is null
    union
    select
        par_courseid
    union
    select
        course_id
        from public.course_user_mapping
        where user_id = par_userid and (par_programid is null or par_programid = 0) and par_courseid is null
    union
    select
        course_id
        from public.batches_user_mapping
        where user_id = par_userid and (par_programid is null or par_programid = 0) and par_courseid is null)
    select
        buzzpostid, buzzpostcontent, buzzpostcontextid, buzzpostsharetype, buzzpostcontexttype, buzzposttype, buzzpostmetadata, createdon, updatedon, createdby, status, viewcount, audioreplycount, videoreplycount, textreplycount, hascurrentuserassigned, contextname, batchname, attachments as attachmentsjson, aws_sqlserver_ext.tomsbit(isunread) as isunread, display_name as authorname, profile_pic as authorprofileimage
        from (select
            buzzpost_id as buzzpostid, buzzpost_content as buzzpostcontent, buzz_context_id as buzzpostcontextid, buzzpost_share_type as buzzpostsharetype, buzz_context_type as buzzpostcontexttype, buzzpost_type as buzzposttype, buzzpost_metadata as buzzpostmetadata, created_on as createdon, updated_on as updatedon, created_by as createdby, status as status, view_count as viewcount, audio_reply_count as audioreplycount, video_reply_count as videoreplycount, text_reply_count as textreplycount,
            case
                when exists (select
                    user_id
                    from public.course_user_mapping
                    where user_id = par_userid and course_id in (select
                        course_id
                        from ctecourseids
                        where course_id is not null)) then 1
                when exists (select
                    user_id
                    from public.batches
                    inner join public.batches_user_mapping
                        on batches.batch_id = batches_user_mapping.batch_id
                    where batches.course_id in (select
                        course_id
                        from ctecourseids
                        where course_id is not null) and user_id = par_userid) then 1
                else 0
            end as hascurrentuserassigned, null as contextname, null as batchname, (select
                json_agg(temp_1)
                from (select
                    buzzpost_id, attachment_id, attachment_metadata, file_extn, orginal_file_url, is_downloadable
                    from public.buzzpost_attachments
                    where buzzpost_id = buzzposts.buzzpost_id) as temp_1) as attachments, (case
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid) and exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 1
                when (select
                    viewed_on
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid
                    order by viewed_on desc nulls last
                    limit 1) < (select
                    commented_on
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id
                    order by commented_on desc nulls last
                    limit 1) then 1
                else 0
            end) as isunread
            from public.buzzposts
            where buzzposts.buzz_context_id = par_programid and par_courseid is null and buzzpost_share_type = 1 and buzzposts.buzzpost_id > coalesce(par_latestbuzzid, 0)
        union
        select
            buzzpost_id as buzzpostid, buzzpost_content as buzzpostcontent, buzz_context_id as buzzpostcontextid, buzzpost_share_type as buzzpostsharetype, buzz_context_type as buzzpostcontexttype, buzzpost_type as buzzposttype, buzzpost_metadata as buzzpostmetadata, created_on as createdon, updated_on as updatedon, created_by as createdby, status as status, view_count as viewcount, audio_reply_count as audioreplycount, video_reply_count as videoreplycount, text_reply_count as textreplycount,
            case
                when exists (select
                    user_id
                    from public.course_user_mapping
                    where user_id = par_userid and course_id = buzzposts.buzz_context_id) then 1
                when exists (select
                    user_id
                    from public.batches
                    inner join public.batches_user_mapping
                        on batches.batch_id = batches_user_mapping.batch_id
                    where user_id = par_userid and batches.course_id = buzzposts.buzz_context_id) then 1
                else 0
            end as hascurrentuserassigned, (select
                course_name
                from public.courses
                where course_id = buzzposts.buzz_context_id) as contextname, null as batchname, (select
                json_agg(temp_2)
                from (select
                    buzzpost_id, attachment_id, attachment_metadata, file_extn, orginal_file_url, is_downloadable
                    from public.buzzpost_attachments
                    where buzzpost_id = buzzposts.buzzpost_id) as temp_2) as attachments, (case
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid) and exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 1
                when (select
                    viewed_on
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid
                    order by viewed_on desc nulls last
                    limit 1) < (select
                    commented_on
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id
                    order by commented_on desc nulls last
                    limit 1) then 1
                else 0
            end) as isunread
            from public.buzzposts
            where buzzposts.buzz_context_id in (select
                course_id
                from ctecourseids
                where course_id is not null) and buzzpost_share_type = 3 and buzz_context_type != 3 and buzzposts.buzzpost_id > coalesce(par_latestbuzzid, 0)
        union
        select
            buzzpost_id as buzzpostid, buzzpost_content as buzzpostcontent, buzz_context_id as buzzpostcontextid, buzzpost_share_type as buzzpostsharetype, buzz_context_type as buzzpostcontexttype, buzzpost_type as buzzposttype, buzzpost_metadata as buzzpostmetadata, created_on as createdon, updated_on as updatedon, created_by as createdby, status as status, view_count as viewcount, audio_reply_count as audioreplycount, video_reply_count as videoreplycount, text_reply_count as textreplycount,
            case
                when exists (select
                    user_id
                    from public.buzzpost_batches
                    inner join public.batches_user_mapping
                        on buzzpost_batches.batch_id = batches_user_mapping.batch_id and batches_user_mapping.user_id = par_userid
                    where buzzpost_batches.buzzpost_id = buzzposts.buzzpost_id and buzzpost_batches.course_id = buzzposts.buzz_context_id) then 1
                else 0
            end as hascurrentuserassigned, (select
                course_name
                from public.courses
                where course_id = buzzposts.buzz_context_id) as contextname, (select
                batch_name
                from public.batches
                where batch_id in ((select
                    buzzpost_batches.batch_id
                    from public.buzzpost_batches
                    inner join public.batches_user_mapping
                        on buzzpost_batches.batch_id = batches_user_mapping.batch_id and batches_user_mapping.user_id = par_userid
                    where buzzpost_batches.buzzpost_id = buzzposts.buzzpost_id and buzzpost_batches.course_id = buzzposts.buzz_context_id
                    limit 1))) as batchname, (select
                json_agg(temp_3)
                from (select
                    buzzpost_id, attachment_id, attachment_metadata, file_extn, orginal_file_url, is_downloadable
                    from public.buzzpost_attachments
                    where buzzpost_id = buzzposts.buzzpost_id) as temp_3) as attachments, (case
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid) and exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 1
                when (select
                    viewed_on
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid
                    order by viewed_on desc nulls last
                    limit 1) < (select
                    commented_on
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id
                    order by commented_on desc nulls last
                    limit 1) then 1
                else 0
            end) as isunread
            from public.buzzposts
            where buzzposts.buzz_context_id in (select
                course_id
                from ctecourseids
                where course_id is not null) and buzzpost_share_type = 3 and buzz_context_type = 3 and buzzposts.buzzpost_id > coalesce(par_latestbuzzid, 0)
        union
        select
            buzzposts.buzzpost_id as buzzpostid, buzzpost_content as buzzpostcontent, buzz_context_id as buzzpostcontextid, buzzpost_share_type as buzzpostsharetype, buzz_context_type as buzzpostcontexttype, buzzpost_type as buzzposttype, buzzpost_metadata as buzzpostmetadata, created_on as createdon, buzzposts.updated_on as updatedon, created_by as createdby, status as status, view_count as viewcount, audio_reply_count as audioreplycount, video_reply_count as videoreplycount, text_reply_count as textreplycount, 1 as hascurrentuserassigned, null as contextname, null as batchname, (select
                json_agg(temp_4)
                from (select
                    buzzpost_id, attachment_id, attachment_metadata, file_extn, orginal_file_url, is_downloadable
                    from public.buzzpost_attachments
                    where buzzpost_id = buzzposts.buzzpost_id) as temp_4) as attachments, (case
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid) and exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 1
                when (select
                    viewed_on
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid
                    order by viewed_on desc nulls last
                    limit 1) < (select
                    commented_on
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id
                    order by commented_on desc nulls last
                    limit 1) then 1
                else 0
            end) as isunread
            from public.buzzposts
            inner join public.buzzpost_audience
                on buzzposts.buzzpost_id = buzzpost_audience.buzzpost_id
            where user_id = par_userid and par_courseid is null and buzzposts.buzzpost_id > coalesce(par_latestbuzzid, 0)
        union
        select
            buzzpost_id as buzzpostid, buzzpost_content as buzzpostcontent, buzz_context_id as buzzpostcontextid, buzzpost_share_type as buzzpostsharetype, buzz_context_type as buzzpostcontexttype, buzzpost_type as buzzposttype, buzzpost_metadata as buzzpostmetadata, created_on as createdon, updated_on as updatedon, created_by as createdby, status as status, view_count as viewcount, audio_reply_count as audioreplycount, video_reply_count as videoreplycount, text_reply_count as textreplycount,
            case
                when exists (select
                    user_id
                    from public.course_user_mapping
                    where user_id = par_userid and course_id in (select
                        course_id
                        from ctecourseids
                        where course_id is not null)) then 1
                when exists (select
                    user_id
                    from public.batches
                    inner join public.batches_user_mapping
                        on batches.batch_id = batches_user_mapping.batch_id
                    where batches.course_id in (select
                        course_id
                        from ctecourseids
                        where course_id is not null) and user_id = par_userid) then 1
                else 0
            end as hascurrentuserassigned, null as contextname, null as batchname, (select
                json_agg(temp_5)
                from (select
                    buzzpost_id, attachment_id, attachment_metadata, file_extn, orginal_file_url, is_downloadable
                    from public.buzzpost_attachments
                    where buzzpost_id = buzzposts.buzzpost_id) as temp_5) as attachments, (case
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 0
                when not exists (select
                    view_id
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid) and exists (select
                    comment_id
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id) then 1
                when (select
                    viewed_on
                    from public.buzzpost_views
                    where buzzpost_id = buzzposts.buzzpost_id and user_id = par_userid
                    order by viewed_on desc nulls last
                    limit 1) < (select
                    commented_on
                    from public.buzzpost_comments
                    where buzzpost_id = buzzposts.buzzpost_id
                    order by commented_on desc nulls last
                    limit 1) then 1
                else 0
            end) as isunread
            from public.buzzposts
            where (par_programid is null or par_programid = 0) and par_courseid is null and buzzpost_share_type = 1 and buzzposts.buzzpost_id > coalesce(par_latestbuzzid, 0) and buzzposts.buzz_context_id in (select
                programs.program_id
                from public.course_user_mapping
                inner join public.courses
                    on course_user_mapping.course_id = courses.course_id
                inner join public.programs
                    on courses.program_id = programs.program_id
                where user_id = par_userid
            union
            select
                programs.program_id
                from public.batches_user_mapping
                inner join public.courses
                    on batches_user_mapping.course_id = courses.course_id
                inner join public.programs
                    on courses.program_id = programs.program_id
                where user_id = par_userid)) as a
        inner join public.users
            on a.createdby = users.user_id
        where hascurrentuserassigned = 1 and status != 1
        order by createdon desc nulls last;
end;
$function$
;