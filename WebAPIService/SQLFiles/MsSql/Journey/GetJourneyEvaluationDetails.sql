SELECT
    JML.Journey_Id AS journeyId,
    Evaluation_Id AS Id,
    Evaluation_Name AS name
FROM
    Evaluations E
    JOIN Journey_Mandatory_Learning JML ON JML.Learning_Item_Id = cast(E.Evaluation_Id AS nvarchar(max))
WHERE
    JML.Journey_Id = @journeyId