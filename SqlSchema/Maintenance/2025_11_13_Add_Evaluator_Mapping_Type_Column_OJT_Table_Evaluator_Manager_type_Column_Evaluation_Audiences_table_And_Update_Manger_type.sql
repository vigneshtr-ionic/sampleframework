IF COL_LENGTH('OJT', 'Evaluator_Mapping_Type') IS NULL BEGIN
ALTER TABLE
    [dbo].[OJT]
ADD
    Evaluator_Mapping_Type INT NOT NULL DEFAULT (1)
END
GO
    IF COL_LENGTH('Evaluation_Audiences', 'Evaluator_Manager_Type') IS NULL BEGIN
ALTER TABLE
    [dbo].[Evaluation_Audiences]
ADD
    Evaluator_Manager_Type INT NULL
END
GO
UPDATE
    ea
SET
    ea.Evaluator_Manager_Type = CASE
        WHEN ea.Evaluator_User_Id IS NULL THEN NULL
        WHEN um.Manager_Id IS NULL THEN 0
        ELSE um.Manager_Type_Id
    END
FROM
    Evaluation_Audiences ea
    INNER JOIN Evaluations e on e.Evaluation_Id = ea.Evaluation_Id
    LEFT JOIN User_Managers um ON um.Manager_Id = ea.Evaluator_User_Id
WHERE
    ea.Evaluation_Category = 3
    AND e.Evaluation_Type = 5;