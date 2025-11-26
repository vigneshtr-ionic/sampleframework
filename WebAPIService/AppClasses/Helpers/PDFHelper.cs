using Aspose.Pdf;
using Aspose.Pdf.Devices;
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

namespace WebApiService.AppClasses.Helpers
{
    public static class PDFHelper
    {
        public static Stream convertImageToPDFStream(string imgAsBase64)
        {
            License pdflicense = new License();
            pdflicense.SetLicense("Aspose.Pdf.lic");
            Document pdfDocument = new Document();
            var imgData = Convert.FromBase64String(imgAsBase64.Replace("data:image/png;base64,", ""));
            var ms = new MemoryStream(imgData);
            var imageStream = new MemoryStream();
            var pdfOutStream = new MemoryStream();
            System.Drawing.Image img = new Bitmap(ms);
            using (Bitmap b = new Bitmap(img.Width, img.Height))
            {
                using (Graphics g = Graphics.FromImage(b))
                {
                    g.Clear(System.Drawing.Color.White);
                    g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
                    g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
                    g.DrawImage(img, 0, 0, img.Width, img.Height);
                }

                b.Save(imageStream, ImageFormat.Jpeg);
            }
            Page page = pdfDocument.Pages.Add();
            page.PageInfo.Margin.Bottom = 0;
            page.PageInfo.Margin.Top = 0;
            page.PageInfo.Margin.Left = 0;
            page.PageInfo.Margin.Right = 0;
            page.SetPageSize(img.Width, img.Height);

            Aspose.Pdf.Image imageObject = new Aspose.Pdf.Image() { ImageStream = imageStream };
            page.Paragraphs.Add(imageObject);

            pdfDocument.Save(pdfOutStream, SaveFormat.Pdf);
            return pdfOutStream;
        }
        public static dynamic convertPdfToImageStream(Stream pdfStream, string certificateName)
        {
            License pdflicense = new License();
            pdflicense.SetLicense("Aspose.Pdf.lic");
            var savedFileStream = new MemoryStream();
            var fileName = $"{certificateName.Replace(" ", "")}.jpg";
            Document pdfDocument = new Document(pdfStream);
            var temporaryPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "FFmpegTemp/Certificate_images");
            if (!Directory.Exists(temporaryPath))
            {
                Directory.CreateDirectory(temporaryPath);
            }
            var temporaryFilePath = $"{temporaryPath}/{fileName}";
            using (FileStream imageStream = new FileStream(temporaryFilePath, FileMode.Create))
            {
                // Create JPEG device with specified attributes
                // Width, Height, Resolution, Quality
                // Quality [0-100], 100 is Maximum
                // Create Resolution object
                Resolution resolution = new Resolution(300);

                // JpegDevice jpegDevice = new JpegDevice(500, 700, resolution, 100);
                JpegDevice jpegDevice = new JpegDevice(resolution, 100);

                // Convert a particular page and save the image to stream
                // Pages[1] Index starts with 1
                jpegDevice.Process(pdfDocument.Pages[1], imageStream);

                // Close stream
                imageStream.Close();

                return new
                {
                    imageStream = File.Open(temporaryFilePath, FileMode.Open),
                    temporaryFilePath = temporaryFilePath
                };
            }
        }
    }
}