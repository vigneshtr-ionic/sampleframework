Declare @isAlreadyExists bit = 0
Drop TABLE IF EXISTS #tblActivityIds
CREATE TABLE #tblActivityIds
(
activityId INT
)	
declare @moduleId INT = (select Module_Id from Module_Activities_Mapping where Activity_ID = @eventEntityId)

insert into #tblActivityIds                           
SELECT Activity_ID
FROM Module_Activities_Mapping
WHERE 
    Module_Id = @moduleId AND 
    JSON_VALUE(Mapping_Meta_Data, '$.groupId') = 
        (
        SELECT JSON_VALUE(Mapping_Meta_Data, '$.groupId')
        FROM Module_Activities_Mapping
        WHERE Activity_ID = @eventEntityId
        )
    AND Activity_ID <> @eventEntityId
                                    
IF EXISTS( Select * From #tblActivityIds)
BEGIN
    IF EXISTS( Select * from Leaderboard_Log  where 
	    Exists(Select activityId from #tblActivityIds where activityId = Event_Entity_Id)
	    AND User_Id = @userId AND Event_Identifier = @eventIdentifier 	                                    
	    )
	        BEGIN 
	            SET @isAlreadyExists = 1
	        END
END
Select @isAlreadyExists