DECLARE @LEARNING_ITEM_TYPE__MODULE NVARCHAR(20) = 1;
DECLARE @LEARNING_ITEM_TYPE__ARTIFACT NVARCHAR(20) = 2
-- Create temporary table
CREATE TABLE #tblLearningItems (
    Id NVARCHAR(MAX),
    LearningItemType NVARCHAR(MAX)
);

-- Insert data into temporary table from JSON
INSERT INTO #tblLearningItems
SELECT 
    Id, 
    LearningItemType 
FROM 
    OPENJSON(@learningItems) 
    WITH (
        Id NVARCHAR(MAX) '$.id',
        LearningItemType NVARCHAR(MAX) '$.learningItemType'
    );

-- Select data from temporary table by joining with Module_Audiences and Artifact_Audiences
SELECT 
    Id,
    LearningItemType
FROM 
    #tblLearningItems tbl
    INNER JOIN Module_Audiences ma 
        ON CAST(ma.Module_ID AS NVARCHAR(MAX)) = tbl.Id 
        AND ma.User_Id = @userId

UNION

SELECT 
    Id,
    LearningItemType
FROM 
    #tblLearningItems tbl
    INNER JOIN Artifact_Audiences aa 
        ON aa.Artifact_Id = tbl.Id 
        AND aa.User_Id = @userId;

-- Drop the temporary table
DROP TABLE #tblLearningItems;
