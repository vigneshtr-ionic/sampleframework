CREATE OR REPLACE FUNCTION public.get_module_details(par_moduleid integer, INOUT p_refcur refcursor, INOUT p_refcur_2 refcursor, INOUT p_refcur_3 refcursor, INOUT p_refcur_4 refcursor, INOUT p_refcur_5 refcursor, INOUT p_refcur_6 refcursor, INOUT p_refcur_7 refcursor, INOUT p_refcur_8 refcursor, INOUT p_refcur_9 refcursor, INOUT p_refcur_10 refcursor, INOUT p_refcur_11 refcursor, INOUT p_refcur_12 refcursor, INOUT p_refcur_13 refcursor)
 RETURNS record
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_moduleState_DRAFT INTEGER DEFAULT 1;
    var_moduleType_LIVE INTEGER DEFAULT 2;
    var_moduleType_CLASSROOM INTEGER DEFAULT 4;
    var_ContextType_MODULE_ATTACHMENT INTEGER DEFAULT 8;
    var_ContextType_BATCH_ATTACHMENT INTEGER DEFAULT 7;
    var_ActivityType_DIGITALWHITEBOARD INTEGER DEFAULT 1;
    var_ActivityType_ASSIGNMENT INTEGER DEFAULT 2;
    var_ActivityType_QUIZ INTEGER DEFAULT 3;
    var_ActivityType_VIDEO INTEGER DEFAULT 8;
    var_ActivityType_INTERACTIVE INTEGER DEFAULT 9;
    var_ActivityType_FLASHCARD INTEGER DEFAULT 12;
    var_BuzzContextType_BUZZ INTEGER DEFAULT 2;
    var_BuzzContextType_BUZZ_COMMENT_ATTACHMENT INTEGER DEFAULT 5;
    var_moduleReopened boolean DEFAULT false;
    var_moduleType INTEGER;
    var_moduleState INTEGER;
