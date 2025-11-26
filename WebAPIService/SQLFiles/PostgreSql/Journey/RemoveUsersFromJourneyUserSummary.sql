DELETE FROM Journey_User_Summary AS jus
USING Journey_Users AS ju
WHERE jus.Journey_Id = ju.Journey_Id
  AND jus.User_Id = ju.User_Id
  AND jus.Journey_Id = @journeyId
  AND ju.User_Id IS NULL;