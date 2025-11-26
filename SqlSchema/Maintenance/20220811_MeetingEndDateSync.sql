
DECLARE @moduleId VARCHAR(50)  
DECLARE @meta VARCHAR(max)  
DECLARE MeetingEndTimeCursor CURSOR FOR 
select Module_ID,Module_Metadata from Modules where Module_Metadata is not null and Module_Metadata<>'' and ISJSON(Module_Metadata)>0 and JSON_VALUE(Module_Metadata,'$.sessionPresenterEndTime') is not null

OPEN MeetingEndTimeCursor  
FETCH NEXT FROM MeetingEndTimeCursor INTO @moduleId,@meta
WHILE @@FETCH_STATUS = 0  
BEGIN  
     if(JSON_VALUE(@meta,'$.sessionPresenterEndTime') <= JSON_VALUE(@meta,'$.meetingEndTime'))
		begin
			update Modules
			set Module_Metadata = JSON_MODIFY(@meta,'$.sessionPresenterEndTime',NULL )
			where Module_ID = @moduleId
		end
	 else
	   begin
		update Modules
		set Module_Metadata = JSON_MODIFY( JSON_MODIFY(@meta,'$.meetingEndTime',JSON_VALUE(@meta,'$.sessionPresenterEndTime')),'$.sessionPresenterEndTime',NULL ) where Module_ID = @moduleId
	   end
	
FETCH NEXT FROM MeetingEndTimeCursor INTO @moduleId,@meta
END 

CLOSE MeetingEndTimeCursor  
DEALLOCATE MeetingEndTimeCursor
go





