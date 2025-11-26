update Learner_Journeys
set
Journey_MetaData = IIF(
		Journey_MetaData is null OR Journey_MetaData = '',
		JSON_QUERY('{ "isPublished": true ,"includeClientModules":false,"publishedOn": "'+CONVERT(VARCHAR(25), t.Launched_Date, 127)+'"}'),

        JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(Journey_MetaData, '$.isPublished', cast(1 as bit)), '$.includeClientModules', cast(0 as bit)),'$.publishedOn' , CONVERT(VARCHAR(25), t.Launched_Date, 127))
	)
FROM Learner_Journeys
CROSS APPLY
(
SELECT  TOP 1 *
FROM    Journey_Users
WHERE   Journey_Users.Journey_Id = Learner_Journeys.Journey_Id
) t
Where Learner_Journeys.Journey_Type = 2

GO
