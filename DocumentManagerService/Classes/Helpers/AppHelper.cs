using System.Web;
using Aspose.Pdf;

namespace DocumentManagerService.Classes.Helpers
{
    public static class AppHelper
    {
        public static bool isCloud = true;
        public static IIoHelper getIOHelper()
        {
            if (isCloud)
                return new CloudHelper();
            else
                return new OnPremiseHelper();
        }

        
       
        public static void ApplyAsposeLicense(string docType)
        {
            switch (docType)
            {
                case "DOC":
                    var docLicence = new Aspose.Words.License();
                    docLicence.SetLicense("Aspose.Total.lic");
                    break;
                case "PDF":
                    var pdfLicence = new License();
                    pdfLicence.SetLicense("Aspose.Total.lic");
                    break;
                case "PPT":
                    var pptLicence = new Aspose.Slides.License();
                    pptLicence.SetLicense("Aspose.Slides.lic");
                    break;

            }
        }


    }
}