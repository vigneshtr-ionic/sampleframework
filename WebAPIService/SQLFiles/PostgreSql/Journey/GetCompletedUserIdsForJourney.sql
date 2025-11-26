WITH tblUserIds AS (
   SELECT unnest(string_to_array(@userIds, ','))::int AS userId
)

SELECT jus.User_Id 
FROM Journey_User_Summary jus
INNER JOIN tblUserIds tu ON jus.User_Id = tu.userId
WHERE Journey_Id = @journeyId AND Is_Complete = true;
