IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 16 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(16,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'{{classroomModuleName}} - إنضمام {{learnerFirstName}} {{learnerLastName}}',N'مرحباً {{learnerFirstName}} {{learnerLastName}}<br /><br />لقد تم إضافتك ك{{status}} في البرنامج التدريبي  : {{classroomModuleName}} ضمن {{skillName}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 90 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(90,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/PasswordExpiredNotificationEmail.html',
	N'رابط إعادة تعيين كلمة المرور الخاصة بك لـ Disprz',N'مرحباً {{firstName}} {{lastName}}، <br /><br />لقد انتهت صلاحية كلمة المرور الخاصة بك.<br /><br />انقر على هذا <a href="{{passwordResetLink}}">وصلة</a> لإنشاء كلمة مرور جديدة.  <br /><br />يرجى ملاحظة أن هذا الرابط ستنتهي صلاحيته خلال 30 دقيقة. إذا لم تتمكن لأي سبب من الأسباب من فتح الرابط، فما عليك سوى نسخه ولصقه في علامة تبويب جديدة بالمتصفح.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 86 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(86,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/LearnerJourneyCertificate.html',
	N'{{journeyName}} - تذكير بالإكمال',N'عزيزي/ عزيزتي {{userFullName}}،<br/><br/>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 79 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(79,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/JourneyReminderNotification.html',
	N'{{journeyName}} - تذكيل للإكمال',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 17 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(17,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'تم تغيير حالة تسجيل فى البرنامج التدريبى {{classroomModuleName}}',
	N'مرحباً {{learnerFirstName}}  {{learnerLastName}} <br /><br /> يرجى الملاحظة بأنه تم تغيير حالة تسجيلك في البرنامج التدريبي "{{classroomModuleName}}" من {{fromStatus}} إلى {{toStatus}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 27 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(27,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'تحديث حالة المشاركة في البرنامج التدريبي {{classroomModuleName}}',
	N'مرحباً {{learnerFirstName}} {{learnerLastName}}<br /><br /> لقد تم تحديث حالة مشاركتك في البرنامج التدريبي : {{classroomModuleName}} والذي قد تم تسجيلك فيه سابقاً كمشارك مؤكد / مدرج في قائمة الانتظار.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 28 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(28,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'تم اضافتك فى برنامج تدريبى {{classroomModuleName}} كمدرب',
	N'<br/>مرحباً {{learnerFirstName}} {{learnerLastName}}<br/> لقد تم إضافتك كمدرب في البرنامج التدريبي : "{{classroomModuleName}}"',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 29 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(29,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'تحديث حالة البرنامج التدريبى',
	N'مرحباً {{learnerFirstName}}<br/><br/>لقد تم إلغاء المجموعة المشاركة في البرنامج التدريبي : "{{classroomModuleName}}" والذي تم تسجيلك فيه سابقاً كمدرب.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 43 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(43,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'إشعار إلغاء التسجيل {{classroomModuleName}}',
	N'مرحباً {{learnerFirstName}} {{learnerLastName}}<br/><br/>تم تحديث المجموعة في وحدة الفصل الدراسي: <b>"{{classroomModuleName}}"</b> التي كنت مدرسًا فيها.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 44 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(44,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'{{classroomModuleName}} - إشعار إزالة المدرب',
	N'مرحباً  {{learnerFirstName}}<br/><br/>لقد تم إزالتك من  البرنامج التدريبي: <b>"{{classroomModuleName}}"</b> ضمن  <b>"{{skillName}}"</b>.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 58 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(58,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomBatchInviteNotification.html',
	N'أنت مدعو إلى دفعة في {{moduleTypeName}} - {{classroomModuleName}}',
	N'مرحباً {{learnerFirstName}} {{learnerLastName}}،<br/><br/>لقد تمت دعوتك لحضور الدفعة <b>"{{batchName}}"</b> ضمن {{moduleTypeName}} < ب>"{{classroomModuleName}}"</b>.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 69 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(69,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'لقد أكملت المجموعة  في {{moduleTypeName}} - {{classroomModuleName}}',
	N'عزيزيعزيزي/ عزيزتي {{learnerFirstName}}<br/><br/>لقد أكملت {{moduleTypeName}} <b>"{{classroomModuleName}}"</b>فضلاً اضغط على " الانتقال إلى الوحدة " للوصول إلى المواد التدريبة و المواد بعد التدريب  في وحدة الصف{{moduleTypeName}} - {{classroomModuleName}}.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 52 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(52,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/JourneyAssignedNotification.html',
	N'لقد تم تعيين  {{journeyTerminology}} لك',
	N'مرحباً {{learnerName}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 63 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(63,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/JourneyUpdatedNotification.html',
	N'تم تغيير في {{journeyTerminology}} - "{{journeyName}}" الخاص بك',
	N'مرحباً {{learnerName}}،<br /><br />تم إجراء بعض التغييرات على {{journeyTerminology}} <b>{{journeyName}}</b>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 87 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(87,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/JourneyAssignedNotification.html',
	N'لقد تم تعيين  {{journeyTerminology}} الحاص بك',
	N'مرحباً {{learnerName}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 89 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(89,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ModuleCompletionCertificate.html',
	N'شهادة الإنجاز ل {{moduleName}}',
	N'عزيزي/ عزيزتي {{userFullName}}،<br/><br/>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 95 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(95,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/IltSessionInvite.html',
	N'لقد تمت إضافتك إلى الجلسة',
	N'عزيزي الجميع،<br /><br />لقد تمت دعوتك إلى الدورة التدريبية التالية - <b>{{classroomModuleName}}</b>.<br /><br />نطلب منك قبول الدعوة والتواصل قبل 5 دقائق من الموعد المحدد.<br /><br />يُرجى النقر على الرابط أدناه للاتصال بالجلسة التدريبية.<br /><br /> <br /><br />{{#if joinLink }}رابط - {{joinLink}}<br /><br />{{/if}}<b>هذا تدريب إلزامي.</b>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


Update Constants_Email_Types set Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/en/ClassroomParticipantsNotification.html' Where 
Template_File_Path like '%ClassroomParticipantsNotification%'
GO