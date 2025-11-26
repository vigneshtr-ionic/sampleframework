SELECT
    COUNT(1) AS ModuleActivityViewCount
FROM
    Learner_Activity_Analytics LAA
    JOIN Module_Activities_Mapping MAM ON LAA.Activity_Id = MAM.Activity_ID
WHERE
    MAM.Module_ID = @moduleId
    AND LAA.User_Id = @userId