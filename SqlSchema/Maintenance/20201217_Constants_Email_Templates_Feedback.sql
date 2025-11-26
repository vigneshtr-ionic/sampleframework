IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 64)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(64,
'A manager-level feedback is assigned to an evaluator',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluatorName,evaluationName,evaluateeName,evaluationUrl',
'You have been nominated to provide manager-level feedback for {{evaluateeName}}','Dear {{evaluatorName}},<br/><br/>You have a manager-level feedback <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to provide your feedback now.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO


IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 65)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(65,
'A peer-level feedback assigned to an evaluator',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluatorName,evaluationName,evaluateeName,evaluationUrl',
'You have been nominated to provide peer-level feedback for {{evaluateeName}}','Dear {{evaluatorName}},<br/><br/>You have a peer-level feedback <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to provide your feedback now.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO


IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 66)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(66,
'A reportee-level feedback assigned to an evaluator',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluatorName,evaluationName,evaluateeName,evaluationUrl',
'You have been nominated to provide reportee-level feedback for {{evaluateeName}}','Dear {{evaluatorName}},<br/><br/>You have a reportee-level feedback <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to provide your feedback now.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 67)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(67,
'A  self feedback is assigned to an evaluator',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluatorName,evaluationName,evaluateeName,evaluationUrl',
'You have been chosen to respond to the feedback {{evaluationName}}','Dear {{evaluatorName}},<br/><br/>You have a feedback <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to provide your feedback now.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 68)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData, 
 Locale_Settings)
VALUES 
(68,
'A standalone survey is assigned to a user',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/NewUserWelcomeEmail.html',
'evaluationName,evaluatorName,evaluationUrl',
'You have been chosen to respond to the survey {{evaluationName}}','Dear {{evaluatorName}},<br/><br/>You have a survey <b> {{evaluationName}} </b> assigned to you.<br/><br/>Please click on this <a href="{{evaluationUrl}}">link</a>  to access the survey.',
'Happy Learning!',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
'{"Email_Type_Description":{"bh-ind":"","th":""}}'
);
END
GO