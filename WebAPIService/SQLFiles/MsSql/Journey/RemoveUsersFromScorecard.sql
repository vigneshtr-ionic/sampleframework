DECLARE @scorecardId INT = 0
DECLARE @journeyEntityType INT = 2
SET
    @scorecardId = (
        SELECT
            Scorecard_Id
        FROM
            Scorecards
        WHERE
            Entity_Id = @journeyId
            AND Entity_Type = @journeyEntityType
    ) 
IF @scorecardId > 0 
BEGIN 
DELETE suc
FROM
    Scorecard_User_Score suc
    INNER JOIN (
        SELECT
            value
        FROM
            OPENJSON(@userRequest)
    ) AS req ON req.value = suc.User_Id
WHERE
    Scorecard_Id = @scorecardId DELETE sucs
FROM
    Scorecard_User_Component_Score sucs
    INNER JOIN (
        SELECT
            value
        FROM
            OPENJSON(@userRequest)
    ) AS req ON req.value = sucs.User_Id
WHERE
    Scorecard_Id = @scorecardId
END