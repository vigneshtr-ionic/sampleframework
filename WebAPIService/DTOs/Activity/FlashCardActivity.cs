using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Activity
{
    public class FlashCardActivity
    {
        public int activityId { get; set; }
        public string activityMetaData { get; set; }
        public List<FlashCardPage> flashcardPages { get; set; } = new List<FlashCardPage>();
        public int analyticsId { get; set; }
        public bool isComplete { set; get; }
        public bool isMandatory { get; set; }
        public bool isPublished { set; get; }
        public bool isValid { get; set; }
        public List<string> usageAnalytics { get; set; } = new List<string>();
        public int estimatedDuration { get; set; }
        public decimal cumulativeTimeSpent { get; set; }
    }

    public class FlashCardPage
    {
        public int pageId { get; set; }
        public int pageSequence { get; set; }
        public FlashCardPageMetaData pageMetaData { get; set; }
        public List<FlashCardPageItem> pageItems { get; set; } = new List<FlashCardPageItem>();
    }

    public class FlashCardPageMetaData
    {
        public string backgroundUrl { get; set; }
        public string consumableBackgroundUrl { get; set; }
        public int backgroundOpacity { get; set; }
        public string templateId { get; set; }
        public bool isQuizTemplate { get; set; }
        public int questionId { get; set; }
        public int contentAlignment { get; set; }

        //flashcard quiz related props
        public FlashCardQuestionConfig questionConfig { get; set; }
        public FlashCardQuestionResponse questionResponse { get; set; }
    }

    public class FlashCardQuestionConfig
    {
        public bool isMandatory { get; set; }
        public string correctOption { get; set; }
        public int score { get; set; }
        public int negativeScore { get; set; }
        public int duration { get; set; }
        public int type { get; set; }
        public string explanation { get; set; }
        public int reattemptCount { get; set; }
    }

    public class FlashCardQuestionResponse
    {
        public bool isCorrect { get; set; }
        public string answer { get; set; }
        public int score { get; set; }
        public int timeSpent { get; set; }
        public int answerState { get; set; }
        public int pastAttemptsCount { get; set; }
        public List<FlashCardQuestionResponse> pastAttempts { get; set; }
    }

    public class FlashCardPageItem
    {
        public int pageItemId { get; set; }
        public int itemSequence { get; set; }
        public int itemType { get; set; }
        public string itemContent { get; set; }
        public string itemMediaResource { get; set; }
        public string consumableMediaResourceUrl { get; set; }
        public string itemMetaData { get; set; }
    }

    public class FlashcardConfigPageItem : FlashCardPageItem
    {
        public string pageItemId { get; set; }
    }

    public class AwsPollyRequest
    {
        public string text { get; set; }
        public string voiceId { get; set; }
        public string languageCode { get; set; }
    }

    public class FlashCardExportRequest
    {
        public List<ExcelField> excelColumns { get; set; }
        public List<ContentLanguage> contentLanguages { get; set; }
    }


    public class FlashcardConfiguration
    {
        public bool enabled { get; set; }
        public int defaultThemeId { get; set; }
        public List<FlashcardTheme> themes { get; set; }
        public List<FlashcardTemplate> templates { get; set; }
        public List<FlashcardQuizTemplates> quizTemplates { get; set; }
        public bool featureEnabled { get; set; }
    }

    public class FlashcardTheme
    {
        public int themeId { get; set; }
        public string backgroundColor { get; set; }
        public string color { get; set; }
    }

    public class FlashcardTemplate
    {
        public int templateId { get; set; }
        public List<FlashcardConfigPageItem> pageItems { get; set; }
    }

    public class FlashcardQuizTemplates
    {
        public string templateId { get; set; }
        public string templateType { get; set; }
        public List<FlashcardConfigPageItem> pageItems { get; set; }
        public List<FlashcardConfigPageItem> optionsTemplate { get; set; }
    }

    public enum FlashCardPageItemTypes
    {
        TEXT = 1,
        IMAGE =2,
        VIDEO = 3,
        AUDIO = 4
    }

    public enum FlashCardAnalyticsTypes
    {
        BY_USER = 1,
        BY_CARD = 2,
        BY_USER_CARD = 3
    }
}