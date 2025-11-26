IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 14 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(14,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'رمز التحقق الخاص بك',N'عزيزي / عزيزتي ؛ {{firstName}} {{lastName}}<br /><br />يرجى العثور على رمز التحقق الخاص بك أدناه :<br /><br /><b>{{verificationCode}}</b><br/><br/>الرجاء نسخ هذا الرمز ولصقه في صفحة التسجيل الخاصة بك.',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 18 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(18,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'اسم المستخدم الخاص بك',N'عزيزي/ عزيزتي {{firstName}} {{lastName}}<br /><br />لقد طلبت إعادة إرسال بيانات تسجيلك عبر البريد الإلكتروني. ستجد أدناه اسم المستخدم الخاص بك للدخول:<br /><br /> اسم المستخدم : {{userName}} ',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 19 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(19,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/PasswordResetLinkEmail.html',
	N'إعادة تعيين كلمة السر الخاصة بك',N'عزيزي/ عزيزتي {{firstName}} {{lastName}}<br /><br />هل نسيت كلمة المرور ؟ اضغط على الرابط لإنشاء كلمة مرور جديدة. اضغط <a href="{{passwordResetLink}}">هنا<a/><br /><br /> يرجى الانتباه بأن صلاحية الرابط ستنتهي خلال 30 دقيقة. إذا لم تتمكن من فتح الرابط , انسخه ثم الصقه في علامة تبويب جديدة .',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 75 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(75,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'تم اصدارهوية مستخدم جديدة لك على المنصة',N'عزيزي/ عزيزتي {{FirstName}} {{LastName}}<br/><br/> قام مسؤول منصَة التعليم الخاصة بك بإصدار هوية مستخدم جديدة لك .<br/><br/> اسم المستخدم الجديد الخاص بك: {{newUserName}}<br/><br/>نتمنى منك الاستمرار في التعلم عبر المنصة باستخدام المستخدم الجديد الخاص بك {{newUserName}} وكلمة المرور الحالية. اسم المستخدم السابق لم يعد فعال على المنصة. إذا واجهتك مشكلة او كان لديك استفسار، نرجو التواصل مع مسئول المنصة.',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO

IF NOT EXISTS (SELECT * FROM Email_Type_Language_Variants WHERE Email_Type_Id = 88 and Language_Code = 'ar')
BEGIN
INSERT INTO Email_Type_Language_Variants
	(Email_Type_Id,Language_Code,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Created_On,Updated_On)
	VALUES 
	(88,'ar','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/lang/ar/NewUserWelcomeEmail.html',
	N'لا تفوت فرصة التعلم!',N'عزيزي/ عزيزتي {{firstName}} {{lastName}} <br/><br/>لم تقم بالدخول الى المنصة بعد. يوجد حاليا {{activeUserCount}} مستخدم نشط يستفيد من هذه المنصة التعليمية. تحتوي المنصة على العديد من المميزات الجديدة التي ستساعدك على زيادة التعلم وابقائك على تواصل مع فريقك و رؤسائك . لا تفوت متعة التعلم ! 
يمكنك تحديث صورة ملفك الشخصي الخاص بك بالنقر على اسمك الشخصى في الشريط العلوي في أي وقت<br/><br/>اسم المستخدم الخاصة بك على المنصة هو : {{userName}}<br/><br/>اولا، يرجى تعيين كلمة مرور عن طريق الدخول على هذا <a href="{{firstTimePasswordResetLink}}">الرابط<a/> <br/><br/>ملاحظة :ستنتهي صلاحية الرابط خلال 24 ساعة .يمكن استخدام الرابط مرة واحدة فقط<br/><br/>يمكن تنزيل تطبيق الهاتف المحمول الخاص بالمنصة من خلال  
<a href="{{clientAndroidAppUrl}}">( جوجل بلاي )<a/>',
	N'مع تمنياتنا لكم بالتوفيق ',GETUTCDATE(),GETUTCDATE())
END
GO
