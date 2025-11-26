WITH cteOrderNumber AS (
    SELECT 
        Order_No,
        ROW_NUMBER() OVER (ORDER BY Order_No) AS NewOrderNo
    FROM 
        Journey_Mandatory_Learning
    WHERE 
        Journey_Id = @journeyId
)
UPDATE Journey_Mandatory_Learning
SET Order_No = cteOrderNumber.NewOrderNo
FROM cteOrderNumber
WHERE Journey_Mandatory_Learning.Order_No = cteOrderNumber.Order_No
  AND Journey_Mandatory_Learning.Journey_Id = @journeyId;