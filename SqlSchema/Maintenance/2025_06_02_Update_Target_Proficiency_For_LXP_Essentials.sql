
DECLARE @isLXPEssentialsClient BIT = CASE 
	WHEN EXISTS (
        SELECT 1 
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42
        AND value = 'lxp'
    ) 
    THEN 1 
    ELSE 0 
END

IF @isLXPEssentialsClient = 1
BEGIN

 WITH UserMappings AS (
 SELECT 
    CAST(mapping_id AS NVARCHAR(max)) as MappingId,
	umd.User_Id as UserId
FROM Udfs_mapping_Field_Value_Associations umfva
INNER JOIN user_meta_data umd on umd.Field_id = umfva.Field_Id AND TRY_CAST(umd.Field_Value as INT) IS NOT NULL AND umd.Field_Value = umfva.List_Item_Id 
GROUP BY Mapping_Id, umd.User_Id
HAVING (Count(DISTINCT umfva.Field_Id)) = 
        (SELECT Count(DISTINCT umfva1.Field_Id) FROM Udfs_mapping_Field_Value_Associations AS umfva1 WHERE umfva1.mapping_id = umfva.mapping_id)
AND (STRING_AGG(concat(cast(umfva.Field_Id as nvarchar(50)), ':', cast(umfva.List_Item_Id as nvarchar(50))), '#') within group (order by umfva.Field_Id, umfva.List_Item_Id)) =
    (STRING_AGG(concat(cast(umd.Field_Id as nvarchar(50)), ':', cast(umd.Field_Value as nvarchar(50))), '#') within group (order by umfva.Field_Id, umfva.List_Item_Id))
),
RankedMappings AS (
    SELECT
        sum.User_Id,
        sum.Skill_Id,
        sum.Target_Proficiency_Level,
        udmsa.Target_Competency_Level,
        ROW_NUMBER() OVER (
            PARTITION BY sum.User_Id, sum.Skill_Id
            ORDER BY udmsa.Updated_On DESC
        ) AS rn
    FROM Skill_Users_Mapping sum
    INNER JOIN UserMappings um ON sum.User_Id = um.userId
    INNER JOIN UDFS_Mapping_Skill_Associations udmsa 
        ON udmsa.Skill_Id = sum.Skill_Id 
        AND udmsa.Mapping_Id = um.mappingId
    WHERE sum.Target_Proficiency_Level IS NULL
)

UPDATE sum
SET sum.Target_Proficiency_Level = rm.Target_Competency_Level
FROM Skill_Users_Mapping sum
INNER JOIN RankedMappings rm 
    ON sum.User_Id = rm.User_Id 
    AND sum.Skill_Id = rm.Skill_Id
WHERE rm.rn = 1 AND User_Context_Id = 2

END

GO