Utils.namespace("Skilltron.model.flashcard");

Skilltron.model.flashcard.FlashcardQuestion = (function () {

    var FlashcardQuestionClass = function (config) {
        config = config || {};
        this.isMandatory = typeof config.isMandatory === "undefined" || config.isMandatory;
        this.correctOption = config.correctOption || "";
        this.score = config.score || 0;
        this.negativeScore = config.negativeScore || 0;
        this.isTimed = config.isTimed || false;
        this.duration = config.duration || 0; //in seconds
        this.type = config.type || FlashcardQuestionClass.Types.SINGLE_CHOICE;
        //private property
        this.__multiOptions = [];
        if(this.type === FlashcardQuestionClass.Types.MULTI_CHOICE){
            this.__multiOptions = JSON.parse(this.correctOption || "[]");
        }else if(this.type === FlashcardQuestionClass.Types.SINGLE_CHOICE){
            this.__multiOptions = [this.correctOption];
        }
        this.explanation = config.explanation || '';
        this.reattemptCount = config.reattemptCount || 0;
    };

    Utils.extend(FlashcardQuestionClass.prototype, {
        setIsMandatory: function(flag){
            this.isMandatory = !!flag;
        },
        getIsMandatory: function(){
            return this.isMandatory;
        },
        setCorrectOption: function(optionId, include){
            if(this.type === FlashcardQuestionClass.Types.SINGLE_CHOICE){
                this.correctOption = optionId;
                this.__multiOptions = [optionId];
            }else if(this.type === FlashcardQuestionClass.Types.MULTI_CHOICE){
                if(include){
                    this.__multiOptions = this.__multiOptions.concat(optionId);
                } else {
                    this.__multiOptions = this.__multiOptions.filter(function(opt){ return opt !== optionId; });
                }
                this.correctOption = JSON.stringify(this.__multiOptions);
            }
        },
        getCorrectOption: function(){
            return this.__multiOptions;
        },
        getDuration: function(){
            return this.duration;
        },
        setDuration: function(duration){
            this.duration = duration;
        },
        isCorrect: function(options){
            if(this.getIsMatchOptions()){
                return options.filter(function(pageItems){
                    var matchedGroups = pageItems.reduce(function(groupMap, pageItem){
                        groupMap[pageItem.itemContent.group] = '';
                        return groupMap;
                    }, {});
                    return Object.keys(matchedGroups).length !== 1 || pageItems.length <= 1;
                }).length === 0;
            }else{
                return this.getCorrectOption().filter(function(opt){
                    return options.indexOf(opt) === -1
                }).length === 0 
                && (this.getCorrectOption().length === options.length);
            }
        },
        computeScore: function(selectedOptions){
            if(this.isCorrect(selectedOptions)){
                return this.score;
            }else{
                return this.negativeScore;
            }
        },
        getScore: function(){
            return this.score;
        },
        setScore: function(score){
            this.score = score;
        },
        getNegativeScore: function(){
            return this.negativeScore;
        },
        setNegativeScore: function(score){
            this.negativeScore = score;
        },
        getIsMultiChoice: function(){
            return this.type === FlashcardQuestionClass.Types.MULTI_CHOICE;
        },
        getIsMatchOptions: function(){
            return this.type === FlashcardQuestionClass.Types.MATCH_OPTIONS;
        },
        setQuestionType: function(type){
            this.type = type || FlashcardQuestionClass.Types.SINGLE_CHOICE;
            if(type === FlashcardQuestionClass.Types.SINGLE_CHOICE){
                this.correctOption = this.__multiOptions[0] || "";
                this.__multiOptions = this.__multiOptions.slice(0, 1);
            } else if(type === FlashcardQuestionClass.Types.MULTI_CHOICE) {
                this.correctOption = JSON.stringify(this.__multiOptions);
            }
        },
        getExplanation: function(){
            return this.explanation;
        },
        setExplanation: function(val){
            this.explanation = val;
        },
        hasExplanation: function(){
            if(this.explanation && typeof this.explanation !== "undefined"){
                content = this.explanation;
                var el = document.createElement('div');
                el.innerHTML = content;
                //below code is to remove line break &#8203; added by froala
                text = el.innerText.trim().replace(/​/g, '');
                return text !== '';
            }
            return false;
        },
        setReattemptCount: function(val){
            this.reattemptCount = val;
        },
        getReattemptCount: function(){
            return this.reattemptCount;
        }
    });

    FlashcardQuestionClass.Types = {
        SINGLE_CHOICE: 1,
        MULTI_CHOICE: 2,
        MATCH_OPTIONS: 3
    };

    return FlashcardQuestionClass;

})();

module.exports = Skilltron.model.flashcard.FlashcardQuestion;
