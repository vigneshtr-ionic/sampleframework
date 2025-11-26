DECLARE @count int
SET
    @count = 0
UPDATE
    Journey_Mandatory_Learning
SET
    @count = Order_No = @count + 1
WHERE
    Journey_Id = @journeyId