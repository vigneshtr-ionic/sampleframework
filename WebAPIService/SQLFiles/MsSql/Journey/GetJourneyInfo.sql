with cteJourneyIds AS(
SELECT Value as Id FROM OPENJSON(@jsonIds) 
)
select LJ.Journey_Id AS journeyId , LJ.Journey_Name AS journeyName , IIF(LJ.Allow_Self_Enrollment = 0 ,1,2) AS enrollmentType   From Learner_Journeys LJ
JOIN cteJourneyIds tbl on tbl.Id = LJ.Journey_Id
ORDER BY LJ.Journey_Id
