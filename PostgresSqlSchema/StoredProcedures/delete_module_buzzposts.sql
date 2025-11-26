CREATE OR REPLACE PROCEDURE public.delete_module_buzzposts(IN par_moduleid text)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_modulebuzzpostids text default '';
    var_buzzcontexttype_buzz integer default 2;
    var_buzzcontexttype_buzz_comment_attachment integer default 5;
    var_file_attachment_ids text default '';
    var_whereconditionforfileattachments text;
    var_whereconditionforbuzzpost_id text;
begin
    begin
       
        var_modulebuzzpostids := (select
            string_agg(buzzpost_id::text, ',')
            from public.buzzposts
            where buzz_context_id = par_moduleid::integer and buzzpost_share_type = 7);

        if (var_modulebuzzpostids is not null and lower(var_modulebuzzpostids) <> lower('')) then
            /* drop table if exists ##tempbuzzpostids */
            create temporary table t$tempbuzzpostids
            (buzzpost_id integer);
            insert into t$tempbuzzpostids
            select
                value
                from string_split(var_modulebuzzpostids, ',');
            create temporary table t$tempfileattachmentids
            (attachment_id integer);
            insert into t$tempfileattachmentids
            select
                attachment_id
                from public.file_attachments as fileattachments
                inner join t$tempbuzzpostids
                    on t$tempbuzzpostids.buzzpost_id = fileattachments.attachment_context_id
                where fileattachments.attachment_context_type in (var_buzzcontexttype_buzz, var_buzzcontexttype_buzz_comment_attachment);
            var_file_attachment_ids := (select distinct
                string_agg(attachment_id, ',')
                from t$tempfileattachmentids);
            var_whereconditionforfileattachments := 'where attachment_id = ' || var_file_attachment_ids;

            if (var_modulebuzzpostids is not null and lower(var_modulebuzzpostids) <> lower('')) then
                call public.inserttodeletedtable('file_attachment_pages', var_whereconditionforfileattachments);
                delete from public.file_attachment_pages as fileattachmentpages
                using t$tempfileattachmentids
                    where t$tempfileattachmentids.attachment_id = fileattachmentpages.attachment_id;
                call public.inserttodeletedtable('file_attachments', var_whereconditionforfileattachments);
                delete from public.file_attachments as fileattachments
                using t$tempfileattachmentids
                    where t$tempfileattachmentids.attachment_id = fileattachments.attachment_id;
            end if;
            var_whereconditionforbuzzpost_id := 'where buzzpost_id in (' || var_modulebuzzpostids || ')';
            call public.inserttodeletedtable('buzzpost_audience', var_whereconditionforbuzzpost_id);
            delete from public.buzzpost_audience
            using t$tempbuzzpostids
                where t$tempbuzzpostids.buzzpost_id = buzzpost_audience.buzzpost_id;
            /* commenting this as it is related to k12 */
            /* exec inserttodeletedtable 'buzzpost_batches',@whereconditionforbuzzpost_id; */
            /* delete buzzpost_batches from  buzzpost_batches inner join #tempbuzzpostids */
            /* on #tempbuzzpostids.buzzpost_id = buzzpost_batches.buzzpost_id */
            call public.inserttodeletedtable('buzzpost_comments', var_whereconditionforbuzzpost_id);
            delete from public.buzzpost_comments
            using t$tempbuzzpostids
                where t$tempbuzzpostids.buzzpost_id = buzzpost_comments.buzzpost_id;
            call public.inserttodeletedtable('buzzpost_views', var_whereconditionforbuzzpost_id);
            delete from public.buzzpost_views
            using t$tempbuzzpostids
                where t$tempbuzzpostids.buzzpost_id = buzzpost_views.buzzpost_id;
            call public.inserttodeletedtable('buzzpost_attachment_pages', var_whereconditionforbuzzpost_id);
            delete from public.buzzpost_attachment_pages
            using t$tempbuzzpostids
                where t$tempbuzzpostids.buzzpost_id = buzzpost_attachment_pages.buzzpost_id;
            call public.inserttodeletedtable('buzzpost_attachments', var_whereconditionforbuzzpost_id);
            delete from public.buzzpost_attachments
            using t$tempbuzzpostids
                where t$tempbuzzpostids.buzzpost_id = buzzpost_attachments.buzzpost_id;
            call public.inserttodeletedtable('buzzposts', var_whereconditionforbuzzpost_id);
            delete from public.buzzposts
            using t$tempbuzzpostids
                where t$tempbuzzpostids.buzzpost_id = buzzposts.buzzpost_id;
        end if;
       
        exception
            when others then
             
                raise;
    end;
    
    
    drop table if exists t$tempbuzzpostids;
   
    
    drop table if exists t$tempfileattachmentids;
    
end;
$procedure$
;