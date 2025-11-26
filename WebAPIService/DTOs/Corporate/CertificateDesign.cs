using Aspose.Pdf.Text;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Web;
using WebApiService.AppClasses.Helpers;
using System.Text.RegularExpressions;

namespace WebApiService.DTOs.Corporate
{
    public class CertificateDesign
    {
        public int templateId { set; get; }
        public string name { set; get; }    
        public string thumbnailImageUrl { set; get; }
        public string templateUrl { get; set; }
        public string designConfiguration { set; get; } // Will be stringified form of CertificateDesignConfiguration class
        public System.DateTime? updatedOn { get; set; }
    }

    public class CertificateDesignConfiguration
    {
        public string heading { set; get; }
        public string body { set; get; } // Could have placeholders {userName}, {moduleName}, {completionDate}
        public string logoImageUrl { set; get; }
        public string signatureImageUrl { set; get; }
        public string backgroundImageUrl { get; set; }
        public string signingAuthorityName { set; get; }
        public string bodyTextAlignment { set; get; } = Enum.GetName(typeof(HorizontalBodyTextAlignment), HorizontalBodyTextAlignment.center);
        public bool isConfigured { get; set; }
        public bool isConfiguredByBuilder { get; set; }
        public LogoConfiguration logoImageConfiguration { get; set; }
        public ImageConfiguration signatureImageConfiguration { get; set; }
        public ImageConfiguration headerTextConfiguration { get; set; }
        public ImageConfiguration bodyTextConfiguration { get; set; }
        public ImageConfiguration signingAuthorityNameConfiguration { get; set; }
        /// <summary>
        /// Certificate expiry configurations
        /// </summary>
        public ImageConfiguration certificateExpiryConfiguration { get; set; }
        public FontConfiguration fontConfiguration { get; set; } = new FontConfiguration();
        public string uniqueId { get; set; }
        public string dateFormat { get; set; }
        /// <summary>
        /// Flag for certificate expiry enablement
        /// </summary>
        public bool isCertificateExpiryEnabled { get; set; }
        /// <summary>
        /// Certificate expiry text to add in the certificate
        /// </summary>
        public string certificateExpiry { get; set; } = "";


        //Education flow Properties
        public int courseId { get; set; }
        public List<string> grades { get; set; } = new List<string>();

        public Aspose.Pdf.Image getAsposeImageForSignature()
        {
            var ioHelper = AppHelpers.getIoHelper();
            var image = new Aspose.Pdf.Image();
            if (signatureImageUrl.IndexOf(",") > 0)
            {
                signatureImageUrl = signatureImageUrl.Split(',')[1];
                var signatureImageBytes = System.Convert.FromBase64String(signatureImageUrl);
                MemoryStream signatureMs = new MemoryStream(signatureImageBytes);
                image = new Aspose.Pdf.Image { ImageStream = signatureMs };
            }
            else
            {
                var relativePath = ioHelper.getRelativeUrl(signatureImageUrl, true);
                var imagePath = (relativePath.IndexOf("?") > 0) ? relativePath.Substring(0, relativePath.LastIndexOf("?")) : relativePath;
                image = new Aspose.Pdf.Image { ImageStream = ioHelper.getFileAsStream(imagePath, "", true) };
            }
            return image;
        }

        public Aspose.Pdf.Image getAsposeImageForBackground()
        {
            var ioHelper = AppHelpers.getIoHelper();
            var image = new Aspose.Pdf.Image();

            if (backgroundImageUrl.IndexOf(",") > 0)
            {
                backgroundImageUrl = backgroundImageUrl.Split(',')[1];
                var imageBytes = System.Convert.FromBase64String(backgroundImageUrl);
                MemoryStream ms = new MemoryStream(imageBytes);
                image = new Aspose.Pdf.Image { ImageStream = ms };
            }
            else
            {
                var relativePath = ioHelper.getRelativeUrl(backgroundImageUrl, true);
                var imagePath = (relativePath.IndexOf("?") > 0)
                    ? relativePath.Substring(0, relativePath.LastIndexOf("?"))
                    : relativePath;

                image = new Aspose.Pdf.Image
                {
                    ImageStream = ioHelper.getFileAsStream(imagePath, "", true)
                };
            }

            return image;
        }


        public Aspose.Pdf.Image getAsposeImageForLogo()
        {
            var ioHelper = AppHelpers.getIoHelper();
            var image = new Aspose.Pdf.Image();
            if (logoImageUrl.IndexOf(",") > 0)
            {
                logoImageUrl = logoImageUrl.Split(',')[1];
                var signatureImageBytes = System.Convert.FromBase64String(logoImageUrl);
                MemoryStream signatureMs = new MemoryStream(signatureImageBytes);
                image = new Aspose.Pdf.Image { ImageStream = signatureMs };
            }
            else
            {
                var relativePath = ioHelper.getRelativeUrl(logoImageUrl, true);
                var imagePath = (relativePath.IndexOf("?") > 0) ? relativePath.Substring(0, relativePath.LastIndexOf("?")) : relativePath;
                image = new Aspose.Pdf.Image { ImageStream = ioHelper.getFileAsStream(imagePath, "", true) };
            }
            return image;
        }

