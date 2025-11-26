Utils.namespace("Skilltron.model");

Skilltron.model.UserCertificate = (function () {
    var UserCertificateClass = function (certificateData) {
        certificateData = certificateData || {};
        this.userCertificateId = certificateData.userCertificateId || 0;
        this.userId = certificateData.userId || 0;
        this.userName = certificateData.userName || "";
        this.userEmail = certificateData.userEmail || "";
        this.certificateType = certificateData.certificateType || 0;
        this.certificateImageUrl = certificateData.certificateImageUrl || "";
        this.certificatePDFUrl = certificateData.certificatePDFUrl || "";
        this.certificateEntityId = certificateData.certificateEntityId || 0;
        this.issuingAuthority = certificateData.issuingAuthority || "";
        this.courseAccreditationName =
            certificateData.courseAccreditationName || "";
        this.issuedOn = certificateData.issuedOn
            ? moment(certificateData.issuedOn)
            : null;
        this.validUntil = certificateData.validUntil
            ? moment(certificateData.validUntil)
            : null;
        this.metaData =
            typeof certificateData.metaData === "string" &&
            certificateData.metaData.length > 0
                ? JSON.parse(certificateData.metaData)
                : "";
        this.excelImportStatus = certificateData.excelImportStatus || 0;
        this.filePath = certificateData.filePath || "";
    };
    Utils.extend(UserCertificateClass.prototype, {
        isNew: function () {
            return this.userCertificateId === 0;
        },
        getUserCertificateId: function () {
            return this.userCertificateId;
        },
        getUserId: function () {
            return this.userId;
        },
        getCertificateType: function () {
            return this.certificateType;
        },
        getCertificateTypeAsText: function () {
            switch (this.certificateType) {
                case 1:
                    return S.getLocaleText("learnerCertificates.filterOptions.internal");
                case 2:
                    return S.getLocaleText("learnerCertificates.filterOptions.external");
                default:
                    return "-";
            }
        },
        getImageUrl: function () {
            return this.certificateImageUrl;
        },
        getPDFUrl: function () {
            return this.certificatePDFUrl;
        },
        getCertificateEntityId: function () {
            return this.certificateEntityId;
        },
        getIssuingAuthority: function () {
            return this.issuingAuthority;
        },
        getCourseAccreditationName: function () {
            return this.courseAccreditationName;
        },
        getIssuedOn: function () {
            return this.issuedOn;
        },
        getValidUntil: function () {
            return this.validUntil;
        },
        getMetaData: function () {
            return this.metaData;
        },
    });
    UserCertificateClass.CertificateTypes = {
        INTERNAL: 1,
        EXTERNAL: 2,
        JOURNEY: 3,
        OJT: 4,
    };
    UserCertificateClass.ExcelImportStatus = {
        SUCCESS: 1,
        DUPLICATE_FOUND: 2,
        INVALID_INPUT: 3,
    };
    UserCertificateClass.getDefaultIssuingAuthority = function () {
        return "Disprz";
    };
    UserCertificateClass.DisprzAuthorityId = "disprz-platform";
    return UserCertificateClass;
})();

module.exports = Skilltron.model.UserCertificate;
