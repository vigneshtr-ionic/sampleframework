DROP TABLE IF EXISTS #tblOjtIds;
CREATE TABLE #tblOjtIds (ojtId INT);
INSERT INTO #tblOjtIds 
SELECT value 
FROM string_split(@ojtIds, ',');

SELECT
    ojt.OJT_id AS entityId,
    ojt.OJT_Name AS entityName
FROM 
    OJT ojt 
INNER JOIN 
    #tblOjtIds ti ON ojt.OJT_Id = ti.ojtId;