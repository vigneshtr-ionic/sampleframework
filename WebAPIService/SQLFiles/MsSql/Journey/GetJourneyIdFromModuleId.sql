SELECT 
	DISTINCT Journey_Id 
FROM Journey_Mandatory_Learning 
WHERE Learning_Item_Id = @moduleId AND Learning_Item_Type = 1 