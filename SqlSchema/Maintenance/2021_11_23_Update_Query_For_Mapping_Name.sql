WITH
    cte
    AS
    (
        SELECT Mapping_Id,
            ROW_NUMBER() OVER (ORDER BY [Mapping_Id] ASC) AS id
        FROM User_Defined_Fields_Skills_Mapping
    )
UPDATE User_Defined_Fields_Skills_Mapping SET Mapping_Name = 'Mapping ' + CAST(id AS NVARCHAR(10))
FROM User_Defined_Fields_Skills_Mapping
    INNER JOIN cte ON User_Defined_Fields_Skills_Mapping.Mapping_Id = cte.Mapping_Id
WHERE User_Defined_Fields_Skills_Mapping.Mapping_Name = '' OR User_Defined_Fields_Skills_Mapping.Mapping_Name IS NULL
GO