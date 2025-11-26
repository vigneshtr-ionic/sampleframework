IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 3 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(3,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInvite.html',
	N'لقد تمت دعوتك إلى {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/> يرجى الملاحظة أنه  تمت جدولة وحدة مباشرة لك ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 4 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(4,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleStartNotification.html',
	N'لقد تم إبتداء {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>تم الإبتداء {{moduleTerminology}} "{{liveModuleName}}" ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 20 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(20,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/PresenterLiveModuleInvite.html',
	N'لقد تم إختيارك لتقديم {{moduleTerminology}} :{{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم جدولة وحدة مباشرة لك للتقديم ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 21 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(21,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ModeratorLiveModuleInvite.html',
	N'لقد تم إختيارك لإشراف {{moduleTerminology}} :{{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم جدولة وحدة مباشرة لك للإشراف ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 37 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(37,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInvite.html',
	N'لقد تم تحديث {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم تحديث وحدة مباشرة ضمن {{courseTypeName}} {{skillName}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 38 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(38,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/PresenterLiveModuleInvite.html',
	N'لقد تم تحديث {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم تحديث وحدة مباشرة ضمن {{courseTypeName}} {{skillName}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 39 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(39,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ModeratorLiveModuleInvite.html',
	N'لقد تم تحديث {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تم تحديث وحدة مباشرة ضمن {{courseTypeName}} {{skillName}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 40 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(40,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInviteCancellation.html',
	N'لقد تم إلغاء {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة ان الوحدة المباشرة التي تمت الدعوة إليها قد تم إلغائها ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 41 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(41,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInviteCancellation.html',
	N'لقد تم إلغاء {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة ان الوحدة المباشرة التي تمت الدعوة إليها للتقديم قد تم إلغائها ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 42 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(42,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInviteCancellation.html',
	N'لقد تم إلغاء {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة ان الوحدة المباشرة التي تمت الدعوة إليها للإشراف قد تم إلغائها ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 53 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(53,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/LiveModuleInviteCancellation.html',
	N'لقد تمت إزالتك من {{moduleTerminology}} : {{liveModuleName}}',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>يرجى الملاحظة انه تمت إزالتك من الوحدة المباشرة التي تمت الدعوة إليها  {{participationMode}}, ضمن {{courseTypeName}}:',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 32 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(32,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ReminderEmailTemplateToUserGrid.html',
	N'تذكير للدورات غير المكتملة\القادمة',N'عزيزي/ عزيزتي {{learnerName}}،<br/><br/>نود تذكيرك بأنه تم تعيين الدورات التالية لك والمقرر إكمالها قبل التواريخ المذكورة أدناه .',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 33 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(33,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ModuleSummary.html',
	N'ملخص الدورات غير مكتملة الخاص بك  {{emailDate}}',N'مرحباً {{learnerName}}،<br/><br/>نأمل أنك تستمتع بتجربتك ممتعة على المنصَة وتتعلم أشياء جديدة كل يوم !<br/>يوجد أدناه تعريف بسيط يبين المقارنة بين نشاطاتك التدريبية ونشاطات المستخدمين الآخرين على المنصة .<br/><br/>تم توجيه هذه لك من قبل المدربين. نوصي بأن تكملها في أقرب وقت ممكن. تلك المميزة باللون الأحمر لديها موعد نهائي صارم، مما يعني أن الدورة ستغلق بعد تاريخ الاستحقاق.<br/><br/>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 1 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(1,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SkillAssignmentNotification.html',
	N'لقد تم إضافتك إلى {{skillName}} {{skillTerminology}}',N'لقد تمت إضافتك إلى : {{skillTerminology}}  بعنوان <b>{{skillName}}</b>.<br/><br/>',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 82 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(82,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'لقد تم  تغيير معايير نجاحك للتقييم',N'عزيزي/ عزيزتي {{userFullName}},<br/><br/>تم تعديل معايير النجاح للتقييم أدناه من قبل {{trainerTerminology}} وبالتالي تم تغيير نتيجتك :<br/><br/><b>{{moduleTerminology}} إسم:</b> {{moduleName}} <br/><b>{{skillTerminology}} إسم: </b> {{skillName}} <br/><b> تم الإكتمال في:</b> {{completedOn}} <br/><br/><br/><br/>النتيجة السابقة : </b> {{oldResult}}<br/>النتيجة الحالية : </b> {{newResult}} <br/><br/>لعرض النتائج الجديدة <a href="{{moduleUrl}}">  اضغط هنا </a> للوصول الى الدورة .<br/>ننصحك بإعادة الإختبار{{#if isFailed}} {{#if isReattemptAllowed}}. يمكنك الاتصال بمديرك للحصول على مزيد من المعلومات بالنسبة هذا التغيير.{{#else}}يمكنك الاتصال بمديرك للحصول على مزيد من المعلومات بالنسبة هذا التغيير.{{/if}}{{#else}}تهانينا على نجاح هذا التقييم. يمكنك الاتصال بمديرك للحصول على مزيد من المعلومات بالنسبة هذا التغيير.{{/if}}',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO


IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 51 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(51,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/MoocModuleAssignmentNotification.html',
	N'تم تعيين دورة {{moocCourseProviderName}} الخاصة بك',N'عزيزي/ عزيزتي {{learnerName}},<br/><br/>يرجى ملاحظة أنه تم تخصيص وحدة <b>{{moocCourseProviderName}}</b> بعنوان <b>{{selfpacedModuleName}}</b> لك، ضمن {{courseTypeName}} <b>{{skillName}}</b>.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 76 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(76,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SelfPacedModuleAssignmentNotification.html',
	N'تذكير لإكمال {{moduleTypeName}}',N'عزيزي/ عزيزتي {{learnerFirstName}} {{learnerLastName}}<br/><br/>هذه الرسالة الإلكترونية تذكرك بأن {{moduleTypeName}} المذكور أدناه من المقرر إكماله بواسطتك:<br/><br/>اسم {{moduleTypeName}}: <b>{{moduleName}}</b><br/><br/>الموفر: <b>{{providerName}}</b><br/><br/>يرجى إكمال {{moduleTypeName}} في أقرب وقت ممكن.',
	N'مع تمنياتنا لكم بالتوفيق',GETUTCDATE(),GETUTCDATE())
END
GO



