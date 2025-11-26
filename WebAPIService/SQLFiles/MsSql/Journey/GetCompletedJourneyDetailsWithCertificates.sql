SELECT DISTINCT
    ju.journey_Id AS journeyId,
    lj.Journey_Name AS journeyName, 
    lj.Journey_MetaData AS journeyMeta,
    jus.Completed_On AS completedOn
FROM 
    Journey_Users ju 
JOIN 
    Learner_Journeys lj ON ju.Journey_Id = lj.Journey_Id 
JOIN 
    Journey_User_Summary jus ON jus.Journey_Id = ju.Journey_Id AND ju.user_Id = jus.user_Id
WHERE 
    ju.user_Id = @userId
    AND jus.Is_Complete = 1 
    AND lj.journey_MetaData IS NOT NULL
    AND JSON_VALUE(lj.journey_MetaData, '$.isCertificateAvailable') = 'true';