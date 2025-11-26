UPDATE Constants_Leaderboard_Point_Definitions 
SET Description =N'Learner''s First Login of the Day' , 
Locale_Settings =N'{"Description":{"bh-ind":"BH - Learner''s First Login of the Day","th":"ไทย - Learner''s First Login of the Day"},"Category":{"bh-ind":"Gabung","th":"เข้าสู่ระบบ"}}'
Where Event_Id= 1 and Event_Name='login' AND Category = 'Login'

GO