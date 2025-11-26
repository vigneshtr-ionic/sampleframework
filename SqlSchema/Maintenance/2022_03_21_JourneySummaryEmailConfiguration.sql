IF NOT EXISTS (Select * from Constants_Email_Types where Email_Type_Id = 84)
BEGIN 

Insert Into Constants_Email_Types Values
(
84,
'Periodic {term_journey_1} remainders are ready to be sent out',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/JourneySummary.html',
'learnerName,emailDate',
'Your Pending Journey summary for {{emailDate}}',
'Hi {{learnerName}},<br/><br/>Learning Journeys are thoughtfully developed to help you improve your skills and knowledge.<br/><br/>Below is a snapshot of your pending journeys.  ',
'Please make sure you complete these courses in time. You will also earn points on the leaderboard as you do so.<br/><br/>Happy Learning!<br/><br/>Team Disprz',
'https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png',
'{"timerConfig":"* * * * *","journeysToInclude":[],"journeyEnrollmentType":[],"rolesToCc":[1],"toIncludeMandatoryModules":false,"managerTypesToCc":[],"toCopyManager":false,"category":"{term_journey_1}","categoryOrder":5,"canShow":false,"toIncludeModuleTypes":false,"toIncludeEnrollmentTypes":false,"moduleTypes":[],"enrollmentTypes":[],"specificJourneys":[],"selectedJourneys":[],"specificJourneyNames":[]}',
'{"Email_Type_Description":{"bh-ind":"Pengingat {term_journey_1} berkala siap dikirim","th":""}}'
)

End
GO

IF NOT EXISTS (Select * from Client_Email_Settings where Email_Type_Id = 84)
BEGIN

Insert into Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
Values
(
84,
1,
1,
null,
'Your Pending Journey summary for {{emailDate}}',
'Hi {{learnerName}},<br /><br />Learning Journeys are thoughtfully developed to help you improve your skills and knowledge.<br /><br />Below is a snapshot of your pending journeys.<br />',
'Please make sure you complete these courses in time. You will also earn points on the leaderboard as you do so.<br /><br />Happy Learning!<br /><br />Team Disprz',
'',
GETUTCDATE()
)

END
GO