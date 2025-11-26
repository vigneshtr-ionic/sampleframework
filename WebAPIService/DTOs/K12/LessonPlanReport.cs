using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using Aspose.Words;
using System.IO;
using Aspose.Words.Tables;
using Newtonsoft.Json;
using WebApiService.AppClasses.Enums;
using DisprzCommonLibrary.Models.Enums;

namespace WebApiService.DTOs.K12
{

    public class LessonPlanReport
    {
        private int tableIndex = 0;
        private readonly LessonPlanMetaData lessonPlanMetaData;
        private Document doc;
        private DocumentBuilder builder;

        public LessonPlanReport(LessonPlanMetaData lessonPlanMetaData)
        {
            this.lessonPlanMetaData = lessonPlanMetaData;
        }

        public Stream generateReport()
        {
            var docLicence = new License();
            docLicence.SetLicense("Aspose.Total.lic");
            doc = new Document();
            builder = new DocumentBuilder(doc);
            LessonPlanReportStyle.setStyleFor(doc);
            Section currentSection = builder.CurrentSection;
            PageSetup pageSetup = currentSection.PageSetup;

            createHeader(pageSetup);
            createBody();
            Stream ms = new MemoryStream();
            doc.Save(ms, SaveFormat.Docx);
            return ms;

        }

        public void createHeader(PageSetup pageSetup)
        {
            string headerTitle = lessonPlanMetaData.lessonName + " Lesson Plan Report";
            string headerDesc = lessonPlanMetaData.programName + " "+ lessonPlanMetaData.courseName;

            builder.ParagraphFormat.LineSpacing = 10;

            // create header
            pageSetup.HeaderDistance = 56;
            builder.MoveToHeaderFooter(HeaderFooterType.HeaderPrimary);

            builder.ParagraphFormat.Style = doc.Styles["DocTitle"];
            builder.Writeln(headerTitle);

            builder.ParagraphFormat.Style = doc.Styles["Subtitle"];
            builder.Writeln(headerDesc);
            builder.Writeln();

            // create footer
            builder.MoveToHeaderFooter(HeaderFooterType.FooterPrimary);
            builder.ParagraphFormat.Style = doc.Styles["NormalText"];
            builder.InsertField("Page", "");
            builder.Write(" | Page");
        }

        public void createBody()
        {
            builder.MoveToSection(0);
            int topicCount = lessonPlanMetaData.topicCollection.Count;

            if (topicCount > 0)
            {
                var groupName = "";
                int index = 1;
                foreach (var topic in lessonPlanMetaData.topicCollection)
                {
                    var topicName = topic.topicName;

                    builder.ParagraphFormat.Borders.Bottom.ClearFormatting();
                    builder.ParagraphFormat.LineSpacing = 10;
                    builder.ParagraphFormat.Style = doc.Styles["Heading_2_Bold"];
                    builder.Writeln();
                    builder.Writeln("topic "+index+" - " + topicName);
                    builder.Writeln();

                    builder.ParagraphFormat.Style = doc.Styles["Heading_3"];
                    builder.Writeln("Topic Objectives");
                    builder.ParagraphFormat.Style = doc.Styles["NormalText"];

                    List<string> lessonPlanObjectives = new List<string>();

                    if (topic.objectives != null)
                    {
                        lessonPlanObjectives = topic.objectives.Select(s=>s.objectiveDescription).ToList();
                    }


                    if (lessonPlanObjectives.Count > 0)
                    {
                        foreach (var lessonPlanObjective in lessonPlanObjectives)
                        {
                            builder.Writeln( "- " + lessonPlanObjective);
                            builder.InsertBreak(BreakType.ParagraphBreak);

                        }

                    }
                    else
                    {
                        builder.Writeln("(No Objectives Set)");
                        builder.InsertBreak(BreakType.ParagraphBreak);
                    }

                    createClassInfo(topic.topicItems);
                    builder.InsertBreak(BreakType.ParagraphBreak);

                    builder.ParagraphFormat.Style = doc.Styles["SmallText"];
                    builder.ParagraphFormat.Alignment = ParagraphAlignment.Center;
                    builder.Writeln("(topic - " + topicName + " ends here)");
                    builder.ParagraphFormat.ClearFormatting();
                    index++;
                }
            }
        }

