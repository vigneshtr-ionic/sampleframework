/****** Object:  View [dbo].[Classroom_Module_Users]    Script Date: 11-10-2019 12:54:38 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER VIEW [dbo].[Classroom_Module_Users]
AS

Select ma.Module_Id,

ma.User_Id,

mb.batch_id,

CASE When ISJSON (ma.Audience_metadata) > 0 

Then CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.participantMode') as int) else 0 end as Batch_user_status, 

CASE When (ISJSON (ma.participation_log) > 0 AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.attendance') = 0) 

then 'present' else 'absent' end as Attendance_status,

ma.Published_On as enrolledOn,

CASE WHEN 
ISJSON (MODULE.Module_Metadata) > 0 AND JSON_VALUE(ISNULL(NULLIF(MODULE.Module_Metadata,''),'{}'),'$.surveyId') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(MODULE.Module_Metadata,''),'{}'),'$.surveyId') != ''
THEN
1 ELSE 0 END AS isSurveyAvailable,

CASE WHEN 
ISJSON (ma.Audience_metadata) > 0  AND JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.webhookResponse') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.webhookResponse') != ''
THEN
1 ELSE 0 END AS isSurveyAttended,

mb.Batch_Status as batchStatus

from Module_Audiences ma 

left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.batchId') as int) = mb.batch_id 

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID

WHERE MODULE.Module_Type = 4



GO


