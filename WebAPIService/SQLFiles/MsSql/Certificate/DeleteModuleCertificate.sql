CREATE TABLE #userIds
(
	userId INT
)
IF(@userIdsJson IS NULL)
    BEGIN
        INSERT INTO #userIds
            SELECT User_Id from Module_Audiences
            where Module_Id = @moduleId
    END
ELSE
    BEGIN
        INSERT INTO #userIds
            SELECT value from OPENJSON(@userIdsJson)
    END
DELETE uc FROM User_Certificates uc
JOIN #userIds on uc.User_Id = #userIds.userId
WHERE Certificate_Entity_Id = @moduleId
and Certificate_Type = 1