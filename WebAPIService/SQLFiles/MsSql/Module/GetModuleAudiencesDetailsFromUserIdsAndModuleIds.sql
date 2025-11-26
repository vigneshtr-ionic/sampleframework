DECLARE @tblUserIds TABLE (userId INT)
INSERT INTO
    @tblUserIds
SELECT
    value
FROM
    string_split(@userIds, ',') 
DECLARE @tblModuleIds TABLE (moduleId INT)
INSERT INTO
    @tblModuleIds
SELECT
    value
FROM
    string_split(@moduleIds, ',')
SELECT
    *
FROM
    module_audiences AS MA
    JOIN @tblUserIds AS uIds ON MA.user_id = uIds.userId
    JOIN @tblModuleIds AS mIds ON MA.module_id = mIds.moduleId