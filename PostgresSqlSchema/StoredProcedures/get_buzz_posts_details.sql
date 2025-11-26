CREATE OR REPLACE PROCEDURE public.get_buzz_posts_details(IN par_buzzpostid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_everyone integer default 1;
    var_specificaudience integer default 2;
    var_specificcontext integer default 3;
    var_specificteam integer default 4;
    var_all integer default 5;
    var_specific integer default 6;
    var_specificmodule integer default 7;
begin
    /* drop table if exists #tblbuzzposts */
    create temporary table t$tblbuzzposts
    (buzzpost_id integer,
        contextid integer,
        updated_on timestamp without time zone,
        created_by integer,
        status integer,
        contextname varchar(300),
        contextimage varchar(300));
    insert into t$tblbuzzposts
    select
        buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status,
        case
            when buzzposts.buzzpost_share_type = var_specificteam then teams.team_name
            when buzzposts.buzzpost_share_type = var_specificmodule then module_name
            else skills.skill_name
        end as contextname,
        case
            when buzzposts.buzzpost_share_type = var_specificmodule then module_image_url
            else null
        end as contextimage
        from public.buzzposts
        left outer join public.skills
            on skills.skill_id = buzzposts.buzz_context_id
        left outer join public.teams
            on teams.team_id = buzzposts.buzz_context_id and buzzposts.buzz_context_type = 4
        left outer join public.modules
            on module_id = buzzposts.buzz_context_id
        where buzzposts.buzzpost_id = par_buzzpostid;
    open p_refcur for
    select
        buzzposts.buzzpost_id as buzzpostid, buzzposts.created_by as createdby, buzzpost_content as buzzpostcontent, view_count as viewcount, display_name as authorname, (select
            json_agg(temp_1)
            from (select
                user_id, field_id, field_value
                from public.user_meta_data
                where user_meta_data.user_id = users.user_id) as temp_1) as usermetalistjson, profile_pic as authorprofileimage, video_reply_count as videoreplycount, audio_reply_count as audioreplycount, buzz_context_id as buzzpostcontextid, buzzpost_share_type as buzzpostsharetype, text_reply_count as textreplycount, contextname, contextimage, buzzposts.status as status, buzzposts.created_on as createdon, buzzpost_type as buzzposttype, (select
            json_agg(temp_2)
            from (select
                buzzpost_audience.user_id
                from public.buzzpost_audience
                where buzzpost_audience.buzzpost_id = buzzposts.buzzpost_id) as temp_2) as audiencesjson, buzzpost_metadata as buzzpostmetadata, (select
            json_agg(temp_3)
            from (select
                buzzpost_id, attachment_id, attachment_metadata, file_extn, orginal_file_url, is_downloadable
                from public.buzzpost_attachments
                where buzzpost_id = buzzposts.buzzpost_id) as temp_3) as attachmentsjson
        from t$tblbuzzposts
        inner join public.buzzposts
            on t$tblbuzzposts.buzzpost_id = buzzposts.buzzpost_id
        inner join public.users
            on buzzposts.created_by = users.user_id
        where buzzposts.buzzpost_id = par_buzzpostid;
    /*
    
    drop table if exists t$tblbuzzposts;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;