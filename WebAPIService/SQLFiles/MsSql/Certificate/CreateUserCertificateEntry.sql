IF NOT EXISTS
(select 1 from User_Certificates 
where User_Id = @userId AND 
Certificate_Type = @certificateType AND 
Certificate_Entity_Id = @moduleId)
BEGIN
INSERT INTO User_Certificates 
(User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, 
    Course_Accreditation_Name, Issued_On, Updated_On, MetaData, Certificate_PDF_Url, Valid_Until) 
values 
(@userId, @certificateType, @moduleId, @certificateImageUrl, @issuingAuthority, 
    @courseAccreditationName, @issuedOn, @updatedOn, @metaData, @certificatePDFUrl, @validUntil)
END