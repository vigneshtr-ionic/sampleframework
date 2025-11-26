DELETE FROM Email_Type_Language_Variants WHERE Email_Type_Id = 74 and Language_Code = 'ar'
IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 74 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(
		Email_Type_Id,Language_Code,Template_File_Path,
		Email_Subject,
		Email_Header_Text,
		Email_Footer_Text,
		Created_On,Updated_On
	)
	VALUES 
	(
		74,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/SurveyReminder.html',
		N'تذكير للإكمال {{evaluationName}}',
		N'عزيزي/ عزيزتي {{evaluatorName}}،<br/><br/>نود تذكيرك بإكمال الإستطلاع الرأي بإسم  <b>{{evaluationName}}</b> قبل {{evaluationDueDate}}.<br/><br/>في حال وجود أي إستفسار، يرجى التواصل مع أكاديمية المجدوعي موتورز.',
		N'مع تمنياتنا لكم بالتوفيق، <br/><br/>أكاديمية المجدوعي موتورز',
		GETUTCDATE(),GETUTCDATE()
	)
END
GO