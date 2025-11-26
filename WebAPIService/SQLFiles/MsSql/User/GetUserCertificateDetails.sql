DECLARE @isTimePeriodFilterApplied bit  = CASE WHEN @fromTimePeriod IS NOT NULL AND @toTimePeriod IS NOT NULL THEN 1 ELSE 0 END
SELECT 
    User_Certificate_Id as userCertificateId, 
    User_Id as userId, 
    Certificate_Type as certificateType, 
    Certificate_Entity_Id as certificateEntityId, 
    Certificate_Image_Url as certificateImageUrl, 
    Certificate_PDF_Url as certificatePDFUrl,
    Issuing_Authority as issuingAuthority,
    Course_Accreditation_Name as courseAccreditationName,
    Issued_On as issuedOn,
    Valid_Until as validUntil
FROM User_Certificates 
WHERE 
    User_Id = @userId
    AND (@certificateType IS NULL OR Certificate_Type = @certificateType)
    AND (@isTimePeriodFilterApplied = 0 OR (Issued_On > @fromTimePeriod AND Issued_On < @toTimePeriod));