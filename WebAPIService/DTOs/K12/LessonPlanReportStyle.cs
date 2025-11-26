using System.Drawing;
using Aspose.Words;

namespace WebApiService.DTOs.K12
{

    public static class LessonPlanReportStyle
    {
        private static Style Title;
        private static Style Subtitle;
        private static Style TextBold;
        private static Style Heading_1;
        private static Style Heading_2;
        private static Style Heading_3;
        private static Style Heading_4;
        private static Style Heading_2_Bold;
        private static Style NormalText;
        private static Style SmallText;
        private static Style TextBoldColor;

        public static void setStyleFor(Document document)
        {
            // Title
            Title = document.Styles.Add(StyleType.Paragraph, "DocTitle");
            Title.Font.Name = "Calibri";
            Title.Font.Size = 24;
            Title.Font.Color = ColorTranslator.FromHtml("#4472c4");
            Title.ParagraphFormat.Alignment = ParagraphAlignment.Left;

            // Subtitle
            Subtitle = document.Styles.Add(StyleType.Paragraph, "Subtitle");
            Subtitle.Font.Name = "Calibri";
            Subtitle.Font.Size = 11;
            Subtitle.Font.Italic = true;
            Subtitle.Font.Color = ColorTranslator.FromHtml("#000000");
            Subtitle.ParagraphFormat.Alignment = ParagraphAlignment.Left;

            // Bold Text
            TextBold = document.Styles.Add(StyleType.Paragraph, "TextBold");
            TextBold.Font.Name = "Calibri";
            TextBold.Font.Size = 11;
            TextBold.Font.Bold = true;
            TextBold.ParagraphFormat.Alignment = ParagraphAlignment.Left;

            // Normal Text
            NormalText = document.Styles.Add(StyleType.Paragraph, "NormalText");
            NormalText.Font.Name = "Calibri";
            NormalText.Font.Size = 11;
            NormalText.ParagraphFormat.Alignment = ParagraphAlignment.Left;

            // Small Text
            SmallText = document.Styles.Add(StyleType.Paragraph, "SmallText");
            SmallText.Font.Name = "Calibri";
            SmallText.Font.Size = 10;
            SmallText.ParagraphFormat.Alignment = ParagraphAlignment.Left;

            // Heading - 1  style
            Heading_1 = document.Styles.Add(StyleType.Paragraph, "Heading_1");
            Heading_1.Font.Name = "Calibri";
            Heading_1.Font.Size = 16;
            Heading_1.ParagraphFormat.Alignment = ParagraphAlignment.Left;
            Heading_1.Font.Color = ColorTranslator.FromHtml("#4472c4");

            // Heading - 2  style
            Heading_2 = document.Styles.Add(StyleType.Paragraph, "Heading_2");
            Heading_2.Font.Name = "Calibri";
            Heading_2.Font.Size = 13;
            Heading_2.ParagraphFormat.Alignment = ParagraphAlignment.Left;
            Heading_2.Font.Color = ColorTranslator.FromHtml("#4472c4");

            // Heading - 2 bold  style
            Heading_2_Bold = document.Styles.Add(StyleType.Paragraph, "Heading_2_Bold");
            Heading_2_Bold.Font.Name = "Calibri";
            Heading_2_Bold.Font.Size = 13;
            Heading_2_Bold.Font.Bold = true;
            Heading_2_Bold.ParagraphFormat.Alignment = ParagraphAlignment.Left;
            Heading_2_Bold.Font.Color = ColorTranslator.FromHtml("#4472c4");

            // Heading - 3 
            Heading_3 = document.Styles.Add(StyleType.Paragraph, "Heading_3");
            Heading_3.Font.Name = "Calibri";
            Heading_3.Font.Size = 12;
            Heading_3.ParagraphFormat.Alignment = ParagraphAlignment.Left;
            Heading_3.Font.Color = ColorTranslator.FromHtml("#4472c4");

            // Heading - 4 
            Heading_4 = document.Styles.Add(StyleType.Paragraph, "Heading_4");
            Heading_4.Font.Name = "Calibri";
            Heading_4.Font.Size = 11;
            Heading_4.Font.Italic = true;
            Heading_4.ParagraphFormat.Alignment = ParagraphAlignment.Left;
            Heading_4.Font.Color = ColorTranslator.FromHtml("#4472c4");

            // Bold Text
            TextBoldColor = document.Styles.Add(StyleType.Paragraph, "TextBoldColor");
            TextBoldColor.Font.Name = "Calibri";
            TextBoldColor.Font.Size = 11;
            TextBoldColor.Font.Bold = true;
            TextBoldColor.ParagraphFormat.Alignment = ParagraphAlignment.Left;
            TextBoldColor.Font.Color = ColorTranslator.FromHtml("#4472c4");
            
        }
    }
}