        public CertificateFontStreams getFontStreams()
        {
            var certificateFonts = new CertificateFontStreams();
            WebClient webClient = new WebClient();
            using (webClient)
            {
                certificateFonts.headingFont = FontRepository.OpenFont(new MemoryStream(webClient.DownloadData(this.fontConfiguration.headingFontUrl)), getFontTypeFromUrl(this.fontConfiguration.headingFontUrl));
                certificateFonts.bodyFont = FontRepository.OpenFont(new MemoryStream(webClient.DownloadData(this.fontConfiguration.bodyFontUrl)), getFontTypeFromUrl(this.fontConfiguration.bodyFontUrl));
                certificateFonts.signatureFont = FontRepository.OpenFont(new MemoryStream(webClient.DownloadData(this.fontConfiguration.signatureFontUrl)), getFontTypeFromUrl(this.fontConfiguration.signatureFontUrl));
                certificateFonts.boldBodyFont=FontRepository.OpenFont(new MemoryStream(webClient.DownloadData(this.fontConfiguration.boldBodyFontUrl)), getFontTypeFromUrl(this.fontConfiguration.boldBodyFontUrl));
                certificateFonts.certificateExpiryFont = FontRepository.OpenFont(new MemoryStream(webClient.DownloadData(this.fontConfiguration.certificateExpiryFontUrl)), getFontTypeFromUrl(this.fontConfiguration.boldBodyFontUrl));
            }
            return certificateFonts;
        }

        private FontTypes getFontTypeFromUrl(string url)
        {
            var extension = Path.GetExtension(url);
            return extension == ".ttf" ? FontTypes.TTF : FontTypes.OTF;
        }

        public string GetDateFormat()
        {
            return !string.IsNullOrEmpty(this.dateFormat) ?  this.dateFormat : "dd MMM,yyyy";
        }

        /// <summary>
        /// Checks if the provided body is an HTML string or not
        /// </summary>
        /// <param name="body"></param>
        /// <returns>Boolean</returns>
        public bool IsHtml(string body)
        {
            Regex tagRegex = new Regex(@"<\s*([^ >]+)[^>]*>.*?<\s*/\s*\1\s*>");
            return tagRegex.IsMatch(body);
        }
    }

    public class CertificateFontStreams
    {
        public Font headingFont { get; set; }
        public Font bodyFont { get; set; }
        public Font signatureFont { get; set; }
        public Font boldBodyFont { get; set; }
        /// <summary>
        /// Certificate expiry font
        /// </summary>
        public Font certificateExpiryFont { get; set; }
    }

    public class ImageConfiguration
    {
        public double left { set; get; }
        public double top { set; get; }
        public double width { get; set; }
        public double height { get; set; }
    }

    public class FontConfiguration
    {
        public string headingFontUrl { get; set; } = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/CertificateTemplates/Fonts/AlexBrush-Regular.ttf";
        public string bodyFontUrl { get; set; } = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/CertificateTemplates/Fonts/JosefinSans-Regular.ttf";
        public string signatureFontUrl { get; set; } = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/CertificateTemplates/Fonts/JosefinSans-Regular.ttf";
        public string boldBodyFontUrl { get; set; } = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/CertificateTemplates/Fonts/JosefinSans-Bold.ttf";
        /// <summary>
        /// Certificate expiry font URL
        /// </summary>
        public string certificateExpiryFontUrl { get; set; } = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/CertificateTemplates/Fonts/JosefinSans-Regular.ttf";
    }

    public class LogoConfiguration : ImageConfiguration
    {
        public double width { get; set; }
        public double height { get; set; }
    }

    public class UserModuleCertificateRequest : CertificateDesignConfiguration
    {
        public string userName { get; set; }
        public string moduleName { get; set; }
        public string completionDate { get; set; }
    }

    public class ModuleTemplatesMapping
    {
        public int moduleType { get; set; }
        public List<int> preferredCertificateDesignIds { get; set; }
    }

    public class CertificateRequestObject
    {
        public int courseId { get; set; }
        public string grade { get; set; }
        public int gradeBookId { get; set; }
    }

    public enum HorizontalBodyTextAlignment
    {
        left = 1,
        center = 2,
        right = 3
    }

    /// <summary>
    /// Holds the extracted text fragments from a PDF document template, 
    /// including body, heading, and signature areas.
    /// </summary>
    public class FragmentsInfo
    {
        /// <summary>
        /// Gets or sets the text fragment representing the certificate body content.
        /// </summary>
        public TextFragment bodyFragment { get; set; }

        /// <summary>
        /// Gets or sets the text fragment representing the certificate heading (title).
        /// </summary>
        public TextFragment headingFragment { get; set; }

        /// <summary>
        /// Gets or sets the text fragment representing the certificate's signing authority or signature section.
        /// </summary>
        public TextFragment signatureFragment { get; set; }
        /// <summary>
        /// Gets or sets the text fragment representing the certificate's expiry content and date.
        /// </summary>
        public TextFragment certificateExpiryFragment { get; set; }
    }

}