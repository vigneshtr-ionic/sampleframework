IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 64 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(64,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/EvaluationNominationEmail.html',
	N'لقد تم ترشيحك لتوفير التقييم على مستوى المدير ل {{evaluateeName}}',N'عزيزي {{evaluatorName}}،<br/><br/>لديك تعليقات على مستوى المدير <b> {{evaluationName}} </b> مخصصة لك.<br/><br/>يُرجى النقر على هذا <a href="{{evaluationUrl}}">رابط</a> لتقديم تعليقاتك الآن.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 65 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(65,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/EvaluationNominationEmail.html',
	N'لقد تم ترشيحك لتوفير التقييم على مستوى الزميل ل {{evaluateeName}}',N'عزيزي {{evaluatorName}}،<br/><br/>لديك تعليقات على مستوى النظراء <b> {{evaluationName}} </b> مخصصة لك.<br/><br/>يُرجى النقر على هذا <a href="{{evaluationUrl}}">رابط</a> لتقديم تعليقاتك الآن.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 66 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(66,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/EvaluationNominationEmail.html',
	N'لقد تم ترشيحك لتقديم تعليقات على مستوى المرؤوس {{evaluateeName}}',N'عزيزي {{evaluatorName}}،<br/><br/>لديك تعليقات على مستوى التقرير <b> {{evaluationName}} </b> مخصصة لك.<br/><br/>يُرجى النقر على هذا <a href="{{evaluationUrl}}">رابط</a> لتقديم تعليقاتك الآن.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 67 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(67,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/EvaluationNominationEmail.html',
	N'لقد تم اختيارك للرد على التعليقات {{evaluationName}}',N'عزيزي {{evaluatorName}}،<br/><br/>لديك تعليق <b> {{evaluationName}} </b> مخصص لك.<br/><br/>يُرجى النقر على هذا <a href ="{{evaluationUrl}}">الرابط</a> لتقديم تعليقاتك الآن.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 68 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(68,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/EvaluationNominationEmail.html',
	N'لقد تم إختيارك لإجابة التقييم {{evaluationName}}',N'{{evaluatorName}} عزيزي/ عزيزتي لك،<br/><br/><b> {{evaluationName}} </b> لقد تم تعيين تقييم الرابط للوصول لهذا التقييم<a href=""{{evaluationUrl}}""> يرجى النقر على ',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 70 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(70,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/EvaluationReminders.html',
	N'تذكير لإكمال {{evaluationName}}',N'مرحبًا {{evaluatorName}}،<br/><br/>تذكير لإكمال التعليقات 360 درجة المسماة - <b>{{evaluationName}}</b>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 71 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(71,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/EvaluationReminders.html',
	N'تذكير لإكمال {{evaluationName}}',N'مرحبًا {{evaluatorName}}،<br/><br/>تذكير لإكمال التعليقات 360 درجة المسماة - <b>{{evaluationName}}</b>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 72 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(72,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/EvaluationReminders.html',
	N'تذكير لإكمال {{evaluationName}}',N'مرحبًا {{evaluatorName}}،<br/><br/>تذكير لإكمال التعليقات 360 درجة المسماة - <b>{{evaluationName}}</b>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 73 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(73,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/EvaluationReminders.html',
	N'تذكير لإكمال {{evaluationName}}',N'مرحبًا {{evaluatorName}}،<br/><br/>تذكير لإكمال التعليقات 360 درجة المسماة - <b>{{evaluationName}}</b>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 74 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(74,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SurveyReminder.html',
	N'تذكير للإكمال {{evaluationName}}',N'مرحبا {{evaluatorName}}،<br/><br/> نود تذكيرك بإكمال التقييم بإسم  <b>{{evaluationName}}</b> للاسئلة والاستفسارات، يرجى التواصل مع الأكاديمية.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO