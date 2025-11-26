IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 79)
BEGIN
INSERT INTO Constants_Email_Types VALUES(79,'Reminder for {term_journey_1} Completion',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/JourneyReminderNotification.html',
'journeyTerminology,journeysTerminology,learnerName,journeyName,journeyStartDate,journeyCompletionPercent,moduleTerminology,selfpacedModuleName,courseTypeName,completionStatus',
'{{journeyName}} - Completion Reminder',
'Dear {{learnerName}},<br/><br/>',
'<br/><br/><b>Happy learning!</b><br/> Administrator<br/><br/>',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{}',
NULL)
END
GO