DECLARE @isMultiSkillTaggingEnabled BIT;
SET @isMultiSkillTaggingEnabled = CAST(dbo.IsMultiSkillTaggingEnabledForLXP() AS BIT);

IF @isMultiSkillTaggingEnabled = 1
BEGIN
   SELECT 
        AA.Artifact_Id AS Id,
        AA.Enrolled_On AS EnrolledOn,
        AA.Is_Complete AS IsCompleted,
        AA.Completed_On AS CompletedOn
    FROM Artifact_Audiences AS AA
    WHERE 
        AA.Artifact_Id IN (
            SELECT RSC.Content_Id 
            FROM Reclassified_Skill_User_Content_Mapping AS RSC
            WHERE RSC.Skill_Id = @skillId 
              AND RSC.User_Id = @userId
              AND RSC.Content_Type = 'artifact'
        )
        AND AA.User_Id = @userId;
END
