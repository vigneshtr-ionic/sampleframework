IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 26 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(26,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'لقد تم الغاء مجموعة الدورة التدريبية',N'عزيزي/ عزيزتي {{learnerFirstName}} {{learnerLastName}}<br /><br />لقد تم إلغاء المجموعة المشاركة في البرنامج التدريبي : "{{classroomModuleName}}" والذي تم تسجيلك فيه سابقاً كمدرب.',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 30 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(30,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/outlook/ClassroomParticipantsNotification.html',
	N'لقد تم الغاء مجموعة البرنامج التدريبى للمدرب',N'عزيزي/ عزيزتي {{learnerFirstName}} {{learnerLastName}}<br /><br />لقد تم إلغاء المجموعة المشاركة في البرنامج التدريبي : "{{classroomModuleName}}" والذي تم تسجيلك فيه سابقاً كمدرب.',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO