IF COL_LENGTH('Entity_Context_Tags', 'Context_Type') IS NULL
BEGIN
	ALTER TABLE Entity_Context_Tags 
    ADD Context_Type INT NOT NULL CONSTRAINT Default_ContextType DEFAULT 2
END
GO

IF COL_LENGTH('Entity_Context_Tags', 'Context_Type') IS NOT NULL
BEGIN
    DECLARE @ContentCollectionTags NVARCHAR(MAX) = N'["Personal development and Wellness","Technology","Business","Finance","Language"]';
    INSERT INTO Entity_Context_Tags (Tag_Name, Updated_On, Context_Type)
    SELECT [value], GETUTCDATE(), 3
    FROM OPENJSON(@ContentCollectionTags) tags
    LEFT JOIN Entity_Context_Tags ect 
        ON ect.Tag_Name = tags.[value]
    WHERE ect.Tag_Id IS NULL
END
GO