        public void createClassInfo(List<LessonTopicItem> activityClassCollection)
        {
            builder.ParagraphFormat.Style = doc.Styles["Heading_3"];
            builder.Writeln("Activity Flow");
            builder.InsertBreak(BreakType.ParagraphBreak);

            int activityClassCollectionCount = activityClassCollection.Count;
            if (activityClassCollectionCount > 0)
            {
                bool isClassLabelDisplayed = false;
                bool isHomeActivitySeperatorDisplayed = false;
                int index = 0;
                foreach (var activity in activityClassCollection)
                {
                    if (activity.topicItemType == (int)LessonTopicItemTypes.CLASS)
                    {

                        if (!isClassLabelDisplayed)
                        {
                            insertRowSeperator(activity.groupName);
                            isClassLabelDisplayed = true;
                        }
                        insertRow(activity, index%2==1);
                        isHomeActivitySeperatorDisplayed = false;
                    }
                    else if (activity.topicItemType == (int)LessonTopicItemTypes.INCLASSACTIVITY)
                    {

                        if (!isClassLabelDisplayed)
                        {
                            insertRowSeperator(activity.groupName);
                            isClassLabelDisplayed = true;
                        }
                        insertRow(activity, index % 2 == 1);
                        isHomeActivitySeperatorDisplayed = false;

                    }
                    else if (activity.topicItemType == (int)LessonTopicItemTypes.ACTIVITY)
                    {
                        if (!isHomeActivitySeperatorDisplayed)
                        {
                            insertRowSeperator("AT-HOME ACTIVITIES");
                            isHomeActivitySeperatorDisplayed = true;
                        }
                        insertRow(activity, index % 2 == 1);
                        isClassLabelDisplayed = false;

                    }
                    index++;
                }
            }
        }

        public void insertRow(LessonTopicItem item,bool applyShading)
        {
            builder.StartTable();
            builder.InsertCell();
            builder.CellFormat.Width = 450;
            builder.EndRow();

            builder.InsertCell();
            builder.CellFormat.Width = 150;
            builder.CellFormat.VerticalAlignment = CellVerticalAlignment.Bottom;
            
            builder.ParagraphFormat.Style = doc.Styles["TextBold"];
            builder.Writeln(getActivityTypeName(item));
            builder.InsertCell();
            builder.CellFormat.Width = 300;
            builder.CellFormat.VerticalAlignment = CellVerticalAlignment.Top;
            builder.ParagraphFormat.Style = doc.Styles["NormalText"];
            builder.Writeln(getActivityDesc(item));
            builder.EndRow();


            Table classActivityDetails = (Table)doc.GetChild(NodeType.Table, tableIndex, true);
            classActivityDetails.PreferredWidth = PreferredWidth.FromPoints(450);
            classActivityDetails.SetBorders(LineStyle.None, 0,Color.White);
            
            if (applyShading)
            {
                classActivityDetails.SetShading(TextureIndex.Texture10Percent, ColorTranslator.FromHtml("#efefef"), ColorTranslator.FromHtml("#efefef"));
            }

            builder.EndTable();
            tableIndex++;

        }

        private void insertRowSeperator(string title)
        {
            builder.StartTable();
            builder.InsertCell();
            builder.CellFormat.Width = 450;
            builder.CellFormat.VerticalAlignment = CellVerticalAlignment.Center;
            builder.ParagraphFormat.Style = doc.Styles["TextBoldColor"];
            builder.Writeln(title);

            builder.EndRow();


            Table classActivityDetails = (Table)doc.GetChild(NodeType.Table, tableIndex, true);
            classActivityDetails.PreferredWidth = PreferredWidth.FromPoints(450);

            Border bottomBorder = builder.ParagraphFormat.Borders[BorderType.Bottom];
            bottomBorder.LineStyle = LineStyle.Single;
            bottomBorder.LineWidth = 1.5;
            bottomBorder.Color = Color.Black;
            classActivityDetails.SetBorders(LineStyle.None, 0, Color.White);
            builder.EndTable();
            tableIndex++;
        }

        private string getActivityTypeName(LessonTopicItem item)
        {
            string activityTypeName = "";
            dynamic itemObject;
            if (item.topicItemType == (int) LessonTopicItemTypes.CLASS)
            {
                return "Whiteboard";
            }
            itemObject = JsonConvert.DeserializeObject<HomeActivity>(item.topicItem.ToString());
            int type = itemObject.activityType;
            switch (type)
            {
                case (int)ActivityTypes.DIGITALWHITEBOARD:
                    activityTypeName = "Document";
                    break;
                case (int)ActivityTypes.QUIZ:
                    activityTypeName = "Quiz";
                    break;
                case (int)ActivityTypes.ASSIGNMENT:
                    activityTypeName = "Assignment";
                    break;
                case (int)ActivityTypes.INTERACTIVE:
                    activityTypeName = "Interactive";
                    break;
                case (int)ActivityTypes.VIDEO:
                    activityTypeName = "Video";
                    break;
                case (int)ActivityTypes.YOUTUBE:
                    activityTypeName = "YouTube Video";
                    break;
                case (int)ActivityTypes.WEBLINK:
                    activityTypeName = "WebLink";
                    break;
                default:
                    activityTypeName = "Whiteboard";
                    break;
            }
            return activityTypeName;
        }

        private string getActivityDesc(LessonTopicItem item)
        {
            dynamic itemObject;
            if (item.topicItemType == (int)LessonTopicItemTypes.CLASS)
            {
                itemObject = JsonConvert.DeserializeObject<LiveClass>(item.topicItem.ToString());
                return itemObject.classDescription;
            }
            itemObject = JsonConvert.DeserializeObject<HomeActivity>(item.topicItem.ToString());
            return itemObject.name;

        }
    }

}