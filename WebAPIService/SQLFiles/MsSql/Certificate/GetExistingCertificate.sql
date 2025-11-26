SELECT 
Certificate_PDF_Url as CertificatePDFUrl,
Certificate_Image_Url as CertificateImageUrl
FROM User_Certificates 
WHERE 
User_Id = @userId 
AND Certificate_Entity_Id = @certificateEntityId 
AND Certificate_Type = @certificateType