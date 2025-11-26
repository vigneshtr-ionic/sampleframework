DROP TABLE IF EXISTS #tmpPublishedDate

CREATE TABLE #tmpPublishedDate
(
	journeyId int,
	publishedDate datetime
)

INSERT INTO #tmpPublishedDate
SELECT Journey_Id as journeyId, MIN(Launched_Date) as publishedDate FROM Journey_Users
GROUP BY Journey_Id ORDER BY Journey_Id

UPDATE LJ
	SET LJ.Journey_MetaData = IIF(LJ.Journey_MetaData is NULL or LJ.Journey_MetaData = '',
	'',
	JSON_MODIFY(JSON_MODIFY(LJ.Journey_MetaData, '$.isPublished', CAST(1 as bit)), '$.publishedOn', CONVERT(VARCHAR(25),a.publishedDate, 127)))
	FROM #tmpPublishedDate a
	JOIN Learner_Journeys LJ ON a.journeyId = LJ.Journey_Id
WHERE LJ.Journey_Type = 1 AND JSON_VALUE(LJ.Journey_MetaData, '$.isPublished') = 'false' AND
JSON_VALUE(LJ.Journey_MetaData, '$.publishedOn') IS NULL
GO