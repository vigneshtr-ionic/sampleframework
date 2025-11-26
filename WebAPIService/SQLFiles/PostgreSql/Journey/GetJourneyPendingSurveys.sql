SELECT 
    Journey_Users.Journey_Id AS journeyId,
    Journey_Name AS journeyName,	
    Journey_MetaData::jsonb ->> 'surveyId'
	FROM 
    Journey_Users
INNER JOIN 
    Learner_Journeys ON Journey_Users.Journey_Id = Learner_Journeys.Journey_Id
WHERE 
    User_Id = @userId 
    AND Journey_Type = @journeyType
    AND ((Journey_MetaData::jsonb ->> 'surveyId' IS NOT NULL) 
    AND Journey_MetaData::jsonb ->> 'surveyId' <> '')
	AND (
		(Journey_MetaData::jsonb ->> 'isSurveyDisabled' IS NULL) 
        OR (Journey_MetaData::jsonb ->> 'isSurveyDisabled')::boolean = false
	)	
	AND (
		(Journey_User_Meta::jsonb ->> 'webhookResponse' IS NULL) 
        OR Journey_User_Meta::jsonb ->> 'webhookResponse' = ''
	)