BEGIN
    /* ModuleState */
    /* ModuleType */
    /* ContextType */
    /* ActivityType */
    /* Buzz */
	  DROP TABLE IF EXISTS t$tempactivitydetails;
    
    DROP TABLE IF EXISTS t$tempbuzzpostdetails;
   
    CREATE TEMPORARY TABLE t$tempactivitydetails
    (activity_id INTEGER,
        activity_type INTEGER);
    CREATE TEMPORARY TABLE t$tempbuzzpostdetails
    (buzzpost_id INTEGER);
   
    SELECT  Module_Type ,
    		    Module_State ,
    		 CASE WHEN Module_Metadata is json THEN (Module_Metadata->>'isReopened')::boolean
    								  ELSE false  END
									  into  var_moduleType,var_moduleState, var_moduleReopened
    	FROM Modules WHERE Module_ID  = par_moduleid;
    
    IF (var_moduleState <> var_moduleState_DRAFT OR var_moduleReopened = true OR var_moduleType IN (var_moduleType_LIVE, var_moduleType_CLASSROOM)) THEN
        OPEN p_refcur FOR
        SELECT
            CASE
                WHEN EXISTS (SELECT
                    module_id
                    FROM public.module_batches
                    WHERE module_id = par_moduleId) THEN 1
                ELSE 0
            END AS hasmodulebatches;
        OPEN p_refcur_2 FOR
        SELECT
            orginal_file_url AS url
            FROM public.file_attachments
            WHERE attachment_context_type = var_ContextType_MODULE_ATTACHMENT AND attachment_context_id = par_moduleId AND orginal_file_url IS NOT NULL AND LOWER(orginal_file_url) <> LOWER('')
        UNION
        SELECT
            orginal_file_url AS url
            FROM public.file_attachments
            INNER JOIN public.module_batches
                ON file_attachments.attachment_context_id = module_batches.batch_id AND module_id = par_moduleId
            WHERE attachment_context_type = var_ContextType_BATCH_ATTACHMENT AND orginal_file_url IS NOT NULL AND LOWER(orginal_file_url) <> LOWER('');
        OPEN p_refcur_3 FOR
        SELECT
            module_sessionrecord_id AS sessionrecordid
            FROM public.batch_sessions
            WHERE batch_sessions.module_id = par_moduleId;
        OPEN p_refcur_4 FOR
        SELECT
            user_id AS userid
            FROM public.module_audiences
            WHERE module_id = par_moduleId;
    END IF;
    INSERT INTO t$tempactivitydetails
    SELECT
        activities.activity_id, activities.activity_type_id
        FROM public.activities
        INNER JOIN public.module_activities_mapping
            ON activities.activity_id = module_activities_mapping.activity_id AND module_activities_mapping.module_id = par_moduleId;
    OPEN p_refcur_5 FOR
    SELECT
        original_file_url AS documenturl
        FROM public.document_activity_details AS documentactivitydetails
        INNER JOIN t$tempactivitydetails
            ON t$tempactivitydetails.activity_id = documentactivitydetails.activity_id AND t$tempactivitydetails.activity_type IN (var_ActivityType_VIDEO, var_ActivityType_DIGITALWHITEBOARD, var_ActivityType_FLASHCARD)
        WHERE original_file_url IS NOT NULL AND LOWER(original_file_url) <> LOWER('');
    OPEN p_refcur_6 FOR
    SELECT
        page_url AS pageurl
        FROM public.document_activity_pages AS documentactivitypages
        INNER JOIN t$tempactivitydetails
            ON t$tempactivitydetails.activity_id = documentactivitypages.activity_id AND t$tempactivitydetails.activity_type IN (var_ActivityType_VIDEO, var_ActivityType_DIGITALWHITEBOARD, var_ActivityType_FLASHCARD)
        WHERE page_url IS NOT NULL AND LOWER(page_url) <> LOWER('');
    OPEN p_refcur_7 FOR
    SELECT
        flashcardpageitems.item_media_resource AS itemmediaresource
        FROM public.flashcard_page_items AS flashcardpageitems
        INNER JOIN t$tempactivitydetails
            ON t$tempactivitydetails.activity_id = flashcardpageitems.flashcard_activity_id
        WHERE item_media_resource IS NOT NULL AND LOWER(item_media_resource) <> LOWER('');
    INSERT INTO t$tempbuzzpostdetails
    SELECT
        buzzpost_id
        FROM public.buzzposts
        WHERE buzz_context_id = par_moduleId AND buzzpost_share_type = 7;
    OPEN p_refcur_8 FOR
    SELECT
        buzzpost_id AS buzzpostids
        FROM t$tempbuzzpostdetails;
    OPEN p_refcur_9 FOR
    SELECT
        comment_id AS buzzpostcommentids
        FROM t$tempbuzzpostdetails
        INNER JOIN public.buzzpost_comments
            ON t$tempbuzzpostdetails.buzzpost_id = buzzpost_comments.buzzpost_id;
    OPEN p_refcur_10 FOR
    SELECT
        buzzpostattachments.orginal_file_url AS buzzpostfileurl
        FROM public.buzzpost_attachments AS buzzpostattachments
        INNER JOIN t$tempbuzzpostdetails
            ON t$tempbuzzpostdetails.buzzpost_id = buzzpostattachments.buzzpost_id
        WHERE orginal_file_url IS NOT NULL AND LOWER(orginal_file_url) <> LOWER('');
    OPEN p_refcur_11 FOR
    SELECT
        buzzpostattachmentpages.page_url AS buzzpostpageurl
        FROM public.buzzpost_attachment_pages AS buzzpostattachmentpages
        INNER JOIN t$tempbuzzpostdetails
            ON t$tempbuzzpostdetails.buzzpost_id = buzzpostattachmentpages.buzzpost_id
        WHERE page_url IS NOT NULL AND LOWER(page_url) <> LOWER('');
    OPEN p_refcur_12 FOR
    SELECT
        fileattachments.orginal_file_url AS buzzpostattachfileurl, fileattachments.attachment_metadata AS attachmentmetadata
        FROM public.file_attachments AS fileattachments
        INNER JOIN t$tempbuzzpostdetails
            ON t$tempbuzzpostdetails.buzzpost_id = fileattachments.attachment_context_id
        WHERE fileattachments.attachment_context_type IN (var_BuzzContextType_BUZZ, var_BuzzContextType_BUZZ_COMMENT_ATTACHMENT);
    OPEN p_refcur_13 FOR
    SELECT
        activity_id AS activityid
        FROM t$tempactivitydetails
        WHERE activity_type = var_ActivityType_ASSIGNMENT;
    
    
  
END;
$function$
;