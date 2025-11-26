DECLARE @columnId INT = (SELECT column_id FROM sys.all_columns WHERE object_id = OBJECT_ID('Entity_User_Defined_Field_Associations') AND Name = 'Context_Type')	
	IF EXISTS (SELECT 1 FROM SYS.EXTENDED_PROPERTIES WHERE [major_id] = OBJECT_ID('Entity_User_Defined_Field_Associations') AND [name] = N'MS_Description' AND minor_id = @columnId)
	BEGIN
		EXEC sys.sp_updateextendedproperty
		@name=N'MS_Description', 
		@value=N'1- Banner; 2 - Journey; 3 - Team; 4 - Contests; 5 - Content Collections; 6 - Content Provider Permissions' , 
		@level0type=N'SCHEMA',
		@level0name=N'dbo', 
		@level1type=N'TABLE',
		@level1name=N'Entity_User_Defined_Field_Associations',
		@level2type=N'COLUMN',
		@level2name=N'Context_Type'
	END
	ELSE
	BEGIN
		EXEC sys.sp_addextendedproperty
		@name=N'MS_Description', 
		@value=N'1- Banner; 2 - Journey; 3 - Team; 4 - Contests; 5 - Content Collections; 6 - Content Provider Permissions' , 
		@level0type=N'SCHEMA',
		@level0name=N'dbo', 
		@level1type=N'TABLE',
		@level1name=N'Entity_User_Defined_Field_Associations',
		@level2type=N'COLUMN',
		@level2name=N'Context_Type'
	END

/* Updating Unmatched Content Permission Rules with new Context Type */

UPDATE Entity_User_Defined_Field_Associations
SET Context_Type = 6
FROM Content_Provider_Permissions cpp
JOIN Entity_User_Defined_Field_Associations e ON e.Context_Id = cpp.Rule_Id
LEFT JOIN Contests c ON cpp.Rule_Id = c.Contest_Id
WHERE e.Context_Type = 4 AND c.Contest_Id IS NULL