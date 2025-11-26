WITH tblOjtIds AS (
    SELECT unnest(string_to_array(@ojtIds, ','))::int AS ojtId
)
SELECT
    ojt.OJT_id AS entityId,
    ojt.OJT_Name AS entityName
FROM 
    OJT ojt 
INNER JOIN 
    tblOjtIds ti ON ojt.OJT_Id = ti.ojtId