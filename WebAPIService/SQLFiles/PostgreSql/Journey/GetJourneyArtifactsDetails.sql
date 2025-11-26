SELECT
    JML.Journey_Id AS journeyId,
    Artifact_Id AS artifactId,
    A.Id,
    Artifact_Name AS name,
    Artifact_Provider_Type AS artifactType
FROM
    Artifacts A
    JOIN Journey_Mandatory_Learning JML ON JML.Learning_Item_Id = A.Id
WHERE
    JML.Journey_Id = @journeyId