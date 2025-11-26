-- Drop the temporary table if it exists
DROP TABLE IF EXISTS #journeyIdList;

-- Create a temporary table to hold journey IDs
CREATE TABLE #journeyIdList (journey_Id INT);

-- Insert journey IDs into the temporary table from a JSON array
INSERT INTO #journeyIdList
SELECT value 
FROM OPENJSON(@journeyIdList);

-- Select journey details along with module details in JSON format
SELECT 
    lj.journey_Id AS journeyId,
    (
        SELECT 
            m.Module_Type AS moduleType,
            m.Module_LessonId AS lessonId,
            m.Module_Image_URL AS moduleImageUrl
        FROM Modules m
        JOIN Journey_Mandatory_Learning jml ON lj.journey_Id = jml.journey_Id
        WHERE 
            m.Module_Id = jml.Learning_Item_Id 
            AND jml.Learning_Item_Type = 1 
            AND lj.journey_Id = jml.journey_Id
        FOR JSON PATH
    ) AS moduleDetails
FROM Learner_Journeys lj
JOIN #journeyIdList jil ON jil.journey_Id = lj.journey_Id;
