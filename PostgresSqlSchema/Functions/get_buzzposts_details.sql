CREATE OR REPLACE FUNCTION public.get_buzzposts_details(par_buzzpostid integer)
 RETURNS TABLE(buzzpostid integer, createdby integer, buzzpostcontent text, viewcount integer, authorname text, usermetalistjson json, audiencesjson json, buzzpostmetadata json, attachmentsjson json)
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_everyOne INTEGER DEFAULT 1;
    var_specificAudience INTEGER DEFAULT 2;
    var_specificContext INTEGER DEFAULT 3;
    var_specificTeam INTEGER DEFAULT 4;
    var_all INTEGER DEFAULT 5;
    var_specific INTEGER DEFAULT 6;
    var_specificModule INTEGER DEFAULT 7;
BEGIN
     DROP TABLE IF EXISTS t$tblbuzzposts; 
    CREATE TEMPORARY TABLE t$tblbuzzposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage VARCHAR(300));
    INSERT INTO t$tblbuzzposts
    SELECT
        buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status,
        CASE
            WHEN buzzposts.buzzpost_share_type = var_specificTeam THEN teams.team_name
            WHEN buzzposts.buzzpost_share_type = var_specificModule THEN module_name
            ELSE skills.skill_name
        END AS contextname,
        CASE
            WHEN buzzposts.buzzpost_share_type = var_specificModule THEN module_image_url
            ELSE NULL
        END AS contextimage
        FROM public.buzzposts
        LEFT OUTER JOIN public.skills
            ON skills.skill_id = buzzposts.buzz_context_id
        LEFT OUTER JOIN public.teams
            ON teams.team_id = buzzposts.buzz_context_id AND buzzposts.buzz_context_type = 4
        LEFT OUTER JOIN public.modules
            ON module_id = buzzposts.buzz_context_id
        WHERE buzzposts.buzzpost_id = par_buzzPostId;
return query
    SELECT
        buzzposts.buzzpost_id AS buzzpostid, buzzposts.created_by AS createdby, buzzpost_content AS buzzpostcontent, view_count AS viewcount, display_name AS authorname, (SELECT
            json_agg(temp_1)
            FROM (SELECT
                user_id, field_id, field_value
                FROM public.user_meta_data
                WHERE user_meta_data.user_id = users.user_id) AS temp_1) AS usermetalistjson, profile_pic AS authorprofileimage, video_reply_count AS videoreplycount, audio_reply_count AS audioreplycount, buzz_context_id AS buzzpostcontextid, buzzpost_share_type AS buzzpostsharetype, text_reply_count AS textreplycount, contextname, contextimage, buzzposts.status AS status, buzzposts.created_on AS createdon, buzzpost_type AS buzzposttype, (SELECT
            json_agg(temp_2)
            FROM (SELECT
                buzzpost_audience.user_id
                FROM public.buzzpost_audience
                WHERE buzzpost_audience.buzzpost_id = buzzposts.buzzpost_id) AS temp_2) AS audiencesjson, buzzpost_metadata AS buzzpostmetadata, (SELECT
            json_agg(temp_3)
            FROM (SELECT
                buzzpost_id, attachment_id, attachment_metadata, file_extn, orginal_file_url, is_downloadable
                FROM public.buzzpost_attachments
                WHERE buzzpost_id = buzzposts.buzzpost_id) AS temp_3) AS attachmentsjson
        FROM t$tblbuzzposts
        INNER JOIN public.buzzposts
            ON t$tblbuzzposts.buzzpost_id = buzzposts.buzzpost_id
        INNER JOIN public.users
            ON buzzposts.created_by = users.user_id
        WHERE buzzposts.buzzpost_id = par_buzzPostId;
  
    DROP TABLE IF EXISTS t$tblbuzzposts;
   
END;
$function$
;