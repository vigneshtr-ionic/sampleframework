using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.DTOs.Corporate
{
    public class UserCertificateModel
    {
        public int userCertificateId { get; set; }
        public int userId { get; set; }
        public int certificateType { get; set; }
        public int? certificateEntityId { get; set; }
        public string certificateImageUrl { get; set; }
        public string certificatePDFUrl { get; set; }
        public string issuingAuthority { get; set; } = "";
        public string courseAccreditationName { get; set; }
        public DateTime? issuedOn { get; set; }
        public DateTime? validUntil { get; set; }
        public string MetaData { get; set; }
        public string filePath { get; set; }

        public bool isNew() {
            return userCertificateId == 0;
        }
        public bool isModuleType() {
            return this.certificateType == (int)UserCertificateTypes.INTERNAL_MODULE;
        }

        public UserCertificateURLModel persistCertificateImageAndPDF(string dbPointer, MemoryStream pdfOrImageFileStream = null, string fileExtension = "")
        {
            UserCertificateURLModel certificateUrlObj = new UserCertificateURLModel();
            if (pdfOrImageFileStream != null && pdfOrImageFileStream.Length > 0)
            {
                if (!string.IsNullOrEmpty(fileExtension) && fileExtension.ToLower() == "pdf")
                {
                    certificateUrlObj = getCertificateUrlFromPDF(pdfOrImageFileStream, dbPointer);
                } else
                {
                    byte[] bytes = pdfOrImageFileStream.ToArray();
                    string base64 = Convert.ToBase64String(bytes);
                    certificateUrlObj = getCertificateUrl(base64, dbPointer);
                }
            }

            return certificateUrlObj;
        }

        private UserCertificateURLModel getCertificateUrlFromPDF(MemoryStream pdfStream, string dbPointer)
        {
            UserCertificateURLModel url = new UserCertificateURLModel();
            var ioHelper = AppHelpers.getIoHelper();
            string fileName = AppHelpers.Slugify(Guid.NewGuid().ToString());
            string imageFileName = $"{fileName}.jpg";
            string pdfFileName = $"{fileName}.pdf";
            string folderName = $"Certificates/{dbPointer.ToLower()}";
            url.CertificatePDFUrl = ioHelper.saveFile($@"{folderName}/{pdfFileName}", pdfStream, MimeMapping.GetMimeMapping(pdfFileName), false);

            // PDF to JPEG conversion
            var Img = PDFHelper.convertPdfToImageStream(pdfStream, fileName);

            url.CertificateImageUrl = ioHelper.saveFile($@"{folderName}/{imageFileName}", Img.imageStream, MimeMapping.GetMimeMapping(imageFileName), false);
            Img.imageStream.Close();
            if (File.Exists(Img.temporaryFilePath))
            {
                File.Delete(Img.temporaryFilePath);
            }
            return url;
        }

        private UserCertificateURLModel getCertificateUrl(string certificateImageUrl, string dbPointer)
        {
            UserCertificateURLModel url = new UserCertificateURLModel();
            if (String.IsNullOrEmpty(certificateImageUrl))
            {
                return url;
            }
            string fileName = AppHelpers.Slugify(Guid.NewGuid().ToString());
            string imageFileName = $"{fileName}.jpg";
            string pdfFileName = $"{fileName}.pdf";
            string folderName = $"Certificates/{dbPointer.ToLower()}";

            string imageUrlFromBase64 = AppHelpers.saveDataUriToFile(certificateImageUrl, folderName, new Size(0, 0), imageFileName); //Size(0,0) will save the image in original size
            url.CertificateImageUrl = imageUrlFromBase64;

            // JPEG to PDF conversion
            var pdfOutStream = PDFHelper.convertImageToPDFStream(certificateImageUrl);

            var ioHelper = AppHelpers.getIoHelper();
            string pdfFilePath = ioHelper.saveFile($@"{folderName}/{pdfFileName}", pdfOutStream, MimeMapping.GetMimeMapping(pdfFileName), false);
            pdfOutStream.Close();

            url.CertificatePDFUrl = pdfFilePath;

            return url;
        }
    }

    public class UserCertificateWithEmail : UserCertificateModel
    {
        public string userName { get; set; }
        public string userEmail { get; set; }
        public int excelImportStatus { get; set; }

        public int GetUniqueHashCodeForCertificate() //Method for differentiating each individual certificate
        {
            return string.Format("{0}_{1}_{2}_{3}_{4}_{5}_{6}", userId, userEmail, courseAccreditationName, issuingAuthority, validUntil,issuedOn, filePath).GetHashCode();

        }
    }

    public static class UserCertificateExcelColumns
    {
        public static string UserName { get { return "User Id"; } }
        public static string Email { get { return "Email"; } }
        public static string Accreditation {get { return "Accreditation"; } }
        public static string AccreditationAuthority { get { return "Issuing Authority"; } }
        public static string IssuedOn { get { return "Issued On (MM-dd-yyyy)"; } }
        public static string ValidTill { get { return "Valid Until (MM-dd-yyyy)"; } }
        public static string FilePath { get { return "File Path"; } }
    }

    public class UserCertificateExportRequest
    {
        public string fileName { get; set; }
        public string workSheetName { get; set; }
        public int timeZoneOffsetInMins { get; set; }
        public string udfFilterCriteria { get; set; }
        public string certificateType { get; set; }
        public string issuedBy { get; set; }
        public string issuedOn { get; set; }
        public string validUntil { get; set; }
        public string searchText { get; set; }
        public string emailSearch { get; set; }
        public string userIdSearch { get; set; }
        public string firstNameSearch { get; set; }
        public string lastNameSearch { get; set; }
        public string uniqueIdSearch { get; set; }
    }
    public class UserCertificateURLModel
    {
        public string CertificatePDFUrl { get; set; } = "";
        public string CertificateImageUrl { get; set; } = "";
    }

    public class ModuleUserCompletion 
    {
        public int moduleId { get; set; }
        public DateTime completedOn { get; set; }
        public string moduleName { get; set; } 
        public string metaData { get; set; }
    }

    public class EntityModuleUserCompletion {
        public int entityId { get; set; }
        public DateTime completedOn { get; set; }
        public string entityName { get; set; }
        public string metaData { get; set; }
        public int entityType { get; set; }
    }

    public class InternalModuleUserCompletion {
        public string firstName { get; set; }
        public string lastName { get; set; }
        public int moduleType { get; set; }
        public DateTime? completedOn { get; set; }
        public string moduleName { get; set; }
        public string metaData { get; set; }
    }

    public class LearnerEntityCompletion {
        public string userFirstName { get; set; } = string.Empty;
        public string userLastName { get; set; } = string.Empty;
        public string userName { get; set; } = string.Empty;
        public DateTime? completedOn { get; set; }
        public int userId { get; set; }
    }

    public enum UserCertificateImportStatus
    {
        SUCCESS=1,
        DUPLICATE_FOUND=2,
        INVALID_INPUT=3
    }
    public enum UserCertificateImportFileErrorCode
    {
        INVALID_FILE_PATH=1,
        INVALID_DATE=2,
        ASSET_FILE_MISSING=3,
        INVALID_TEMPLATE=4,
        INVALID_FORMAT=5
    }
}