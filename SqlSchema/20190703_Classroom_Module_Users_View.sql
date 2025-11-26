/****** Object:  View [dbo].[Classroom_Module_Users]    Script Date: 03-07-2019 15:59:24 ******/
DROP VIEW IF EXISTS [dbo].[Module_Audience_View]

DROP VIEW  IF EXISTS [dbo].[Classroom_Module_Users]
GO

/****** Object:  View [dbo].[Classroom_Module_Users]    Script Date: 03-07-2019 15:59:24 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE     VIEW [dbo].[Classroom_Module_Users]
AS

Select ma.Module_Id,

ma.User_Id,

mb.batch_id,

CASE When ISJSON (ma.Audience_metadata) > 0 

Then CAST(JSON_VALUE(ma.Audience_metadata,'$.participantMode') as int) else 0 end as Batch_user_status, 

CASE When (ISJSON (ma.participation_log) > 0 AND JSON_VALUE(ma.Participation_log,'$.attendance') = 0) 

then 'present' else 'absent' end as Attendance_status,

ma.Published_On as enrolledOn 

from Module_Audiences ma 

left join Module_Batches mb on CAST(JSON_VALUE(ma.Audience_metadata,'$.batchId') as int) = mb.batch_id 

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID

WHERE MODULE.Module_Type = 4

GO


