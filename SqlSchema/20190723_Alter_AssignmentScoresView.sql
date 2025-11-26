/****** Object:  View [dbo].[Assignment_Scores_View]    Script Date: 23-07-2019 12:29:27 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER  VIEW [dbo].[Assignment_Scores_View] as

WITH cteAssignmentMetaData AS
(
	SELECT Assignment_Id,
	SUM(Total_Score) as Total_Score,
	MAX(cast(cast(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) as INT)) as allowGrading
	FROM Assignments as ass
	CROSS APPLY OPENJSON(Grading_Settings, '$.grades')
	WITH (Total_Score int '$.maxPoint')
	WHERE Grading_Settings!='' 
	group by Assignment_Id
),
cteParticipantResponses AS 
(
  SELECT 
  asp.Assignment_Id,
  asp.Participant_User_Id,
  MAX(asp.Participant_Status) as Participant_Status,
  SUM(UserScore) as User_Score,
  MAX(Comment) as Comment
  FROM Assignment_Participants as asp
  left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
  inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id
  CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'{"grade":null,"comment":null}'), '$') 
  WITH (
  UserScore decimal(18,2) '$.grade',
  Comment nvarchar(max) '$.comment'
  )
  group by asp.Assignment_Id,asp.Participant_User_Id
)

SELECT
amd.Assignment_Id as Activity_Id,
pr.Participant_User_Id as User_Id,
amd.Total_Score as Total_Score,
pr.User_Score as User_Score,
pr.Comment as Comment,
CASE WHEN pr.Participant_Status is null THEN 0
	ELSE
		CASE WHEN pr.Participant_Status = 1 THEN 1 
		ELSE
			CASE WHEN pr.Participant_Status = 2 AND allowGrading = 1
			THEN 
				case when pr.User_Score is not null then 4 else 3 end
			ELSE
				case when pr.Comment  is not null then 6 else 5 end
			 END
	END
 END AS Participant_Status

FROM cteAssignmentMetaData as amd
inner join cteParticipantResponses as pr on pr.Assignment_Id=amd.Assignment_Id 
GO


