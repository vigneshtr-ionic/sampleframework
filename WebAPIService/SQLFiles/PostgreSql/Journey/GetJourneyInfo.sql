-- Use WITH clause to define JSON
WITH json_data AS (
		SELECT jsonb_array_elements_text(@jsonIds::jsonb)::INT AS Id
)

-- Fetch data with pagination
SELECT 
    LJ.Journey_Id AS journeyId, 
    LJ.Journey_Name AS journeyName, 
    CASE WHEN LJ.Allow_Self_Enrollment = FALSE THEN 1 ELSE 2 END AS enrollmentType  
FROM Learner_Journeys LJ
JOIN json_data tbl ON tbl.Id = LJ.Journey_Id
ORDER BY LJ.Journey_Id
