SELECT 
    Journey_Users.Journey_Id AS journeyId,
    Journey_Name AS journeyName,
    JSON_Value(Journey_MetaData, '$.surveyId') AS surveyId
FROM 
    Journey_Users
INNER JOIN 
    Learner_Journeys ON Journey_Users.Journey_Id = Learner_Journeys.Journey_Id
WHERE 
    User_Id = @userId 
    AND Journey_Type = @journeyType 
    AND (Journey_MetaData IS NOT NULL AND Journey_MetaData <> ''
    AND JSON_Value(Journey_MetaData, '$.surveyId') IS NOT NULL 
    AND JSON_Value(Journey_MetaData, '$.surveyId') <> '')
    AND (Journey_MetaData IS NOT NULL AND Journey_MetaData <> ''
    AND (JSON_Value(Journey_MetaData, '$.isSurveyDisabled') IS NULL OR JSON_Value(Journey_MetaData, '$.isSurveyDisabled') = CAST (0 AS BIT))
    AND (JSON_Value(Journey_User_Meta, '$.webhookResponse') IS NULL OR JSON_Value(Journey_User_Meta, '$.webhookResponse') = ''))
