DECLARE @TempCertificates TABLE (User_Certificate_Id INT)
INSERT INTO User_Certificates (
Certificate_Type,
User_Id,
Issuing_Authority,
Course_Accreditation_Name,
Issued_On,
Valid_Until,
MetaData,
Certificate_Image_Url,
Certificate_PDF_Url,
Updated_On
)
OUTPUT inserted.User_Certificate_Id INTO @TempCertificates
SELECT 
CAST(JSON_VALUE(value,'$.certificateType') AS INT) Certificate_Type,
CAST(JSON_VALUE(value,'$.userId') AS INT) User_Id,
CAST(JSON_VALUE(value,'$.issuingAuthority') AS NVARCHAR(500)) Issuing_Authority,
CAST(JSON_VALUE(value,'$.courseAccreditationName') AS NVARCHAR(500)) Course_Accreditation_Name,
CAST(JSON_VALUE(value,'$.issuedOn') AS DATETIME2) Issued_On,
CAST(JSON_VALUE(value,'$.validUntil') AS DATETIME2) Valid_Until,
CAST(JSON_VALUE(value,'$.MetaData') AS NVARCHAR(max)) MetaData,
CAST(JSON_VALUE(value,'$.certificateImageUrl') AS NVARCHAR(max)) Certificate_Image_Url,
CAST(JSON_VALUE(value,'$.certificatePDFUrl') AS NVARCHAR(max)) Certificate_PDF_Url,
GETDATE() AS Updated_On
FROM OPENJSON(@certificatesJson);
SELECT * FROM @TempCertificates;