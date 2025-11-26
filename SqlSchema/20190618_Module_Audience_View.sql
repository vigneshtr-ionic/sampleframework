
/****** Object:  View [dbo].[Module_Audience_View]    Script Date: 18-06-2019 15:20:18 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO




CREATE OR ALTER   VIEW [dbo].[Module_Audience_View]
AS

Select ma.Module_Id,ma.User_Id,mb.batch_id,ma.Audience_Metadata,CAST(JSON_VALUE(ma.Audience_metadata,'$.participantMode') as int) as Batch_user_status, 
CASE When (ISJSON (ma.participation_log) > 0 AND JSON_VALUE(ma.Participation_log,'$.attendance') = 0) 
then 'present' else 'absent' end as Attendance_status,ma.participation_log,
ma.Published_On as enrolledOn from Module_Audiences ma 
left join Module_Batches mb on CAST(JSON_VALUE(ma.Audience_metadata,'$.batchId') as int) = mb.batch_id 

GO
