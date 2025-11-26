update Learner_Journeys
set
Journey_MetaData = JSON_MODIFY(Journey_MetaData, '$.assignmentType', 2)
Where Learner_Journeys.Journey_Type = 2 and Journey_MetaData is not null 
GO