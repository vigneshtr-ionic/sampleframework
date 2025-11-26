DECLARE @scorecardId INT = 0;
DECLARE @journeyEntityType INT = 2;
SET
    @scorecardId = (
        SELECT
            scorecard_Id
        FROM
            Scorecards
        WHERE
            Entity_Id = @journeyId
            AND Entity_Type = @journeyEntityType
    ) 
IF @scorecardId > 0 
BEGIN
DELETE FROM
    Scorecard_User_Component_Score
WHERE
    Scorecard_Id = @scorecardId
DELETE FROM
    Scorecard_User_Score
WHERE
    Scorecard_Id = @scorecardId
DELETE FROM
    Scorecard_Container_Component
WHERE
    Scorecard_Id = @scorecardId
DELETE FROM
    Scorecard_Components
WHERE
    Scorecard_Id = @scorecardId
DELETE FROM
    Scorecards
WHERE
    Scorecard_Id = @scorecardId
END