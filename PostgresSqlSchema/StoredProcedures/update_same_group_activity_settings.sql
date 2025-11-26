CREATE OR REPLACE PROCEDURE public.update_same_group_activity_settings(IN par_groupid character varying, IN par_ismandatory boolean, IN par_estimatedduration integer, IN par_activitytype integer, IN par_isdownloadable boolean, IN par_activitymeta text DEFAULT NULL::text, IN par_isrevealed boolean DEFAULT false)
 LANGUAGE plpgsql
AS $procedure$
declare 
	var_question_count integer ; 
begin
	
    /* assignment activity settings not included here, since the language option is not done yet -- */
	 select (par_activitymeta::json)->>'questionCount' into var_question_count where  par_activitymeta is not null and par_activitymeta is json;

	raise notice 'par_activitytype %', par_activitytype;
    
    update activities set is_mandatory = par_ismandatory, updated_on = getutcdate() where activity_id in
       (select activity_id from module_activities_mapping where 
	   (mapping_meta_data->>'groupId') = par_groupid
	   );
    
    /* estimated duration should not be updated for video/youtube/interactive activity */
    if (par_activitytype != 8 and par_activitytype != 11 and par_activitytype != 9) then
	
        update activities set  estimated_duration = par_estimatedduration, updated_on = getutcdate() where activity_id in
           (select activity_id from module_activities_mapping where (mapping_meta_data->>'groupId')  =par_groupid);
       
    end if;

    if (par_activitytype = 1 or par_activitytype = 8 or par_activitytype = 9) then
       raise notice 'par_groupid %', par_groupid;
        update activities set is_downloadable = par_isdownloadable where activity_id in
           (select activity_id from module_activities_mapping where (mapping_meta_data->>'groupId')  =par_groupid);
       
        update document_activity_details set is_downloadable = par_isdownloadable,updated_on = getutcdate()
        	 where activity_id in (select activity_id from module_activities_mapping where (mapping_meta_data->>'groupId')  =par_groupid);
       
    end if;

    if (par_activitytype = 3) then
        
        update activities set activity_meta_information = par_activitymeta::json, updated_on = getutcdate() where activity_id in
           (select activity_id from module_activities_mapping where (mapping_meta_data->>'groupId')  =par_groupid);
        
        update quizzes set is_revealed = par_isrevealed,quiz_metadata = par_activitymeta,questions_count = 
			var_questions_count, updated_on = getutcdate()
        	 where quiz_id in (select activity_id from module_activities_mapping where (mapping_meta_data->>'groupId')  =par_groupid);
        
    end if;
end;
$procedure$
;