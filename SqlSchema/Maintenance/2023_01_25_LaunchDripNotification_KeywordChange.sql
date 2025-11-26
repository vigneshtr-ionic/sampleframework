UPDATE Constants_Email_Types
SET Email_Type_Description = 'An element has been unlocked on a Drip {{journeyTerminology}}',
Email_Subject = 'An element has been unlocked on a Drip {{journeyTerminology}}'
WHERE Email_Type_Id = 92
GO
