using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.quiz;
using WebApiService.DTOs.QuizV2;

namespace WebApiService.AppClasses.Notification
{
    public class ActivityEntityDTO : LearnerModuleActivity
    {
        public string activityTypeName { get; set; }
        public string activityTypeNameResKey { get; set; }
        public string activityTypeIconName { get; set; }
        public string activityUnitName { get; set; }
        public string activityVolumeFormatted { get; set; }
        

        public ActivityEntityDTO(int activityType, int activityVolume, int estimatedDuration, string metaInformation)
        {
            this.activityType = activityType;
            this.volume = activityVolume;
            this.estimatedDuration = estimatedDuration;
            this.metaInformation = metaInformation;
            this.initActivityTypeProperties();
        }

        private void initActivityTypeProperties()
        {
            const int DEFAULT_WEBLINK_DURATION = 10; // default weblink
            switch (this.activityType)
            {
                case (int)ActivityTypes.DIGITALWHITEBOARD:
                    this.activityTypeIconName = "white-paper.png";
                    this.activityTypeName = "Document";
                    this.activityTypeNameResKey = "moduleDetailedView.activitytypes.document";
                    this.activityUnitName = "Pages";
                    this.activityVolumeFormatted = this.volume.ToString();
                    this.estimatedDuration = this.estimatedDuration == 0 ? this.volume * 2 : (int)Math.Ceiling((decimal)(this.estimatedDuration / 60));
                    break;
                case (int)ActivityTypes.QUIZ:
                    this.activityTypeIconName = "quiz.png";
                    this.activityTypeName = "Quiz";
                    this.activityTypeNameResKey = "moduleDetailedView.activitytypes.quiz";
                    this.activityUnitName = "Questions";
                    this.activityVolumeFormatted = this.volume.ToString();
                    this.estimatedDuration = this.estimatedDuration == 0 ? this.volume * 2 : (int)Math.Ceiling((decimal)(this.estimatedDuration / 60));
                    if (!string.IsNullOrEmpty(this.metaInformation))
                    {
                        var quizSettings = JsonConvert.DeserializeObject<QuizSettings>(this.metaInformation);
                        this.estimatedDuration = quizSettings.allowedDuration > 0 ? quizSettings.allowedDuration : 0;
                    }
                    break;
                case (int)ActivityTypes.ASSIGNMENT:
                    this.activityTypeIconName = "assignment.png";
                    this.activityTypeName = "Assignment";
                    this.activityTypeNameResKey = "moduleDetailedView.activitytypes.assignment";
                    this.activityUnitName = "Questions";
                    this.activityVolumeFormatted = this.volume.ToString();
                    if (!string.IsNullOrEmpty(this.metaInformation))
                    {
                        var quizSettings = JsonConvert.DeserializeObject<AssignmentMetaData>(this.metaInformation);
                        this.estimatedDuration = quizSettings.approxTimeToComplete;
                    }
                    break;
                case (int)ActivityTypes.INTERACTIVE:
                    this.activityTypeIconName = "interactive.png";
                    this.activityTypeName = "Interactive";
                    this.activityTypeNameResKey = "moduleDetailedView.activitytypes.interactive";
                    this.activityUnitName = "Pages";
                    this.activityVolumeFormatted = this.volume.ToString();
                    this.estimatedDuration = this.estimatedDuration == 0 ? this.volume * 10 : (int)Math.Ceiling((decimal)this.estimatedDuration / 60);
                    break;
                case (int)ActivityTypes.VIDEO:
                    this.activityTypeIconName = "video.png";
                    this.activityTypeName = "Video";
                    this.activityTypeNameResKey = "moduleDetailedView.activitytypes.video";
                    this.activityUnitName = "Runtime";
                    this.activityVolumeFormatted = AppHelpers.formatVolumeToTime(this.volume);
                    this.estimatedDuration = this.estimatedDuration == 0 ? (int)Math.Ceiling((decimal)this.volume / 60) : (int)Math.Ceiling((decimal)this.estimatedDuration / 60);
                    break;
                case (int)ActivityTypes.YOUTUBE:
                    this.activityTypeIconName = "youtube.png";
                    this.activityTypeName = "YouTube Video";
                    this.activityTypeNameResKey = "moduleDetailedView.activitytypes.youtubeVideo";
                    this.activityUnitName = "Runtime";
                    this.activityVolumeFormatted = AppHelpers.formatVolumeToTime(this.volume);
                    this.estimatedDuration = this.estimatedDuration == 0 ? (int)Math.Ceiling((decimal)this.volume / 60) : (int)Math.Ceiling((decimal)this.estimatedDuration / 60);
                    break;
                case (int)ActivityTypes.WEBLINK:
                    this.activityTypeIconName = "weblink.png";
                    this.activityTypeName = "WebLink";
                    this.activityTypeNameResKey = "moduleDetailedView.activitytypes.weblink";
                    this.activityUnitName = "Pages";
                    this.activityVolumeFormatted = this.volume.ToString();
                    this.estimatedDuration = this.estimatedDuration == 0 ? DEFAULT_WEBLINK_DURATION : (int)Math.Ceiling((decimal)this.estimatedDuration / 60);
                    break;
                case (int)ActivityTypes.FLASHCARD:
                    this.activityTypeIconName = "flashcards.png";
                    this.activityTypeName = "Flash Cards";
                    this.activityTypeNameResKey = "moduleDetailedView.activitytypes.flashcards";
                    this.activityUnitName = "Cards";
                    this.activityVolumeFormatted = this.volume.ToString();
                    this.estimatedDuration = this.estimatedDuration == 0 ? this.volume * 2 : (int)Math.Ceiling((decimal)this.estimatedDuration / 60);
                    break;
                case (int)ActivityTypes.QUIZ_V2:
                    this.activityTypeIconName = "quiz.png";
                    this.activityTypeName = "New Quiz";
                    this.activityTypeNameResKey = "moduleDetailedView.activitytypes.newQuiz";
                    this.activityUnitName = "Questions";
                    this.activityVolumeFormatted = this.volume.ToString();
                    this.estimatedDuration = this.estimatedDuration == 0 ? this.volume * 2 : (int)Math.Ceiling((decimal)this.estimatedDuration / 60);
                    if (!string.IsNullOrEmpty(this.metaInformation))
                    {
                        var quizMeta = JsonConvert.DeserializeObject<QuizV2MetaInfo>(this.metaInformation);
                        this.estimatedDuration = quizMeta.allowedDuration > 0 ? quizMeta.allowedDuration : 0;
                    }
                    break;
                default:
                    throw new Exception($"Invalid Activity Type!!");
            }
        }
    }
}