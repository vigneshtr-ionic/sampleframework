SELECT
    JML.Journey_Id AS journeyId,
    Artifact_Id AS artifactId,
    Id,
    Artifact_Name AS name,
    Artifact_Provider_Type AS artifactType
FROM
    Artifacts A
    JOIN Journey_Mandatory_Learning JML ON JML.Learning_Item_Id = CAST(A.Id AS nvarchar(max))
WHERE
    JML.Journey_Id = @journeyId