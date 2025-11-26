ALTER TABLE Journey_User_Summary  
ADD CONSTRAINT PK_JourneyUserSummary 
PRIMARY KEY CLUSTERED (Journey_Id, User_Id) 
WITH (ONLINE = ON);

GO