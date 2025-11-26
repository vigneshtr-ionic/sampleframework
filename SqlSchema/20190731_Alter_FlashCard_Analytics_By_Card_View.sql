/****** Object:  View [dbo].[FlashCard_Analytics_By_Card_View]    Script Date: 31-07-2019 16:09:08 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



ALTER VIEW [dbo].[FlashCard_Analytics_By_Card_View] AS      

SELECT  fp.Card_Number,
		fp.Card_Type,
		SUM(IIF(ISNULL(la.Time_Spent, 0) = 0, 0, 1)) Viewed_By_Count,
		SUM(ISNULL(la.Time_Spent, 0)) / IIF(SUM(IIF(la.Time_Spent = 0, 0, 1)) = 0, 1, SUM(IIF(la.Time_Spent = 0, 0, 1))) Avg_Time_Spent,
		CASE 
		WHEN fp.Card_Type = 'Question Card' THEN
			SUM(IIF(JSON_VALUE(qr.User_Response_MetaData, '$.isCorrect') = 'true', 1, 0))
		ELSE 
			null
		END as Correct_Answer_Count,
		fp.FlashCard_Activity_Id Activity_Id,
		fp.Attempts
FROM 
(
	SELECT  (ROW_NUMBER() OVER (PARTITION BY FlashCard_Activity_Id ORDER BY Page_Sequence)) Card_Number,
		FlashCard_Activity_Id,
		CASE
		WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, '$.isQuizTemplate') = 'true' THEN
			'Question Card'
		ELSE 
			'Flash Card'
		END as Card_Type,
		CASE
		WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, '$.isQuizTemplate') = 'true' THEN
			ISNULL(JSON_VALUE(Page_MetaData, '$.questionConfig.reattemptCount'), 0) + 1
		ELSE
			null
		END as Attempts,
		Page_MetaData
	FROM FlashCard_Activity_Pages
) fp
LEFT JOIN (
	SELECT	[KEY] + 1 Card_Number, 
			MAX(CAST(ISNULL(Value, 0) AS bigint)) Time_Spent,
			a.Activity_Id,
			la.User_Id
	FROM Learner_Activity_Analytics la
	INNER JOIN Activities a on a.Activity_Id = la.Activity_Id
	CROSS APPLY
	OPENJSON(Meta_Data, '$')
	WHERE ISJSON(Meta_Data) = 1
	and a.Activity_Type_Id = 12
	GROUP BY [KEY], a.Activity_Id, la.User_Id
) la on la.Card_Number = fp.Card_Number and la.Activity_ID = fp.FlashCard_Activity_Id 
LEFT JOIN Question_Collection qc 
	on	qc.Question_Context_Id = la.Activity_ID 
	and qc.Question_Context_Type = 3
	and JSON_VALUE(IIF(fp.Page_MetaData <> '', fp.Page_MetaData, null), '$.questionId') = qc.Question_Id
LEFT JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id and qr.User_Id = la.User_Id
GROUP BY fp.FlashCard_Activity_Id, fp.Card_Number, fp.Card_Type, fp.Attempts


GO


