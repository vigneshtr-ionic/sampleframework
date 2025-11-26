/****** Object:  View [dbo].[Assignment_Scores_View]    Script Date: 03/06/19 1:09:07 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[Assignment_Scores_View] as
  WITH cteAssignmentMetaData AS
(
	SELECT DISTINCT Assignment_Id,
	Total_Score as Total_Score,
	allowGrading as allowGrading
	FROM Assignments as ass
	CROSS APPLY OPENJSON(Grading_Settings, '$' ) 
	WITH (allowGrading nvarchar(30) '$.allowGrading' )
	CROSS APPLY OPENJSON(Grading_Settings, '$.grades')
	WITH (Total_Score int '$.maxPoint')
	inner join Module_Activities_Mapping as mam on mam.Activity_ID=ass.Assignment_Id
	inner join Modules as m on mam.Module_ID=m.Module_ID
	and m.Module_State>1
	WHERE Grading_Settings!='' 
),
cteParticipantResponses AS 
(
  SELECT 
  asp.Assignment_Id,
  asp.Participant_User_Id,
  MAX(asp.Participant_Status) as Participant_Status,
  SUM(UserScore) as User_Score
  FROM Assignment_Participants as asp
  left outer join Question_User_Responses as qsr on qsr.User_Id=asp.Participant_User_Id
  left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
  CROSS APPLY OPENJSON(qsr.User_Response_MetaData, '$') 
  WITH (
  UserScore int '$.grade'
  )
  WHERE qsr.User_Response_MetaData != ''
  group by asp.Assignment_Id,asp.Participant_User_Id
  UNION
  SELECT DISTINCT
  asp.Assignment_Id,
  asp.Participant_User_Id,
  asp.Participant_Status as Participant_Status,
  NULL as User_Score
  FROM Assignment_Participants as asp
  left outer join Question_User_Responses as qsr on qsr.User_Id=asp.Participant_User_Id
  left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
  WHERE qsr.User_Response_MetaData = ''
)

SELECT
Activity_Id,
User_Id,
Total_Score,
User_Score,
'Pass' as Result,
CASE WHEN Interim.Participant_Status is null THEN 0
	ELSE
		CASE WHEN Interim.Participant_Status=1 THEN 1 
		ELSE
			CASE WHEN Interim.Participant_Status=2 AND Interim.User_Score is not null THEN 4
			ELSE
				3
			 END
	END
 END AS Participant_Status
FROM
  (SELECT
  amd.Assignment_Id as Activity_Id,
  ma.User_Id as User_Id,
  amd.Total_Score as Total_Score,
  amd.allowGrading as isGradingAllowed,
  pr.User_Score as User_Score,
  pr.Participant_Status
  FROM Module_Audiences as ma inner join Module_Activities_Mapping as mam on mam.Module_ID=ma.Module_ID
  inner join cteAssignmentMetaData as amd
  on amd.Assignment_Id=mam.Activity_ID
  
  left outer join cteParticipantResponses as pr on pr.Assignment_Id=mam.Activity_ID AND pr.Participant_User_Id=ma.User_Id
 ) AS Interim
GO


