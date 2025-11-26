SELECT 
Artifact_Id as artifactId, COUNT(*) AS count 
FROM Artifact_Audiences
WHERE Artifact_Id IN (
SELECT value FROM OPENJSON(@artifactIds)
)
GROUP BY Artifact_Id