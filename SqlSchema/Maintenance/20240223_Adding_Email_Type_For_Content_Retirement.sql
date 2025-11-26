IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 101)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		101,
		'Trainer - A {term_module_1} is retired or is nearing retirement',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ContentRetirement-trainer.html',
		'trainerDisplayName,moduleTerminology,modulesTerminology,journeyTerminology,learnersTerminology',
		'A {{moduleTerminology}} is retired or is nearing retirement',
		N'<tr align="center" style="display: block; height: 44px"><td align="center" style="font-weight: bold; font-size: 22px">Retiring {{modulesTerminology}}</td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px; font-weight: normal; display: block">&emsp;&emsp;&emsp;Hey {{trainerDisplayName}}, The following retiring/retired {{modulesTerminology}} are a part of certain {{journeyTerminology}}/collections created by you. To ensure continuous learning for your {{learnersTerminology}}, please consider adding replacements for these {{modulesTerminology}}.</td></tr>',
		' ',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		'{"timerConfig": "* * * * 1","category":"{term_mooc_module_1}","categoryOrder":50,"toIncludeMandatoryModules": false, "moduleTypes": [], "enrollmentTypes": [],"managerTypesToCc": [],"toIncludeModuleTypes": false,"toIncludeEnrollmentTypes": false}',
		N'{"Email_Type_Description":{}}'
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 101)
BEGIN
	INSERT INTO Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
	VALUES
	(
		101,
		1,
		1,
		null,
		'A {{moduleTerminology}} is retired or is nearing retirement',
		'<tr align="center" style="display: block; height: 44px"><td align="center" style="font-weight: bold; font-size: 22px">Retiring {{modulesTerminology}}</td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px; font-weight: normal; display: block">&emsp;&emsp;&emsp;Hey {{trainerDisplayName}}, The following retiring/retired {{modulesTerminology}} are a part of certain {{journeyTerminology}}/collections created by you. To ensure continuous learning for your {{learnersTerminology}}, please consider adding replacements for these {{modulesTerminology}}.</td></tr>',
		' ',
		'',
		GETUTCDATE()
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM Constants_Email_Types WHERE Email_Type_Id = 102)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
		102,
		'Admin - A {term_module_1} is retired or is nearing retirement',
		'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ContentRetirement-admin.html',
		'adminDisplayName,modulesTerminology,moduleTerminology,contentRetirementScreenUrl',
		'A {{moduleTerminology}} is retired or is nearing retirement',
		N'<tr align="center" style="display: block; height: 60px"><td align="center" style="font-weight: bold; font-size: 22px">Retiring {{modulesTerminology}}</td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px; font-weight: normal; display: block">&emsp;&emsp;&emsp;Hey {{adminDisplayName}}, One or more of your {{modulesTerminology}} are set to be retired. Please visit the Manage Content page for full details.</td></tr><tr height="80px"><td align="start"></td></tr><tr><td align="center"><a class="primary-button" href="{{contentRetirementScreenUrl}}">View Dashboard</a></td></tr>',
		' ',
		'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png',
		'{"timerConfig": "* * * * 1","category":"{term_mooc_module_1}","categoryOrder":50,"toIncludeMandatoryModules": false, "moduleTypes": [], "enrollmentTypes": [],"managerTypesToCc": [],"toIncludeModuleTypes": false,"toIncludeEnrollmentTypes": false}',
		N'{"Email_Type_Description":{}}'
	)
END
GO

IF NOT EXISTS (SELECT 1 FROM Client_Email_Settings WHERE Email_Type_Id = 102)
BEGIN
	INSERT INTO Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
	VALUES
	(
		102,
		1,
		1,
		null,
		'A {{moduleTerminology}} is retired or is nearing retirement',
		'<tr align="center" style="display: block; height: 60px"><td align="center" style="font-weight: bold; font-size: 22px">Retiring {{modulesTerminology}}</td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px; font-weight: normal; display: block">&emsp;&emsp;&emsp;Hey {{adminDisplayName}}, One or more of your {{modulesTerminology}} are set to be retired. Please visit the Manage Content page for full details.</td></tr><tr height="80px"><td align="start"></td></tr><tr><td align="center"><a class="primary-button" href="{{contentRetirementScreenUrl}}">View Dashboard</a></td></tr>',
		' ',
		'',
		GETUTCDATE()
	)
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 101 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(101,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ContentRetirement-trainer.html',
	N'أ {{moduleTerminology}} متقاعد أو على وشك التقاعد',
	N'<tr align="center" style="display: block; height: 44px"><td align="center" style="font-weight:old;font-size: 22px">إيقاف {{modulesTerminology}}</ td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px;font-weight:normal;display:block">&emsp;&emsp;&emsp;مرحبًا {{trainerDisplayName}}، يعد المتقاعدون/المتقاعدون {{modulesTerminology}} جزءًا من {{journeyTerminology}}/مجموعات محددة أنشأتها أنت. لضمان التعلم المستمر للمتعلمين، يرجى التفكير في إضافة بدائل لهذه {{modulesTerminology}}.</td></tr>',
	N'',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 102 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(102,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/ContentRetirement-admin.html',
	N'أ {{moduleTerminology}} متقاعد أو على وشك التقاعد',
	N'<tr align="center" style="display: block; height: 60px"><td align="center" style="font-weight:old;font-size: 22px">إيقاف {{modulesTerminology}}</ td></tr><tr style="display: block; height: 60px"><td style="font-size: 14px;font-weight:normal;display:block">&emsp;&emsp;&emsp;مرحبًا {{adminDisplayName}}، واحد تم تعيين أو أكثر من {{modulesTerminology}} على التقاعد. يرجى زيارة صفحة إدارة المحتوى للحصول على التفاصيل الكاملة.</td></tr><tr height="80px"><td align="start"></td></tr><tr><td align=" center"><a class="primary-button" href="{{contentRetirementScreenUrl}}">عرض لوحة التحكم</a></td></tr>',
	N'',GETUTCDATE(),GETUTCDATE())
END
GO