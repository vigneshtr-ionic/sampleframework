using Aspose.Pdf;
using Aspose.Pdf.Text;
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Text;
using System.Web;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Observables
{
    public class Certificate : ICertificate
    {
        /// <inheritdoc/>
        /// <summary>
        /// Generates a certificate as a PDF stream based on the provided design configuration.
        /// It checks whether to use the builder version or default version based on user settings.
        /// </summary>
        /// <param name="certificateDesignConfiguration">The certificate design configuration containing text, fonts, and images.</param>
        /// <param name="certificateDesign">The certificate design which includes the template URL and design layout.</param>
        /// <param name="dbPointer">A pointer or connection string used to fetch user-specific configuration from the database.</param>
        /// <returns>A stream containing the generated PDF certificate.</returns>
        public Stream generateCertificateForADesignConfiguration(CertificateDesignConfiguration certificateDesignConfiguration, CertificateDesign certificateDesign, string dbPointer)
        {
            var Db = new Skilltron_ClientConnection(dbPointer);
            var certificateConfig = DBEntityHelper.getUserCertificateConfiguration(Db);
            Stream certificateStream;
            if (certificateConfig != null && certificateConfig.EnableCertificateBuilder && certificateDesignConfiguration.isConfiguredByBuilder)
            {
                certificateStream = generateCertificateForADesignConfigurationForBuilder(certificateDesignConfiguration, certificateDesign);
            }
            else
            {
                certificateStream = generateCertificateForADesignConfigurationForDefault(certificateDesignConfiguration, certificateDesign);
            }
            return certificateStream;
        }

        /// <summary>
        /// Generates a default certificate PDF stream using the specified configuration and design (non-builder mode).
        /// </summary>
        /// <param name="certificateDesignConfiguration">The configuration data for layout, text, fonts, and images.</param>
        /// <param name="certificateDesign">The design template used for the certificate.</param>
        /// <returns>A stream containing the generated PDF certificate, or null if an error occurs.</returns>
        public Stream generateCertificateForADesignConfigurationForDefault(CertificateDesignConfiguration certificateDesignConfiguration, CertificateDesign certificateDesign)
        {
            try
            {
                Document doc = InitializePdfDocument(certificateDesign);
                if (doc == null) return null;

                var fragmentsInfo = ExtractTextFragments(doc);
                if (fragmentsInfo == null) return null;

                var fontStreams = certificateDesignConfiguration.getFontStreams();
                Page pdfPage = (Page)doc.Pages[1];

                AddUniqueIdToPdf(pdfPage, certificateDesignConfiguration.uniqueId);

                var bodyInfo = ProcessBodyText(pdfPage, certificateDesignConfiguration, fragmentsInfo.bodyFragment, fontStreams, false);

                var headingFragment = ProcessHeadingText(certificateDesignConfiguration, fragmentsInfo.headingFragment, fontStreams);
                var signatureFragment = ProcessSignatureText(certificateDesignConfiguration, fragmentsInfo.signatureFragment, fontStreams, false);

                // Clear original text
                fragmentsInfo.bodyFragment.Text = String.Empty;

                AddImagesToDocument(doc, certificateDesignConfiguration, false);

                PositionTextElements(pdfPage, certificateDesignConfiguration, fragmentsInfo, bodyInfo.bodyParagraph, bodyInfo.noOfLines, bodyInfo.isHtmlBody, headingFragment, signatureFragment);

                return SaveDocumentToStream(doc);
            }
            catch (Exception exception)
            {
                LogHelper.logError($"getCertificate: Error while generating certificate", exception);
                return null;
            }
        }

        /// <summary>
        /// Generates a builder-mode certificate PDF stream using the specified configuration and design.
        /// Builder mode typically includes editable positioning, background image support, and fine-grained control.
        /// </summary>
        /// <param name="certificateDesignConfiguration">The configuration for layout, fonts, images, and text content.</param>
        /// <param name="certificateDesign">The visual design/template used as the base for the certificate.</param>
        /// <returns>A stream containing the generated PDF certificate, or null if an error occurs.</returns>
        public Stream generateCertificateForADesignConfigurationForBuilder(CertificateDesignConfiguration certificateDesignConfiguration, CertificateDesign certificateDesign)
        {
            try
            {
                Document doc = InitializePdfDocument(certificateDesign);
                if (doc == null) return null;

                var fragmentsInfo = ExtractTextFragments(doc);
                if (fragmentsInfo == null) return null;

                var fontStreams = certificateDesignConfiguration.getFontStreams();
                Page pdfPage = (Page)doc.Pages[1];

                AddUniqueIdToPdf(pdfPage, certificateDesignConfiguration.uniqueId);

                var bodyInfo = ProcessBodyText(pdfPage, certificateDesignConfiguration, fragmentsInfo.bodyFragment, fontStreams, true);

                var headingFragment = ProcessHeadingText(certificateDesignConfiguration, fragmentsInfo.headingFragment, fontStreams, true);
                var signatureFragment = ProcessSignatureText(certificateDesignConfiguration, fragmentsInfo.signatureFragment, fontStreams, true);

                AddImagesToDocument(doc, certificateDesignConfiguration, true);

                if (!string.IsNullOrWhiteSpace(certificateDesignConfiguration.backgroundImageUrl))
                {
                    AddBackgroundImage(doc, certificateDesignConfiguration);
                }

                PositionTextElementsForBuilder(pdfPage, certificateDesignConfiguration, fragmentsInfo, bodyInfo.bodyParagraph, bodyInfo.noOfLines, bodyInfo.isHtmlBody, fontStreams, signatureFragment);

                return SaveDocumentToStream(doc);
            }
            catch (Exception exception)
            {
                LogHelper.logError($"getCertificate: Error while generating certificate", exception);
                return null;
            }
        }


        #region Helper Methods

        private Document InitializePdfDocument(CertificateDesign certificateDesign)
        {
            try
            {
                WebClient webClient = new WebClient();
                String url = certificateDesign.templateUrl;
                byte[] dataBytes = webClient.DownloadData(url);
                MemoryStream byteStream = new MemoryStream(dataBytes);

                var pdfLicence = new License();
                pdfLicence.SetLicense("Aspose.Pdf.lic");

                return new Document(byteStream);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error initializing PDF document", ex);
                return null;
            }
        }

        private FragmentsInfo ExtractTextFragments(Document doc)
        {
            try
            {
                TextFragmentAbsorber headingFragmentAbsorber = new TextFragmentAbsorber(".*{this place is reserved for heading}");
                TextFragmentAbsorber signatureFragmentAbsorber = new TextFragmentAbsorber("{signingAuthorityName}");
                TextFragmentAbsorber bodyFragmentAbsorber = new TextFragmentAbsorber("{this place is reserved for the body fields}");
                TextFragmentAbsorber certificateExpiryFragmentAbsorber = new TextFragmentAbsorber("{certificateExpiry}");

                headingFragmentAbsorber.TextSearchOptions = new TextSearchOptions(true);

                doc.Pages.Accept(bodyFragmentAbsorber);
                doc.Pages.Accept(headingFragmentAbsorber);
                doc.Pages.Accept(signatureFragmentAbsorber);
                doc.Pages.Accept(certificateExpiryFragmentAbsorber);

                TextFragmentCollection bodyFragmentCollection = bodyFragmentAbsorber.TextFragments;
                TextFragmentCollection headingFragmentCollection = headingFragmentAbsorber.TextFragments;
                TextFragmentCollection signatureFragmentCollection = signatureFragmentAbsorber.TextFragments;
                TextFragmentCollection certificateExpiryFragmentCollection = certificateExpiryFragmentAbsorber.TextFragments;

                TextFragment certificateExpiryFragment = new TextFragment();
                if(certificateExpiryFragmentCollection != null && certificateExpiryFragmentCollection.Count > 0)
                {
                    certificateExpiryFragment = certificateExpiryFragmentCollection[1];
                }
                return new FragmentsInfo
                {
                    bodyFragment = bodyFragmentCollection[1],
                    headingFragment = headingFragmentCollection[1],
                    signatureFragment = signatureFragmentCollection[1],
                    certificateExpiryFragment = certificateExpiryFragment
                };
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error extracting text fragments", ex);
                return null;
            }
        }

        private void AddUniqueIdToPdf(Page pdfPage, string uniqueId)
        {
            TextParagraph uniqueIdParagraph = new TextParagraph();
            uniqueIdParagraph.Rectangle = new Aspose.Pdf.Rectangle(0, 10, (pdfPage.Rect.Width), (pdfPage.Rect.Height - 80));
            uniqueIdParagraph.HorizontalAlignment = HorizontalAlignment.Center;

            // Create text fragment for Unique Id
            TextFragment uniqueIdTextFragment = new TextFragment(uniqueId);
            uniqueIdTextFragment.Position = new Position(0, 0);
            uniqueIdTextFragment.TextState.FontSize = 12;
            uniqueIdTextFragment.TextState.Font = FontRepository.OpenFont(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Fonts/") + "JosefinSans-Regular.ttf");
            uniqueIdTextFragment.TextState.BackgroundColor = Aspose.Pdf.Color.FromRgb(System.Drawing.Color.WhiteSmoke);
            uniqueIdTextFragment.TextState.ForegroundColor = Aspose.Pdf.Color.FromRgb(System.Drawing.Color.Black);
            uniqueIdTextFragment.TextState.HorizontalAlignment = HorizontalAlignment.Justify;
            uniqueIdTextFragment.TextState.WordSpacing = 10;

            TextBuilder uniqueIdTextBuilder = new TextBuilder(pdfPage);
            uniqueIdParagraph.AppendLine(uniqueIdTextFragment);
            uniqueIdTextBuilder.AppendParagraph(uniqueIdParagraph);
        }

        private class BodyTextInfo
        {
            public TextParagraph bodyParagraph { get; set; }
            public int noOfLines { get; set; }
            public bool isHtmlBody { get; set; }
        }

        private BodyTextInfo ProcessBodyText(
            Page pdfPage,
            CertificateDesignConfiguration config,
            TextFragment bodyFragment,
            CertificateFontStreams fontStreams,
            bool isBuilderMode)
        {
            double bodyLeft = (config.bodyTextConfiguration != null) ? config.bodyTextConfiguration.left : 820;
            double bodyTop = (config.bodyTextConfiguration != null)
                ? config.bodyTextConfiguration.top
                : 1000;

            TextParagraph bodyParagraph = new TextParagraph();
            bodyParagraph.Rectangle = new Aspose.Pdf.Rectangle(0, 0, bodyLeft, bodyTop);
            bodyParagraph.HorizontalAlignment = (HorizontalAlignment)Enum.Parse(
                typeof(HorizontalBodyTextAlignment), config.bodyTextAlignment.ToLower());
            bodyParagraph.FormattingOptions.WrapMode = TextFormattingOptions.WordWrapMode.ByWords;

            var noOfLines = 0;
            var isHtmlBody = config.IsHtml(config.body);

            if (isHtmlBody || isBuilderMode)
            {
                HtmlFragment bodyHtml = new HtmlFragment(config.body);

                if (isBuilderMode)
                {
                    FloatingBox bodyBox = new FloatingBox
                    {
                        Top = bodyTop,
                        Left = bodyLeft,
                        ZIndex = 1,
                        Width = config.bodyTextConfiguration?.width ?? 800,
                        Height = config.bodyTextConfiguration?.height ?? 300
                    };

                    bodyBox.Paragraphs.Add(bodyHtml);
                    pdfPage.Paragraphs.Add(bodyBox);
                }
                else
                {
                    pdfPage.PageInfo.Margin = new MarginInfo(0, 0, 0, 0);
                    pdfPage.Paragraphs.Add(bodyHtml);
                }
            }
            else
            {
                String value = config.body;
                Char delimiter = '\n';
                String[] substrings = value.Split(delimiter);
                foreach (var substring in substrings)
                {
                    TextFragment updatedBodyFragment = new TextFragment();
                    string highlighterSeperator = "~*"; // special character used to highlight the string

                    if (substring.Contains(highlighterSeperator))
                    {
                        checkForHighlighterAndHighlight(substring, fontStreams, bodyFragment, updatedBodyFragment);
                    }
                    else
                    {
                        updatedBodyFragment.TextState.LineSpacing = 15;
                        updatedBodyFragment.TextState.FontSize = 18;
                        updatedBodyFragment.TextState.Font = fontStreams.bodyFont;
                        updatedBodyFragment.TextState.ForegroundColor = bodyFragment.TextState.ForegroundColor;
                        updatedBodyFragment.Text = substring;
                    }
                    bodyParagraph.AppendLine(updatedBodyFragment);
                    noOfLines++;
                }
            }

            return new BodyTextInfo
            {
                bodyParagraph = bodyParagraph,
                noOfLines = noOfLines,
                isHtmlBody = isHtmlBody
            };
        }

        private TextFragment ProcessHeadingText(
            CertificateDesignConfiguration config,
            TextFragment headingFragment,
            CertificateFontStreams fontStreams,
            bool isBuilderMode = false)
        {
            TextFragment updatedHeadingFragment = new TextFragment(config.heading);

            if (!isBuilderMode)
            {
                updatedHeadingFragment.TextState.FontSize = 47;
                updatedHeadingFragment.TextState.HorizontalAlignment = HorizontalAlignment.Center;
                updatedHeadingFragment.TextState.Font = fontStreams.headingFont;
                updatedHeadingFragment.TextState.ForegroundColor = headingFragment.TextState.ForegroundColor;
            }

            // Clear original text
            headingFragment.Text = String.Empty;

            return updatedHeadingFragment;
        }

        private TextFragment ProcessSignatureText(
            CertificateDesignConfiguration config,
            TextFragment signatureFragment,
            CertificateFontStreams fontStreams,
            bool isBuilderMode = false)
        {
            TextFragment updatedSignatureFragment = new TextFragment(config.signingAuthorityName);

            if (!isBuilderMode) {
                updatedSignatureFragment.TextState.FontSize = signatureFragment.TextState.FontSize;
                updatedSignatureFragment.TextState.HorizontalAlignment = Aspose.Pdf.HorizontalAlignment.Center;
                updatedSignatureFragment.TextState.Font = fontStreams.signatureFont;
                updatedSignatureFragment.TextState.FontSize = 12;
                updatedSignatureFragment.TextState.ForegroundColor = signatureFragment.TextState.ForegroundColor;
            }

            // Clear original text
            signatureFragment.Text = String.Empty;

            return updatedSignatureFragment;
        }

        private void AddImagesToDocument(Document doc, CertificateDesignConfiguration config, bool isBuilderMode)
        {
            // Add signature image if available
            if (!string.IsNullOrWhiteSpace(config.signatureImageUrl))
            {
                var image = config.getAsposeImageForSignature();
                if (image.ImageStream.Length > 0)
                {
                    Aspose.Pdf.FloatingBox imagebox = new FloatingBox();
                    imagebox.Width = 150;
                    imagebox.Height = 100;

                    // Positioning the box
                    if (isBuilderMode)
                    {
                        imagebox.Left = config.signatureImageConfiguration.left;
                        imagebox.Top = config.signatureImageConfiguration.top;
                    }
                    else
                    {
                        imagebox.Left = (config.signatureImageConfiguration.left != 0) ? config.signatureImageConfiguration.left : 505;
                        imagebox.Top = (config.signatureImageConfiguration.top != 0) ? config.signatureImageConfiguration.top : 340;
                        imagebox.Width = (config.signatureImageConfiguration.width != 0) ? config.signatureImageConfiguration.width : 150;
                        imagebox.Height = (config.signatureImageConfiguration.height != 0) ? config.signatureImageConfiguration.height : 100;
                    }

                    imagebox.Paragraphs.Add(image);
                    doc.Pages[1].Paragraphs.Add(imagebox);
                }
            }

            // Add logo image if available
            if (!string.IsNullOrWhiteSpace(config.logoImageUrl))
            {
                var image = config.getAsposeImageForLogo();
                if (image.ImageStream.Length > 0)
                {
                    Aspose.Pdf.FloatingBox imagebox = new FloatingBox();
                    double width = 120;
                    double height = 120;

                    // Positioning the box
                    if (isBuilderMode)
                    {
                        imagebox.Left = config.logoImageConfiguration.left;
                        imagebox.Top = config.logoImageConfiguration.top;
                        width = (config.logoImageConfiguration.width != 0) ? config.logoImageConfiguration.width : 120;
                        height = (config.logoImageConfiguration.height != 0) ? config.logoImageConfiguration.height : 120;
                    }
                    else
                    {
                        imagebox.Left = (config.logoImageConfiguration.left != 0) ? config.logoImageConfiguration.left : 10;
                        imagebox.Top = (config.logoImageConfiguration.top != 0) ? config.logoImageConfiguration.top : 365;
                        width = (config.logoImageConfiguration.width != 0) ? config.logoImageConfiguration.width : 120;
                        height = (config.logoImageConfiguration.height != 0) ? config.logoImageConfiguration.height : 120;
                    }
                    imagebox.Width = width;
                    imagebox.Height = height;

                    imagebox.Paragraphs.Add(image);
                    doc.Pages[1].Paragraphs.Add(imagebox);
                }
            }
        }
        private void AddBackgroundImage(Document doc, CertificateDesignConfiguration config)
        {
            var backgroundAsposeImage = config.getAsposeImageForBackground();
            Page page = doc.Pages[1];
            page.PageInfo.Margin = new MarginInfo(0, 0, 0, 0);

            FloatingBox backgroundBox = new FloatingBox
            {
                Width = 840,
                Height = page.PageInfo.Height,
                Left = 0,
                Top = 0,
                ZIndex = -1
            };

            backgroundBox.Paragraphs.Add(backgroundAsposeImage);
            page.Paragraphs.Insert(0, backgroundBox);
        }

        private void PositionTextElements(
            Page pdfPage,
            CertificateDesignConfiguration config,
            FragmentsInfo fragmentsInfo,
            TextParagraph bodyParagraph,
            int noOfLines,
            bool isHtmlBody,
            TextFragment updatedHeadingFragment,
            TextFragment updatedSignatureFragment)
        {
            // Create heading paragraph
            double headerLeft = config.headerTextConfiguration != null ? config.headerTextConfiguration.left : 820;
            double headerTop = config.headerTextConfiguration != null ? config.headerTextConfiguration.top : 60;

            TextParagraph headingParagraph = new TextParagraph();
            headingParagraph.Rectangle = new Aspose.Pdf.Rectangle(0, 0, headerLeft, headerTop);
            headingParagraph.HorizontalAlignment = HorizontalAlignment.Center;
            headingParagraph.Position = new Position(0, fragmentsInfo.headingFragment.Position.YIndent);
            headingParagraph.AppendLine(updatedHeadingFragment);

            // Create signature paragraph
            TextParagraph signatureParagraph = new TextParagraph();
            signatureParagraph.Rectangle = new Aspose.Pdf.Rectangle(0, 0, 170, 200);
            signatureParagraph.HorizontalAlignment = HorizontalAlignment.Center;
            signatureParagraph.Position = new Position(fragmentsInfo.signatureFragment.Position.XIndent - 30, fragmentsInfo.signatureFragment.Position.YIndent);
            signatureParagraph.FormattingOptions.WrapMode = TextFormattingOptions.WordWrapMode.ByWords;
            signatureParagraph.AppendLine(updatedSignatureFragment);

            // Position body paragraph if not HTML
            if (!isHtmlBody)
            {
                bodyParagraph.Position = new Position(0, fragmentsInfo.bodyFragment.Position.YIndent - 20 - fragmentsInfo.bodyFragment.TextState.LineSpacing - (20 * noOfLines));
            }

            // Add paragraphs to the page using TextBuilder
            if (!isHtmlBody)
            {
                TextBuilder bodyTextBuilder = new TextBuilder(fragmentsInfo.bodyFragment.Page);
                bodyTextBuilder.AppendParagraph(bodyParagraph);
            }

            TextBuilder headingTextBuilder = new TextBuilder(fragmentsInfo.headingFragment.Page);
            headingTextBuilder.AppendParagraph(headingParagraph);

            TextBuilder signatureTextBuilder = new TextBuilder(fragmentsInfo.signatureFragment.Page);
            signatureTextBuilder.AppendParagraph(signatureParagraph);
        }

        private void PositionTextElementsForBuilder(
            Page pdfPage,
            CertificateDesignConfiguration config,
            FragmentsInfo fragmentsInfo,
            TextParagraph bodyParagraph,
            int noOfLines,
            bool isHtmlBody,
            CertificateFontStreams fontStreams,
            TextFragment updatedSignatureFragment)
        {
            // Handle HTML heading
            double headerLeft = (config.headerTextConfiguration != null) ? config.headerTextConfiguration.left : 820;
            double headerTop = (config.headerTextConfiguration != null)
                ? config.headerTextConfiguration.top
                : 60;

            var isHtmlHeading = config.IsHtml(config.heading);
            HtmlFragment headingHtml = new HtmlFragment(config.heading);
            FloatingBox htmlBox = new FloatingBox
            {
                ZIndex = 1,
                Top = headerTop,
                Left = headerLeft,
                Width = config.headerTextConfiguration?.width ?? 800,
                Height = config.headerTextConfiguration?.height ?? 100
            };

            htmlBox.Paragraphs.Add(headingHtml);
            pdfPage.Paragraphs.Add(htmlBox);
            

            // Create and position signature box
            double pageHeight = pdfPage.PageInfo.Height;
            double signatureBoxHeight = 100;
            double signatureY = fragmentsInfo.signatureFragment.Position.YIndent;

            double signatureLeft = (config.signingAuthorityNameConfiguration != null) ? config.signingAuthorityNameConfiguration.left : fragmentsInfo.signatureFragment.Position.XIndent - 30;
            double signatureTop = (config.signingAuthorityNameConfiguration != null)
                ? config.signingAuthorityNameConfiguration.top
                : fragmentsInfo.signatureFragment.Position.YIndent;

            HtmlFragment signatureHtml = new HtmlFragment(config.signingAuthorityName);
            FloatingBox htmlSignatureBox = new FloatingBox
            {
                ZIndex = 1,
                Top = signatureTop,
                Left = signatureLeft,
                Width = config.signingAuthorityNameConfiguration?.width ?? 200,
                Height = config.signingAuthorityNameConfiguration?.height ?? 170
            };

            htmlSignatureBox.Paragraphs.Add(signatureHtml);
            pdfPage.Paragraphs.Add(htmlSignatureBox);
            
            // Certificate Expiry
            if(config.certificateExpiryConfiguration != null)
            {
                double certificateExpiryLeft = config.certificateExpiryConfiguration.left;
                double certificateExpiryTop = config.certificateExpiryConfiguration.top;

                HtmlFragment certificateExpiryHtml = new HtmlFragment(config.certificateExpiry);
                FloatingBox certificateExpiryBox = new FloatingBox
                {
                    ZIndex = 1,
                    Top = certificateExpiryTop,
                    Left = certificateExpiryLeft,
                    Width = config.certificateExpiryConfiguration?.width ?? 200,
                    Height = config.signatureImageConfiguration?.height ?? 100
                };

                certificateExpiryBox.Paragraphs.Add(certificateExpiryHtml);
                pdfPage.Paragraphs.Add(certificateExpiryBox);
            }
        }

        private Stream SaveDocumentToStream(Document doc)
        {
            Stream ms = new MemoryStream();
            doc.Save(ms, SaveFormat.Pdf);
            ms.Seek(0, SeekOrigin.Begin);
            return ms;
        }

        private void checkForHighlighterAndHighlight(string text, CertificateFontStreams fontStreams, TextFragment bodyFragment, TextFragment updatedBodyFragment)
        {
            var bodyFramentList = new List<TextSegment>();
            try
            {
                var textLength = text.Length;
                int startIndex = -1;
                int endIndex = -1;
                string seperator = "~*";
                int seperatorLength = seperator.Length;
                StringBuilder stringBuilder = new StringBuilder();
                for (int pointer1 = 0; pointer1 < textLength - seperatorLength; pointer1++)
                {
                    if (text.Substring(pointer1, seperatorLength) == seperator && text[pointer1 + seperatorLength] != ' ') // check for start of highlighter and next char without space
                    {
                        //check if any text present before highlighter 
                        if (stringBuilder.Length != 0)
                        {
                            bodyFramentList.Add(changeFontPropertiesForSegement(stringBuilder.ToString(), fontStreams, bodyFragment));
                            stringBuilder.Clear();
                        }
                        startIndex = pointer1 + seperatorLength;
                        for (int pointer2 = pointer1 + seperatorLength; pointer2 < textLength - 1; pointer2++)
                        {
                            if (text.Substring(pointer2, seperatorLength) == seperator && text[pointer2 - 1] != ' ') // check for end of highlighter and prev char without space
                            {
                                endIndex = pointer2;
                                bodyFramentList.Add(changeFontPropertiesForSegement(text.Substring(startIndex, endIndex - startIndex), fontStreams, bodyFragment, true));
                                endIndex = -1;
                                startIndex = -1;
                                pointer1 = pointer2 + 1;
                                break;
                            }
                        }
                        //edge case -  if enclosing highlighter is not found
                        if (startIndex != -1 && endIndex == -1)
                        {
                            bodyFramentList.Add(changeFontPropertiesForSegement(text.Substring(startIndex - seperatorLength), fontStreams, bodyFragment));
                            break;
                        }
                    }
                    else
                    {
                        stringBuilder.Append(text[pointer1]);
                        if (pointer1 + 1 == textLength - seperatorLength)
                        {
                            stringBuilder.Append(text.Substring(pointer1 + 1));
                            break;
                        }
                    }
                }
                // if any text present after highlighter
                if (stringBuilder.Length != 0)
                {
                    bodyFramentList.Add(changeFontPropertiesForSegement(stringBuilder.ToString(), fontStreams, bodyFragment));
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"highlighter Error occured for -{text}- in getcertificate", ex);
                var reformedText = text.Replace("~*", "");
                updatedBodyFragment.Segments.Add(changeFontPropertiesForSegement(reformedText, fontStreams, bodyFragment));
                return;
            }
            foreach (var fragment in bodyFramentList)
            {
                updatedBodyFragment.Segments.Add(fragment);
            }
        }

        private TextSegment changeFontPropertiesForSegement(string text, CertificateFontStreams fontStreams, TextFragment bodyFragment, bool shouldMakeTextBold = false)
        {
            TextSegment textSegement = new TextSegment(text);
            TextState textState = new TextState();
            textState.LineSpacing = 15;
            textState.FontSize = 18;
            textState.Font = shouldMakeTextBold ? fontStreams.boldBodyFont : fontStreams.bodyFont;
            textState.ForegroundColor = bodyFragment.TextState.ForegroundColor;
            if (shouldMakeTextBold)
            {
                textState.FontStyle = FontStyles.Bold;
            }
            textSegement.TextState = textState;
            return textSegement;
        }
        #endregion
    }
}