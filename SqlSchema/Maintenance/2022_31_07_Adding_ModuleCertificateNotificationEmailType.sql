IF NOT EXISTS (Select Email_Type_Id From constants_Email_Types where Email_Type_Id = 91)
BEGIN
    Insert Into constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
    Values(91,
    '{term_selfpaced_module_1} completion',
    'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/ModuleCompletionCertificate.html',
    'moduleName,moduleTerminology,moduleCompletionDate,userFullName',
    'Completion Certificate for {{moduleName}}',
    'Dear {{userFullName}},<br/><br/>',
    '<br/><br/><b>All the best,</b><br/> Administrator<br/><br/>',
    'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
    '{"category":"Issue Certificates as attachments", "categoryOrder": 51}',
    NULL
    )
END
GO