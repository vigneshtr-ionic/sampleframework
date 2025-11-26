SELECT COALESCE((
    SELECT TOP 1 Proficiency_Scale_Code 
    FROM Proficiency_Scale 
    WHERE Is_Active = 1 AND dbo.HasActiveProficiencyScaleConfiguredForLxp() = 1
), NULL) AS ProficiencyScaleCode;