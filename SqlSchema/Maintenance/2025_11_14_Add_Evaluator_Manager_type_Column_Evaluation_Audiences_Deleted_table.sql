IF COL_LENGTH(
    'Evaluation_Audiences_Deleted',
    'Evaluator_Manager_Type'
) IS NULL BEGIN
ALTER TABLE
    [dbo].[Evaluation_Audiences_Deleted]
ADD
    Evaluator_Manager_Type INT NULL
END
GO