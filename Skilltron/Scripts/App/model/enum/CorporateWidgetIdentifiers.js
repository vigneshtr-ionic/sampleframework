Utils.namespace("Skilltron.model");

Skilltron.model.CorporateWidgetKeys = {
    LEARNING_PROGRESS: 'learningProgressIndicator',
    CREATOR_ECONOMY: 'creatorEconomy'
}

Object.freeze(Skilltron.model.CorporateWidgetKeys);

Skilltron.model.CorporateWidgetIdentifiers = {
    [Skilltron.model.CorporateWidgetKeys.LEARNING_PROGRESS]: {
        componentClass: "LearningProgressWidget",
        widgetCtrCls: "my-learning-analytics-widget",
        isViewAllRequired: false,
        logSender: "My Learning Progress Widget",
        iconCls: "learningProgress"
    },
    "developmentPlan": {
        componentClass: SkilltronUI.view.corporate.developmentjourney.LearnerJourneysWidgetView,
        widgetCtrCls: "my-development-plan-widget",
        isViewAllRequired: true,
        logSender: "Development Journey Widget",
        iconCls: "journey"
    },
    "pendingCourses": {
        componentClass: SkilltronUI.view.corporate.pendingCourses.PendingCoursesView,
        widgetCtrCls: "my-pending-courses-widget",
        isViewAllRequired: true,
        logSender: "My To-Do Widget",
        iconCls: "myToDo"
    },
    "learningRecommendations": {
        componentClass: SkilltronUI.view.corporate.LearningRecommendationsView,
        widgetCtrCls: "my-recommendations-widget",
        isViewAllRequired: false,
        logSender: "My Recommendations Widget",
        iconCls: "reccomendations"
    },
    "myReportees": {
        componentClass: SkilltronUI.view.corporate.MyReporteesWidget,
        widgetCtrCls: "my-people-widget",
        isViewAllRequired: false,
        logSender: "My People Widget",
        iconCls: "myPeople"
    },
    "leaderboard": {
        componentClass: SkilltronUI.view.leaderboard.LeaderboardView,
        widgetCtrCls: "my-leaderboard-widget",
        isViewAllRequired: true,
        logSender: "Leaderboard Widget",
        iconCls: "leaderboard"
    },
    "categorizedSkillsView": {
        componentClass: SkilltronUI.view.corporate.skills.CategorizedSkillsListingView,
        widgetCtrCls: "Categorized-skills-widget",
        isViewAllRequired: true,
        logSender: "My Skills Widget",
        iconCls: "mySkill"
    },
    "personalizedSkillsView": {
        componentClass: SkilltronUI.view.corporate.skills.PersonalizedSkillsView,
        widgetCtrCls: "Personalized-skills-widget",
        isViewAllRequired: true,
        logSender: "Personalized Skills Widget",
        iconCls: "personalizedSkill"
    },
    "buzzView": {
        componentClass: SkilltronUI.view.corporate.buzz.MyBuzzPostsListingView,
        widgetCtrCls: "my-buzz-widget new-buzz-widget",
        isViewAllRequired: true,
        logSender: "Buzz Widget",
        iconCls: "feed"
    },
    "trendingView": {
        componentClass: SkilltronUI.view.corporate.TrendingView,
        widgetCtrCls: "my-trending-widget",
        isViewAllRequired: true,
        logSender: "Trending Now Widget",
        iconCls: "trendingWidget"
    },
    "learningPartnersView": {
        componentClass: SkilltronUI.view.corporate.LearningPartnersView,
        widgetCtrCls: "my-learning-partners-widget",
        isViewAllRequired: true,
        logSender: "My Learning Partners Widget",
        iconCls: "learningPartners"
    },
    "learningTeamsView": {
        componentClass: SkilltronUI.view.CorpLearningTeamView,
        widgetCtrCls: "corp-social-learning-widget",
        isViewAllRequired: false,
        logSender: "Social Teams Widget",
        iconCls: "socialLearning"
    },
    "learnerCertificatesView": {
        componentClass: SkilltronUI.view.corporate.certificates.LearnerCertificatesView,
        widgetCtrCls: "corp-learner-certificates-widget",
        isViewAllRequired: true,
        logSender: "My Certificates Widget",
        iconCls: "certificate"
    },
    "continueLearningView": {
        componentClass: SkilltronUI.view.corporate.ContinueLearningView,
        widgetCtrCls: "corp-continue-learning-widget",
        isViewAllRequired: true,
        logSender: "Continue Learning Widget",
        iconCls: "continueLearning"
    },
    "customModulesView": {
        componentClass: SkilltronUI.view.corporate.CustomModulesView,
        widgetCtrCls: "corp-custom-modules-widget",
        isViewAllRequired: true,
        logSender: "Custom Modules Widget",
        iconCls: "continueLearning"
    },
    "courseCollectionsView": {
        componentClass: SkilltronUI.view.corporate.CourseCollectionsView,
        widgetCtrCls: "my-learning-partners-widget course-collections",
        isViewAllRequired: false,
        logSender: "Course Collections Widget",
        iconCls: "contentFolder"
    },
    "pendingEvaluations": {
        componentClass: SkilltronUI.view.corporate.PendingEvaluationsWidget,
        widgetCtrCls: "pending-evaluations-widget",
        isViewAllRequired: false,
        logSender: "Survey and Evaluations Widget",
        iconCls: "actionCenter"
    },
    "learnerSearch": {
        componentClass: SkilltronUI.view.corporate.LearnerSearchWidget,
        widgetCtrCls: "learner-search-widget",
        isViewAllRequired: false,
        logSender: "Learner Search Widget",
        iconCls: "searchWidget"
    },
    "contentCollection" : {
        componentClass : SkilltronUI.view.corporate.contentCollection.ContentCollectionWidget,
        widgetCtrCls : "content-collection-widget",
        isViewAllRequired : true,
        logSender : "Content Collection Widget",
        iconCls: "contentCollection"
    },
    [Skilltron.model.CorporateWidgetKeys.CREATOR_ECONOMY] : {
        componentClass: SkilltronUI.view.corporate.CreatorEconomy.LandingPageWidget,
        widgetCtrCls: "creator-economy-widget",
        isViewAllRequired: false,
        logSender: "Creator Economy Widget",
        canShowHeader: false,
        iconCls: "contentCreator"
    }
};

Skilltron.model.CorporateWidgetIdentifiers.getWidgetTextForCurrentLocale = function (widgetConfig, textProperty) {
    /*
    structure of localeSettings object under widgetConfig
         "localeSettings": {
            "title": {
              "th": "หลักสูตรที่รอดำเนินการของฉัน",
              "bh-ind": "Kursus yang Menunggu Keputusan"
            }
          }
     */
    var currLanguage = Skilltron.app.AppHelper.retrieveUserLanguage();
    var textInLocale = (widgetConfig.localeSettings && widgetConfig.localeSettings[textProperty]) ? widgetConfig.localeSettings[textProperty][currLanguage] : "";
    return textInLocale || widgetConfig[textProperty] || "";
};

module.exports = Skilltron.model.CorporateWidgetIdentifiers;
