Update Modules set Module_Est_Time = ISNULL(((
select sum(estimatedDuration) from
(
	select max(a.estimated_Duration) as estimatedDuration from Module_Activities_Mapping mam
	JOIN Activities a on mam.Activity_ID = a.Activity_ID
	WHERE mam.Module_ID = @moduleId AND (Mapping_meta_data IS NOT NULL 
    AND Mapping_meta_data <> ''
    AND ISJSON(Mapping_meta_data) = 1) group by JSON_VALUE(Mapping_meta_data,'$.groupId')	
)a
) / 60),0),Updated_On = GETUTCDATE() WHERE Module_ID = @moduleId and Module_Type = 1