SELECT 
    Artifact_Id AS artifactId, 
    COUNT(*) AS count 
FROM 
    Artifact_Audiences
INNER JOIN (
        SELECT value::TEXT 
        FROM jsonb_array_elements_text(@artifactIds::jsonb) AS value
    ) AS parmArtifact_Id ON parmArtifact_Id.value = Artifact_Audiences.Artifact_Id 
GROUP BY 
    Artifact_Id;
