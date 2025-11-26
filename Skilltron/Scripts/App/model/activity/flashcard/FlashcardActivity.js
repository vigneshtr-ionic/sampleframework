Utils.namespace("Skilltron.model.flashcard");

Skilltron.model.flashcard.FlashcardActivity = (function (parentClass) {

    var FlashcardActivityClass = function (config) {
        config = config || {};
        this.activityId = config.activityId;
        this.activityMetaData =  config.activityMetaData || "";
        this.flashcardPages = this.initFlashActivity(config.flashcardPages || []);
        this.usageAnalytics = this.parseAnalytics(config.usageAnalytics || []);
        this.isComplete = config.isComplete === true; // Learner property
        this.isMandatory =  config.isMandatory !== false;
        this.isPublished = config.isPublished || false;
        this.isValid = config.isValid || false;
        this.cumulativeTimeSpent = config.cumulativeTimeSpent || 0;
    };

    Utils.extendClass(parentClass, FlashcardActivityClass);

    Utils.extend(FlashcardActivityClass.prototype, {
        initFlashActivity:function(pageCollection){
            return pageCollection.map(function(pageItem){
                return new Skilltron.model.flashcard.FlashcardPage(pageItem);
            });
        },
        addNewPage:function(){
            var toSavePage = new Skilltron.model.flashcard.FlashcardPage({
                isNew: true,
                pageSequence: this.flashcardPages.length + 1
            });
            this.flashcardPages.push(toSavePage);
            return toSavePage;
        },
        removePageFromActivity:function(item){
            this.flashcardPages.findAndRemove(function (pageItem) {
                return pageItem.pageId === item.pageId;
            });
        },
        parseAnalytics: function (analyticsData) {
            var usageAnalytics = [];
            analyticsData.forEach(function (data) {
                if (data && data.length > 0) {
                    usageAnalytics.push(JSON.parse(data));
                } else {
                    console.warn("Encountered an empty analytics usage entry for document activityId = {0}. Ignoring."
                        .format(this.activityId));
                }
            });
            return usageAnalytics;
        },
        isEmpty: function(){
            return this.flashcardPages.filter(function(page) {
                return page.isEmpty();
            }).length > 0;
        },
        isFlashcardActivityValid: function(){
            return !this.isEmpty();
        },
        getAllQuestionResponses: function(){
            return this.flashcardPages
                .filter(function(page){ return page.isQuiz(); })
                .map(function(page){ return page.pageMetaData.questionResponse; });
        },
        isAllQuestionsAnswered: function(ignoreNonMandatory){
            return this.getUnansweredPages(ignoreNonMandatory).length === 0;
        },
        getUnansweredPages: function(ignoreNonMandatory){
            return this.flashcardPages
                .filter(function(page){
                    return !ignoreNonMandatory || page.isMandatory()
                })
                .filter(function(page){
                    if(page.isUnanswered()){
                        return true;
                    }
                    return false;
                });
        },
        hasQuiz: function(){
            return this.flashcardPages.findIndex(function(page){ return page.isQuiz(); }) !== -1;
        },
        hasScore: function(){
            var questions = this.flashcardPages.filter(function(page){ return page.isQuiz()});
            return questions.length > 0
                && questions.findIndex(function(page){ 
                    return page.pageMetaData.questionConfig.getScore() !== 0
                        || page.pageMetaData.questionConfig.getNegativeScore() !== 0
                }) !== -1;
        }
    });

    return FlashcardActivityClass;

})(Skilltron.model.Activity);

module.exports = Skilltron.model.flashcard.FlashcardActivity;
