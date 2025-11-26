CREATE TEMP TABLE tblJourneyIds AS
SELECT DISTINCT Journey_Id AS journeyId
FROM Journey_Mandatory_Learning
WHERE Learning_Item_Id = @moduleId
  AND Learning_Item_Type = @moduleType;

DELETE FROM Journey_Mandatory_Learning
WHERE Learning_Item_Id = @moduleId
  AND Learning_Item_Type = @moduleType;
  
SELECT journeyId
FROM tblJourneyIds;