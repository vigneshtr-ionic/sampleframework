INSERT INTO
    User_Certificates (
        Certificate_Type,
        Certificate_Entity_Id,
        User_Id,
        Issued_On,
        Certificate_Image_Url,
        Certificate_PDF_Url,
        Updated_On,
        Issuing_Authority,
        Course_Accreditation_Name,
        MetaData
    )
SELECT
    Certificate_Type,
    Certificate_Entity_Id,
    User_Id,
    Issued_On,
    Certificate_Image_Url,
    Certificate_PDF_Url,
    GETUTCDATE() AS Updated_On,
    'disprz-platform' AS Issuing_Authority,
    '' AS Course_Accreditation_Name,
    '' AS MetaData
FROM
    OPENJSON(@userCertificateList) WITH (
        Certificate_Type INT '$.certificateType',
        User_Id INT '$.userId',
        Issued_On DATETIME2 '$.issuedOn',
        Certificate_Image_Url NVARCHAR(max) '$.certificateImageUrl',
        Certificate_PDF_Url NVARCHAR(max) '$.certificatePDFUrl',
        Certificate_Entity_Id INT '$.certificateEntityId'
    ) AS jv
WHERE
    NOT EXISTS (
        SELECT
            1
        FROM
            User_Certificates uc
        WHERE
            uc.User_Id = jv.User_Id
            AND uc.Certificate_Type = jv.Certificate_Type
            AND uc.Certificate_Entity_Id = jv.Certificate_Entity_Id
    )