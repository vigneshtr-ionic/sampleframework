WITH inserted_certificates AS (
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
        Updated_On,
        Tenant_Id
    )
    SELECT 
        (value->>'certificateType')::INT AS Certificate_Type,
        (value->>'userId')::INT AS User_Id,
        (value->>'issuingAuthority') AS Issuing_Authority,
        (value->>'courseAccreditationName') AS Course_Accreditation_Name,
        (value->>'issuedOn')::TIMESTAMP AS Issued_On,
        (value->>'validUntil')::TIMESTAMP AS Valid_Until,
        (value->>'MetaData') AS MetaData,
        (value->>'certificateImageUrl') AS Certificate_Image_Url,
        (value->>'certificatePDFUrl') AS Certificate_PDF_Url,
        CURRENT_TIMESTAMP AS Updated_On,
        @dbPointer AS Tenant_Id
    FROM json_array_elements(@certificatesJson::json)
    RETURNING User_Certificate_Id
)
SELECT * FROM inserted_certificates;