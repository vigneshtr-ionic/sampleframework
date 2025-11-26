/****** Object:  View [dbo].[FlashCard_Analytics_By_User_Card_View]    Script Date: 24-07-2019 16:23:30 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER VIEW [dbo].[FlashCard_Analytics_By_User_Card_View] AS      

SELECT	la.S_No + 1 Card_Number,
		CONCAT(u.First_Name, ' ', u.Last_Name) User_Full_Name,
		la.Time_Spent,
		u.User_Id,
		la.Activity_Id,
		JSON_VALUE(qr.User_Response_MetaData, '$.score') Score,
		ISNULL(JSON_VALUE(qr.User_Response_MetaData, '$.pastAttemptsCount'), 0) + 1 Attempts,
		CASE
		WHEN ISJSON(fp.Page_MetaData) = 1  AND JSON_VALUE(fp.Page_MetaData, '$.isQuizTemplate') = 'true' THEN
			'Question Card'
		ELSE 
			'Flash Card'
		END Card_Type
FROM (
	SELECT (ROW_NUMBER() OVER (PARTITION BY FlashCard_Activity_Id ORDER BY Page_Sequence)) - 1 S_No, *
	FROM FlashCard_Activity_Pages
) fp
INNER JOIN (
	SELECT	[KEY] S_No, 
		MAX(CAST(ISNULL(Value, 0) AS DECIMAL)) Time_Spent,
		a.Activity_Id,
		la.User_Id
	FROM Learner_Activity_Analytics la
	INNER JOIN Activities a on a.Activity_Id = la.Activity_Id
	CROSS APPLY
	OPENJSON(Meta_Data, '$')
	WHERE ISJSON(Meta_Data) = 1
	and a.Activity_Type_Id = 12
	GROUP BY [KEY], a.Activity_Id, la.User_Id
) la on fp.FlashCard_Activity_Id = la.Activity_Id and fp.S_No = la.S_No
INNER JOIN Users u on u.User_Id = la.User_Id
LEFT JOIN Question_Collection qc 
	on	qc.Question_Context_Id = la.Activity_ID 
	and qc.Question_Context_Type = 3
	and JSON_VALUE(IIF(fp.Page_MetaData <> '', fp.Page_MetaData, null), '$.questionId') = qc.Question_Id
LEFT JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id and qr.User_Id = u.User_Id


GO


