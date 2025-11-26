IF COL_LENGTH('Journey_Mandatory_Learning', 'Skill_Id') IS NULL
BEGIN
ALTER TABLE dbo.Journey_Mandatory_Learning ADD
	Skill_Id int NULL
END
GO


UPDATE Journey_Mandatory_Learning
SET Skill_Id = (SELECT m.Skill_Id from Modules m where m.Module_ID = Learning_Item_Id
and m.Skill_Id in (Select jsp.Skill_Id from Journey_Skills_Plan jsp where jsp.Journey_Id = Journey_Id))
where Learning_Item_Type = 1
GO
