DECLARE @moduleCertificate INT = 1;
DECLARE @journeyCertificate INT = 3;
DECLARE @ojtCertificate INT = 4;
IF @certificateType = @moduleCertificate
BEGIN
    SELECT
        ISNULL(
            CAST(
                JSON_Value(Module_Metadata, '$.isCertificateAvailable') AS bit
            ),
            Cast(0 AS bit)
        )
    FROM
        Modules
    WHERE
        Module_Id = @courseId
        AND ISJSON(Module_Metadata) > 0
END

ELSE IF @certificateType = @journeyCertificate
BEGIN
    SELECT
        ISNULL(
            CAST(
                JSON_Value(Journey_MetaData, '$.isCertificateAvailable') AS bit
            ),
            Cast(0 AS bit)
        )
    FROM
        Learner_Journeys
    WHERE
        Journey_Id = @courseId
        AND ISJSON(Journey_MetaData) > 0
    END

ELSE IF @certificateType = @ojtCertificate
BEGIN
    SELECT
        ISNULL(
            Cast(
                JSON_Value(OJT_Meta_Data, '$.isCertificateEnabled') AS bit
            ),
            Cast(0 AS bit)
        )
    FROM
        OJT
    WHERE
        OJT_Id = @courseId
        AND ISJSON(OJT_Meta_Data) > 0
END