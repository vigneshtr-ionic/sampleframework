CREATE OR REPLACE FUNCTION public.delete_module_batches(par_modulebatchids text)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
declare
    var_whereconditionforbatch_id text;
    var_fileattachmentids text;
    var_whereconditionforfileattachments_id text;
begin
    begin
       
        if (par_modulebatchids is not null and lower(par_modulebatchids) <> lower('')) then
            var_whereconditionforbatch_id := 'where batch_id in (' || par_modulebatchids || ')';
            /* drop table if exists #tempbatches */
            create temporary table t$tempbatches
            (batch_id integer);
            insert into t$tempbatches
            select
                value
                from string_split(par_modulebatchids, ',');
            /* drop table if exists #tempfileattachments */
            create temporary table t$tempfileattachments
            (attachment_id integer);
            insert into t$tempfileattachments
            select distinct
                fileattachments.attachment_id
                from public.file_attachments as fileattachments
                inner join t$tempbatches
                    on fileattachments.attachment_context_id = t$tempbatches.batch_id and fileattachments.attachment_context_type = 7;
            /* batch_attachment */
            var_fileattachmentids := (select distinct
                string_agg(attachment_id, ',')
                from t$tempfileattachments);
            var_whereconditionforfileattachments_id := 'where attachment_id in (' || var_fileattachmentids || ')';
            call public.inserttodeletedtable('module_batch_instructors', var_whereconditionforbatch_id);
            delete from public.module_batch_instructors
            using t$tempbatches
                where t$tempbatches.batch_id = module_batch_instructors.batch_id;
            call public.inserttodeletedtable('batch_sessions', var_whereconditionforbatch_id);
            delete from public.batch_sessions as batchsessions
            using t$tempbatches
                where t$tempbatches.batch_id = batchsessions.batch_id;
            call public.inserttodeletedtable('file_attachment_pages', var_whereconditionforfileattachments_id);
            delete from public.file_attachment_pages as fileattachmentpages
            using t$tempfileattachments
                where fileattachmentpages.attachment_id = t$tempfileattachments.attachment_id;
            call public.inserttodeletedtable('file_attachments', var_whereconditionforfileattachments_id);
            delete from public.file_attachments as fileattachments
            using t$tempfileattachments
                where fileattachments.attachment_id = t$tempfileattachments.attachment_id;
            call public.inserttodeletedtable('module_nomination_invitees', var_whereconditionforbatch_id);
            delete from public.module_nomination_invitees
            using t$tempbatches
                where module_nomination_invitees.batch_id = t$tempbatches.batch_id;
            call public.inserttodeletedtable('module_batches', var_whereconditionforbatch_id);
            delete from public.module_batches
            using t$tempbatches
                where module_batches.batch_id = t$tempbatches.batch_id;
        end if;
      
        exception
            when others then
               
                raise;
    end;
  
    
    drop table if exists t$tempbatches;
    
    
    drop table if exists t$tempfileattachments;
    
end;
$function$
;