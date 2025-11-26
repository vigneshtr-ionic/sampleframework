SELECT
    Learning_Item_Id AS itemId,
    Learning_Item_Type AS itemType,
    Order_No AS OrderNo,
    Launch_Day AS launchDay,
    Skill_Id AS skillId
FROM
    Journey_Mandatory_Learning
WHERE
    Journey_Id = @journeyId