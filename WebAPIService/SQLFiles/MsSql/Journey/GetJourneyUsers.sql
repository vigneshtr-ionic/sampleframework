DROP TABLE IF EXISTS #tmpUsers
CREATE TABLE #tmpUsers(userId int)
INSERT INTO
    #tmpUsers Select value from OPENJSON(@userIds)
SELECT
    DISTINCT JU.user_Id AS userId,
    LJ.Journey_Id AS journeyId
FROM
    Journey_Users JU
    JOIN #tmpUsers on JU.User_Id = #tmpUsers.userId
    JOIN Learner_journeys LJ ON LJ.Journey_Id = JU.Journey_Id
    JOIN Journey_Mandatory_Learning jml ON jml.Journey_Id = LJ.Journey_Id
    AND jml.Learning_Item_Type = 1
WHERE
    jml.Learning_Item_Id = @moduleId