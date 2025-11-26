CREATE OR REPLACE PROCEDURE public.delete_module_dependencies(IN par_moduleid integer)
 LANGUAGE plpgsql
AS $procedure$
declare
    var_moduletype integer;
    var_moduletype_live integer default 2;
    var_moduletype_classroom integer default 4;
    var_modulebatchids text default '';
    var_str_moduleid varchar(20);
    var_whereconditionformodule_id text;
    var_whereconditionforprerequisitesmodule_id text;
    var_whereconditionforremedialcoursesmodule_id text;
    var_whereconditionforlivemodule_id text;
    var_file_attachment_ids text default '';
    var_whereconditionforfileattachments text;
begin
    begin
      
        var_str_moduleid := cast (par_moduleid as varchar(20));
        var_whereconditionformodule_id := 'where module_id = ' || var_str_moduleid;
        var_whereconditionforprerequisitesmodule_id := 'where module_id = ' || var_str_moduleid || ' or module_prerequisites.prerequesite_module_id = ' || var_str_moduleid;
        var_whereconditionforremedialcoursesmodule_id := 'where module_id = ' || var_str_moduleid || ' or module_remedial_courses.remedial_module_id = ' || var_str_moduleid;
        var_whereconditionforlivemodule_id := 'where live_module_id = ' || var_str_moduleid;
        /* remove module associations */
        call public.insert_to_deleted_table('module_prerequisites', var_whereconditionforprerequisitesmodule_id);
        delete from public.module_prerequisites
            where module_id = par_moduleid or module_prerequisites.prerequesite_module_id = par_moduleid;
        call public.insert_to_deleted_table('module_remedial_courses', var_whereconditionforremedialcoursesmodule_id);
        delete from public.module_remedial_courses
            where module_id = par_moduleid or module_remedial_courses.remedial_module_id = par_moduleid;
        call public.insert_to_deleted_table('module_attribute_values', var_whereconditionformodule_id);
        delete from public.module_attribute_values
            where module_id = par_moduleid;
        select
            coalesce(module_type, 0)
            into var_moduletype
            from public.modules
            where module_id = par_moduleid;

        if (var_moduletype_classroom = var_moduletype) then
            var_file_attachment_ids := (select distinct
                string_agg(fileattachments.attachment_id, ',')
                from public.file_attachments as fileattachments
                where fileattachments.attachment_context_id = par_moduleid and fileattachments.attachment_context_type = 8);
            var_whereconditionforfileattachments := 'where attachment_id in  (' || var_file_attachment_ids || ')';
            call public.insert_to_deleted_table('file_attachment_pages', var_whereconditionforfileattachments);
            delete from public.file_attachment_pages as fileattachmentpages
                where fileattachmentpages.attachment_id in (select
                    value
                    from string_split(var_file_attachment_ids, ','));
            call public.insert_to_deleted_table('file_attachments', var_whereconditionforfileattachments);
            delete from public.file_attachments as fileattachments
                where fileattachments.attachment_id in (select
                    value
                    from string_split(var_file_attachment_ids, ','));
            var_modulebatchids := (select distinct
                string_agg(batch_id, ',')
                from public.module_batches
                where module_id = par_moduleid);

            if (var_modulebatchids is not null and lower(var_modulebatchids) <> lower('')) then
                call public.deletemodulebatches(var_modulebatchids);
            end if;
        end if;

        if (var_moduletype_live = var_moduletype) then
            call public.insert_to_deleted_table('live_module_configuration', var_whereconditionforlivemodule_id);
            delete from public.live_module_configuration
                where live_module_id = par_moduleid;
        end if;
        call public.insert_to_deleted_table('learner_module_summary', var_whereconditionformodule_id);
        delete from public.learner_module_summary
            where module_id = par_moduleid;
       
        exception
            when others then
                
                raise;
    end;
end;
$procedure$
;