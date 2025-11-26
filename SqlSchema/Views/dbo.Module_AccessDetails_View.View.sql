CREATE OR ALTER VIEW [dbo].[Module_AccessDetails_View] 
AS

select
Module_Audiences.Module_Id,
Module_Audiences.User_Id,
MIN(Start_Time) as Started_On,
MAX(Start_Time) as Latest_Activity_On
from Module_Audiences
inner join Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_Id
group by Module_Audiences.Module_Id,Module_Audiences.User_Id

GO


