SELECT COALESCE(
   (SELECT 1 
      FROM User_Onboarding_Log 
      WHERE User_Id = @userId
   ), 
   0
)