DECLARE @journeyTerminology nvarchar(max)
DECLARE @journeyCompletionDate datetime
DECLARE @isCertificateEnabled bit

SET @journeyTerminology = (Select SingularForm FROM Terminology_View WHERE ItemIdentifier = 'term_journey' AND Language = 'en')
SET @journeyCompletionDate = (Select Completed_On FROM Journey_User_Summary WHERE user_Id = @userId AND Journey_Id = @journeyId)
SET @isCertificateEnabled = (select JSON_VALUE(Journey_MetaData,'$.isCertificateAvailable') from Learner_Journeys where Journey_Id = @journeyId)

Select Display_Name as userFullName, @journeyName as journeyName, @journeyTerminology as journeyTerminology,
CONVERT(VARCHAR, @journeyCompletionDate, 106) as journeyCompletionDate, @isCertificateEnabled as isCertificateEnable, Email as email,ISNULL(User_Preferred_Language,'en') AS userPreferredLanguage
from users where user_Id = @userId