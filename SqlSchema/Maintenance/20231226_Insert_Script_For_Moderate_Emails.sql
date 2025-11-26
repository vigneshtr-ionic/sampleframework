IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 22 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(22,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'تأكيد المشارمة فى البرنامج التدريبى',N'مرحباً {{learnerFirstName}} {{learnerLastName}}<br /><br />لقد تم تأكيد مشاركتك في البرنامج التدريبي : "{{classroomModuleName}}"',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 23 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(23,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'تم اضافتك فى قائمة الانتظار للبرنامج التدريبى - {{batchName}}',N'مرحباًمرحباً {{learnerFirstName}} {{learnerLastName}}<br /><br />لقد تم إدراج مشاركتك ضمن قائمة الإنتظار للبرنامج التدريبي : "{{classroomModuleName}}"',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 25 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(25,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'المقاعد المتاحه للبرنامج التدريبى {{classroomModuleName}}',N'مرحباً {{learnerFirstName}} {{learnerLastName}}<br /><br />لقد تم إدراجك في قائمة الإنتظار للبرنامج التدريبي : "{{classroomModuleName}}" عدد المقاعد محدود في هذا الفصل الدراسي.',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 34 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(34,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'{{classroomModuleName}} - الدعوة للترشيح',N'مرحباً {{learnerFirstName}} {{learnerLastName}}<br /><br /> لقد تم طلبك لترشيح نفسك لـ : {{moduleTypeName}} ضمن - <b>"{{classroomModuleName}}".</b>',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 35 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(35,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SelfPacedModuleAssignmentNotification.html',
	N'{{batchName}} - التأكيد للترشيح',N'مرحباً {{learnerFirstName}} {{learnerLastName}}<br /><br />لقد رشَحت نفسك لـ :  {{moduleTypeName}}: <b> {{classroomModuleName}} </b> ضمن <b> {{skillName}} </b>.  بمجرد ترشيح نفسك، سوف تصلك رسائل من البريد الإلكتروني عن المجموعات الأخرى التي تم انشاؤها. <br/><br/> يرجى التسجيل في الدفعة الأكثر ملائمة لك. ستكون المقاعد متاحة على أساس " من يأتي أولاً يُخدم أولاً"',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 36 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(36,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SelfPacedModuleAssignmentNotification.html',
	N'{{classroomModuleName}} - الدعوة للترشيح',N'مرحباً {{learnerFirstName}} {{learnerLastName}}<br /><br /> لقد رشَحت نفسك لـ :{{moduleTypeName}}: <b> {{classroomModuleName}} </b>. <br /><br />عدد الأماكن المتاحة في هذه البرنامج التدريبي محدود. <br/><br/>التأكيد على أساس " من يأتي أولا يخدم أولاً"',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 2 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(2,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SelfPacedModuleAssignmentNotification.html',
	N'تسجيل فى وحدة تعلم جديده لـ {{skillName}}',N'عزيزي/ عزيزتي {{learnerName}}<br /><br />يرجى ملاحظة أنه تم تسجيلك في وحدة {{selfpacedModuleName}} ضمن دورة : <b>{{skillName}}</b>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 45 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(45,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SelfPacedModuleAssignmentNotification.html',
	N'تغيير تاريخ الاستحقاق - {{moduleName}}',N'عزيزي/ عزيزتي {{learnerFirstName}} {{learnerLastName}}<br/><br/>لقد تم تغيير الموعد النهائي لـ {{moduleTypeName}} بعنوان : {{moduleName}} إلى {{dueDate}}<br/><br/>مازلنا نوصي بإكمال هذه الوحدة في الوقت المحدد .<br/><br/>اذا كانت لديك أي أسئلة، يرجى التواصل مع فريق الأكاديمية .',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 46 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(46,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SelfPacedModuleAssignmentNotification.html',
	N'إعادة تعيين الوحده - {{moduleName}}',N'عزيزي/ عزيزتي {{learnerFirstName}} {{learnerLastName}}<br/><br/>لقد تم إعادة البدء في {{moduleTypeName}}  بعنوان {{moduleName}}. ما تم إكماله لم يعد متاحاً وستحتاج إلى إعادة محاولة {{moduleTypeName}}<br/><br/>إذا كان لديك أي أسئلة، يرجى التواصل مع فريق الأكاديمية.',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 47 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(47,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'إشعار إلغاء التسجيل - {{moduleName}}',N'عزيزي/ عزيزتي {{learnerFirstName}} {{learnerLastName}}<br/><br/>لقد تم إلغاء تسجيلك من {{moduleName}}. لن تظهر هذه الدورة في قائمة {{moduleTypeName}}. <br/><br/>إذا كانت لديك أي أسئلة، يرجى التواصل مع فريق الأكاديمية',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 48 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(48,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SelfPacedModuleAssignmentNotification.html',
	N'تذكير لإنهاء الوحده',N'عزيزي/ عزيزتي {{learnerFirstName}} {{learnerLastName}}<br/><br/>نود تذكيرك بإكمال {{moduleTypeName}} بعنوان {{moduleName}}  والمقرر اخذها قبل {{dueDate}}<br/><br/> يرجى إكمال الوحده  {{moduleTypeName}}  في أقرب وقت ممكن',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 77 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(77,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SelfPacedModuleSelfenrollmentNotification.html',
	N'لقد قمت بالتسجيل فى وحدة تدريبية',N'عزيزي/ عزيزتي {{learnerName}}<br/><br/>نشكرك على تسجيلك في "{{selfpacedModuleName}}" ضمن : <b>{{skillName}}</b>. يرجى إكمال الوحدة قبل {{dueDate}}',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 91 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(91,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ModuleCompletionCertificate.html',
	N'شهادة لإكمال ل{{moduleName}}',N'عزيزي/ عزيزتي {{userFullName}},<br/><br/>نهنأكم بإكمال البرنامج التدريبي المخصص لكم',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 59 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(59,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/JourneyUnAssignedNotification.html',
	N'لقد تم إلغائك من {{journeyTerminology}}',N'مرحبا {{learnerName}}',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 91 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(91,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ModuleCompletionCertificate.html',
	N'شهادة لإكمال ل{{moduleName}}',N'عزيزي/ عزيزتي {{userFullName}},<br/><br/>نهنأكم بإكمال البرنامج التدريبي المخصص لكم',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 59 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(59,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/JourneyUnAssignedNotification.html',
	N'لقد تم إلغائك من {{journeyTerminology}}',N'مرحبا {{learnerName}}',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 84 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(84,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/JourneySummary.html',
	N'ملخص المسار التعليمي غير مكتملة الخاص بك {{emailDate}}',N'مرحبامرحبا {{learnerName}}<br/><br/>تم تطوير المسارات التدريبية بعناية لتساعدك على تحسين مهاراتك والمعرفة لديك.<br/><br/>يوجد أدناه تعريف بسيط للمسارات الخاصة بك. و قد تم تعيينها من قبل المدرب. يرجى إكمالها في أقرب وقت ممكن.<br/><br/>يرجى التأكد من إكمال هذه الدورات في الوقت المناسب. وأيضاً، سوف تكسب نقاطاً أثناء قيامك بذلك.',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 92 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(92,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/LaunchDripNotification.html',
	N'لقد تم فتح عنصر على  المسار التعليمي المجدول {{journeyTerminology}}',N'مرحبا {{learnerName}}',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO