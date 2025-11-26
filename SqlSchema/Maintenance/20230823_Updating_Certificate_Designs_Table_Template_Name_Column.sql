GO

-- Update Template_Name column in Certificate_Designs table
UPDATE Certificate_Designs
SET Template_Name = CONCAT('Certificate Template ', Template_Id);

GO

-- Update Template_Name column in Certificate_Designs_DELETED table
UPDATE Certificate_Designs_DELETED
SET Template_Name = CONCAT('Certificate Template ', Template_Id)

GO