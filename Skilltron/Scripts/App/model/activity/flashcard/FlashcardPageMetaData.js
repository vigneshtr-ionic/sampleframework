Utils.namespace("Skilltron.model.flashcard");

Skilltron.model.flashcard.FlashcardPageMetaData = (function () {

    var FlashcardPageMetaDataClass = function (config) {
        config = config || {};
        this.templateId = config.templateId || '';
        this.backgroundUrl = config.backgroundUrl || '';
        this.backgroundOpacity = config.backgroundOpacity || 100; 
        this.consumableBackgroundUrl = config.consumableBackgroundUrl || '';
        this.isQuizTemplate = config.isQuizTemplate || false;
        this.questionId = config.questionId || 0;
        this.contentAlignment = config.contentAlignment || FlashcardPageMetaDataClass.ALIGNMENT_TYPES.NONE
        this.questionConfig = new Skilltron.model.flashcard.FlashcardQuestion(config.questionConfig);
        this.questionResponse = this.isQuiz() ? new Skilltron.model.flashcard.FlashcardQuestionResponse(config.questionResponse) : null;
    };
    Utils.extend(FlashcardPageMetaDataClass.prototype, {
        getQuestionId: function(){
            return this.questionId;
        },
        setBackgroundUrl: function (data) {
            this.backgroundUrl = data.url;
            this.consumableBackgroundUrl = data.consumableUrl;
        },
        clearBackgroundUrl: function(){
            this.backgroundUrl = '';
            this.consumableBackgroundUrl = '';
            this.backgroundOpacity = 100;
        },
        getBackgroundUrl: function () {
            return this.consumableBackgroundUrl;
        },
        setBackgroundOpacity: function(opacity){
            this.backgroundOpacity = opacity;
        },
        getBackgroundOpacity: function(){
            return this.backgroundOpacity;
        },
        setTemplateId: function (templateId) {
            this.templateId = templateId;
        },
        getTemplateId: function () {
            return this.templateId;
        },
        markAsQuizTemplate: function(){
            this.isQuizTemplate = true;
            this.setQuestionResponse({});
        },
        unmarkQuizTemplate: function(){
            this.isQuizTemplate = false;
        },
        isQuiz: function(){
            return this.isQuizTemplate;
        },
        setQuestionType: function(type){
            this.questionConfig.setQuestionType(type);
        },
        setCorrectOption: function(optionId, flag){
            this.questionConfig.setCorrectOption(optionId, flag);
        },
        getCorrectOption: function(){
            return this.questionConfig.getCorrectOption();
        },
        setQuestionResponse: function(response){
            if(!(response instanceof Skilltron.model.flashcard.FlashcardQuestionResponse)){
                response = new Skilltron.model.flashcard.FlashcardQuestionResponse(response)
            }
            this.questionResponse = response;
        },
        isMandatory: function(){
            return this.questionConfig.getIsMandatory();
        },
        isCorrect: function(options){
            return this.questionConfig.isCorrect(options);
        },
        canReattemptQuiz: function(){
            return this.isQuiz()
                && this.questionResponse.isAnswered()
                && !this.questionResponse.isCorrect
                && (this.questionConfig.getReattemptCount() >= this.questionResponse.getTotalAttempts());
        }
    });
    FlashcardPageMetaDataClass.ALIGNMENT_TYPES = {
        NONE: 0,
        CENTER: 1,
        FLEX_START: 2,
        FLEX_END: 3,
        SPACE_AROUND: 4,
        SPACE_BETWEEN: 5,
        SPACE_EVENLY: 6
    };

    return FlashcardPageMetaDataClass;
})();

module.exports = Skilltron.model.flashcard.FlashcardPageMetaData;