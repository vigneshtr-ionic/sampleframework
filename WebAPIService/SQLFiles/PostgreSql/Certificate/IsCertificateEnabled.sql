DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS isCertificateAvailable;

CREATE TEMP TABLE tblParams AS
    SELECT
        @certificateType AS certificateType,
        @courseId AS courseId;

CREATE TEMP TABLE isCertificateAvailable (
    isCertificateAvailable BOOLEAN
);

DO $$
DECLARE
    moduleCertificate CONSTANT INT := 1;
    journeyCertificate CONSTANT INT := 3;
    ojtCertificate CONSTANT INT := 4;
BEGIN

    IF (SELECT certificateType FROM tblParams) = moduleCertificate THEN
        INSERT INTO isCertificateAvailable (isCertificateAvailable)
        SELECT
            COALESCE(
                (Module_Metadata->> 'isCertificateAvailable')::BOOLEAN,
                FALSE
            )
        FROM Modules
        WHERE Module_Id = (SELECT courseId FROM tblParams)
          AND Module_Metadata IS JSON;

    ELSEIF (SELECT certificateType FROM tblParams) = journeyCertificate THEN
        INSERT INTO isCertificateAvailable (isCertificateAvailable)
        SELECT
            COALESCE(
                (Journey_MetaData->> 'isCertificateAvailable'):: BOOLEAN,
                FALSE
            )
        FROM Learner_Journeys
        WHERE Journey_Id = (SELECT courseId FROM tblParams)
          AND Journey_MetaData IS JSON;

    ELSEIF (SELECT certificateType FROM tblParams) = ojtCertificate THEN
        INSERT INTO isCertificateAvailable (isCertificateAvailable)
        SELECT
            COALESCE(
                (OJT_Meta_Data->> 'isCertificateEnabled')::BOOLEAN,
                FALSE
            )
        FROM OJT
        WHERE OJT_Id = (SELECT courseId FROM tblParams)
          AND OJT_Meta_Data IS JSON;

    END IF;
END $$;

SELECT * FROM isCertificateAvailable;