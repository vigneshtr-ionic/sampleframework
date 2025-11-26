SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE or alter  procedure UpdateCompletionPercentForLiveModules  
@newPercent int ,
@oldPercent int        
as                    
create Table #TobeUpdatedUsers(        
 userId int,        
 moduleId int,
 eventIdentifier varchar(100)
)        
if(@newPercent < @oldPercent)        
begin        
 Insert into #TobeUpdatedUsers        
 select MA.User_Id,MA.Module_ID,
 case when Convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.sessionDuration')) > 0 AND Convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.replayAttendedDuration')) > 0 
	then 'onAttendLiveClassAndWatchRecordingReplay'
	when Convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.replayAttendedDuration')) > 0  then 'onWatchRecordingReplay'
	else 'onAttendLiveClass'end as eventIdentifier 
	from Module_Audiences MA inner join Modules M on M.Module_ID = MA.Module_ID and M.Module_Type = 2 and MA.Completion_Percentage >= @newPercent and MA.Completion_Percentage < @oldPercent and MA.Audience_Metadata <>'' and ISJSON(MA.Audience_Metadata)>0      
        
  UPDATE MA    
  set MA.Completion_Percentage=100 ,        
  MA.Is_Complete = 1,        
  MA.Completed_On=GETDATE(),        
  MA.Updated_On = GETDATE()    
  FROM Module_Audiences MA    
  inner join #TobeUpdatedUsers u on u.userId = MA.User_Id and u.moduleId = MA.Module_ID  
  
end        
else        
 begin               
  create Table #TobeRecomputed(        
   userId int,        
   moduleId int,        
   completionPercentage decimal
  )        
  Insert into #TobeRecomputed        
  select MA.User_Id,MA.Module_ID,
  case when convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.sessionDuration')) > 0
  then
  ((convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.sessionAttendedDuration'))+convert(decimal,ISNULL(JSON_VALUE(MA.Audience_Metadata,'$.replayAttendedDuration'),0)))/Convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.sessionDuration')))*100
  else MA.Completion_Percentage 
  end as newPercentage  from Module_Audiences MA inner join Modules M on M.Module_ID = MA.Module_ID and M.Module_Type = 2 and MA.Completion_Percentage > @newPercent  and MA.Audience_Metadata <>'' and ISJSON(MA.Audience_Metadata) > 0 

  update MA        
  set MA.Completion_Percentage= u.completionPercentage,        
   MA.Is_Complete = 0,        
   MA.Completed_On=null,        
   MA.Updated_On = GETDATE()        
  FROM Module_Audiences MA    
  inner join #TobeRecomputed u on u.userId = MA.User_Id and u.moduleId = MA.Module_ID  and u.completionPercentage < @newPercent  
    
  DELETE fLog FROM Leaderboard_Log  fLog      
  inner join #TobeRecomputed u on u.userId = fLog.User_Id and u.moduleId = fLog.Event_Entity_Id  and u.completionPercentage < @newPercent   
  where Event_Identifier = 'onAttendLiveClass' or Event_Identifier = 'onAttendLiveClassAndWatchRecordingReplay' or Event_Identifier = 'onWatchRecordingReplay' 
                
 end        
select * from #TobeUpdatedUsers  
go