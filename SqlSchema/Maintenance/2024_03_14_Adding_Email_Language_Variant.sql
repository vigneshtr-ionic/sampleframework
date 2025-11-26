IF NOT EXISTS(	
			    SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id=103
		     )
BEGIN
INSERT INTO Email_Type_Language_Variants
(Email_Type_Id,
Language_Code,
Template_File_Path,
Email_Subject,
Email_Header_Text,
Email_Footer_Text,
Created_On,
Updated_On)
VALUES
(   103,
	'ar',
	'https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ImpersonateUserEmailTemplateArabic.html',
	N'معلومات حول نشاط الحساب الأخير:',
	CONCAT('{{UserName}} ',N'عزيزي') ,
	N'نتمنى لكم تجربة تعليمية ممتعة!',
	GETDATE(),
	GETDATE()
)

END

GO