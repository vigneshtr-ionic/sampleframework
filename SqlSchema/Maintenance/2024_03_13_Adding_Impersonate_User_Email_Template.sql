IF NOT EXISTS(	
			    SELECT * FROM Constants_Email_Types WHERE Email_Type_Id=103
		     )
BEGIN
INSERT INTO Constants_Email_Types 
(
    Email_Type_Id,
    Email_Type_Description,
    Template_File_Path,
    Email_Placeholders,
    Email_Subject,
    Email_Header_Text,
    Email_Footer_Text,
    Email_Footer_Image
) 
VALUES 
(
    103,
    'Impersonate User',
    'https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ImpersonateUserEmail.html',
    'userName,superAdminName,superAdminEmail,organisationName',
    'Information Regarding Recent Account Activity',
    'Dear {{UserName}}',
    '<p>Happy learning!</p>',
    'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png'
)

END

GO