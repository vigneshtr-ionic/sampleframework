Utils.namespace("Skilltron.model.quiz");

Skilltron.model.quiz.QuizQuestion = (function () {
    var QuizQuestionClass = function (questionObject, difficultyLevel, sectionName, questionExplanationText, questionNo, quizQuestionMetadata, sectionId) {
        this.questionObject = questionObject;
        this.difficultyLevel = difficultyLevel || QuizQuestionClass.DifficultyLevels.MEDIUM;
        this.isQuestionValid = true;
        this.sectionName = (sectionName) || "Section 1";
        this.questionExplanationText = (questionExplanationText) || "";
        this.questionNo = questionNo;
        this.quizQuestionMetadata = (quizQuestionMetadata) || "";

        // Assign Ids
        this.questionId = 'q-{0}'.format(new Date().valueOf());
        this.quizQuestionMetadata = quizQuestionMetadata || "";
        this.questionObject.options.forEach(function (option, i) {
            option.tr_optionId = '{0}-o{1}-{2}'.format(this.questionId, i + 1, new Date().valueOf());
        }, this);
        this.sectionId = sectionId || null
    };

    //// Getter & Setter methods
    Utils.extend(QuizQuestionClass.prototype, {
        getQuestionId: function () {
            return this.questionId;
        },
        getSectionId() {
            return this.sectionId;
        },
        setSectionId(value) {
            this.sectionId = value
        },
        getOptionId: function (optionNumber) {
            return this.questionObject.options[optionNumber - 1].tr_optionId;
        },
        setQuestionNo:function (value) {
            this.questionNo = value;
        },
        getQuestionText: function () {
            return this.questionObject.question.itemText;
        },
        setQuestionText: function (newText) {
            this.questionObject.question.itemText = newText;
        },
        getOptionCount: function () {
            return this.questionObject.options.length;
        },
        getOptionText: function (optionNumber) {
            return this.questionObject.options[optionNumber - 1].itemText;
        },
        setOptionText: function (optionNumber, newText) {
            this.questionObject.options[optionNumber - 1].itemText = newText;
            this.questionObject.options[optionNumber - 1].tr_isNew = false;
        },
        isOptionPartOfCorrectAnswer: function (optionNumber) {
            return this.questionObject.getCorrectAnswers().includes(optionNumber);
        },
        isOptionParticipantAnswer: function (participantAnswers,optionNumber) {
            return participantAnswers.includes(optionNumber);
        },
        isCorrectAnswerIsNotPartOfParticipantAnswer: function (participantAnswers,optionNumber) {
            if (this.questionObject.getCorrectAnswers().includes(optionNumber)) {
                return !participantAnswers.includes(optionNumber);
            }
        },
        isOptionNew: function (optionNumber) {
            return this.questionObject.options[optionNumber - 1].tr_isNew;
        },
        getDifficultyLevel: function () {
            return this.difficultyLevel;
        },
        setDifficultyLevel: function (level) {
            this.difficultyLevel = level;
        },

        setQuestionExplanation:function (explanationObject) {
            this.questionExplanationText = explanationObject;
        },

        setOptions(options){
            this.questionObject.options = options;
        },

        getOption(optionNumber){
            return this.questionObject.options[optionNumber - 1];
        },

        getQuestionExplanationObject:function () {
            var toRender = "";
            if(this.questionExplanationText !== ""){
                toRender = this.questionExplanationText;
            }
            return toRender;
        },

        getQuestionExplanation:function(item) {
            item = typeof item !== "string"
                ? JSON.stringify(item) //converting to string if item is an object
                : item;

            try {
                item = JSON.parse(item); //checking if item is a JSON or not.
            } catch (e) {
                return item;
            }

            if (typeof item === "object" && item !== null) {
                var response =  DraftConvert.convertToHTML(Draft.convertFromRaw(item));
                var textArea = document.createElement('textarea');
                textArea.innerHTML = response;
                if(textArea.value.match("^<p>(.*)</p>") !== null) {
                    return textArea.value.match("^<p>(.*)</p>")[1];
                } else {
                    return textArea.value;
                }
            }

            return item;
        },

        setQuizQuestionMetadata(data){
            this.quizQuestionMetadata = data;
        },

        getQuizQuestionMetadata(){
            return this.quizQuestionMetadata;
        },

        //// Utility Methods
        addOption: function (optionText) {
            var newOption = new Heuristix.model.quiz.QuizQuestionContentItem({
                itemText: optionText
            });
            var optionsCount = this.questionObject.options.push(newOption);
            newOption.tr_optionId = '{0}-o{1}-{2}'.format(this.questionId, optionsCount, new Date().valueOf());
            newOption.tr_isNew = true;
        },

        removeOption: function (optionNumber) {
            this.questionObject.options.splice(optionNumber - 1, 1);
            var correctAnswers = Object.assign([],this.questionObject.z_correctAnswers);
            var correctAnswerIndex = correctAnswers.indexOf(optionNumber);
            if(correctAnswerIndex > -1) {
                correctAnswers.splice(correctAnswerIndex,1); //Removing the option from coreectAnswers if it is a correctAnswer
            }
            for(var i = 0; i <correctAnswers.length ; i++) { //Moving the subsequent correctAnswers one position back.
                if(correctAnswers[i] >= optionNumber) {
                    correctAnswers[i] = correctAnswers[i] - 1;
                }
            }

            this.setCorrectAnswers(correctAnswers);
        },

        validate: function () {
            var msgs = [];
            if (!this.getQuestionText()) {
                msgs.push(S.getLocaleText("quizView.participantView.questionEmpty"));
            }
            for (var o = 1; o <= this.getOptionCount(); o++) {
                var optionText = this.getOptionText(o);
                if (!optionText || optionText.length === 0) {
                    msgs.push(S.getLocaleText("quizView.participantView.optionEmpty").format(o));
                }
            }
            if(this.questionObject.getCorrectAnswers().indexOf(0) !== -1 || this.questionObject.getCorrectAnswers().length === 0) {
                msgs.push(S.getLocaleText("quizView.participantView.noCorrectAnswerSelected"));
            }

            this.isQuestionValid = msgs.length === 0;

            return msgs;
        },

        isValid: function (revalidate) {
            if (revalidate === true) {
                this.validate();
            }

            return this.isQuestionValid;
        },

        getSectionName: function(){
            return this.sectionName;
        },

        setCorrectAnswers: function (optionNumbers) {
            this.questionObject.z_correctAnswers = optionNumbers;
            if(optionNumbers.length>0){
                this.questionObject.correctAnswer = optionNumbers[0];
            } else {
                this.questionObject.correctAnswer = 0;
            }
        },

        getCorrectAnswers: function() {
            return this.questionObject.z_correctAnswers;
        },

        doesQuestionHaveMultipleCorrectAnswers: function () {
            return this.questionObject.getCorrectAnswers().length > 1;
        },

        resetAnswer: function () {
            this.participantAnswerData = {answers:[]};
            this.participantAnswerSaved = false;
            this.isCorrect = false;
        },

        isSameAs: function (question) {
            var isMirror = true;
            if(this.questionObject.options.length !== question.questionObject.options.length) {
                isMirror = false;
            } else {
                if(this.questionObject.z_correctAnswers.length !== question.questionObject.z_correctAnswers.length) {
                    isMirror = false;
                } else {
                    currentQuestionSortedQuestionOtions = this.questionObject.z_correctAnswers.sort(function (a, b) {
                        return a - b
                    });
                    questionSortedQuestionOtions = question.questionObject.z_correctAnswers.sort(function (a, b) {
                        return a - b
                    });
                    for (var i = 0; i < currentQuestionSortedQuestionOtions.length; i++) {
                        if (currentQuestionSortedQuestionOtions[i] !== questionSortedQuestionOtions[i]) {
                            isMirror = false;
                        }
                    }
                    if(this.difficultyLevel !== question.difficultyLevel) {
                        isMirror = false;
                    }
                }
            }
            return isMirror;
        }
    });


    //// STATIC
    QuizQuestionClass.curateAssetsInRichText = function (richText) {
        return richText.replace(/<img([\w\W]+?)>/g, function(img) {
            return img.replace(/src\s*=\s*['"]([A-Za-z0-9_.\/\-]+)['"]/, function (match, src) {//This regex will match only relative path in the src(without http/https)
                var assetUrl = Skilltron.app.AppHelper.getServerUrl("api/account/getFile/") + btoa(src);
                return "src=\"" + assetUrl + "\"";
            });
        });
    };

    QuizQuestionClass.getQuestionAsText=function(questionText){
        var itemText = "";
        if (!questionText.match(/<img/)) {
            var div = document.createElement("div");
            div.innerHTML = questionText;
            itemText = div.textContent || div.innerText || "";
        } else {
            var renderableRichText = Skilltron.model.quiz.QuizQuestion.curateAssetsInRichText(questionText);
            itemText =
                <div className="readonly-question-text"
                     dangerouslySetInnerHTML={{__html: renderableRichText.sanitizeForXSS()}}/>;
        }
        return itemText;
    }

    QuizQuestionClass.getQuestionAsTextForExport=function(questionText){
        var itemText = "";
        if (!questionText.match(/<img/)) {
            var div = document.createElement("div");
            div.innerHTML = questionText;
            itemText = div.textContent || div.innerText || "";
        } else {
            itemText = questionText;
             itemText = Skilltron.model.quiz.QuizQuestion.curateAssetsInRichText(questionText);

        }
        return itemText;
    }

    QuizQuestionClass.checkIfCustomTag = function(textToRender) {
        try {
            var div = document.createElement('div');
            div.innerHTML = textToRender;
            var elements = [];

            function getAllNonNativeElements(parent) {
                for (var i = 0; i < parent.children.length; i++) {
                    if (parent.children[i] instanceof HTMLUnknownElement) {
                        if (elements.indexOf(parent.children[i].tagName) === -1) {
                            elements.push(parent.children[i].tagName)
                        }
                        if (parent.children[i].children.length > 0) {
                            getAllNonNativeElements(parent.children[i]);
                        }
                    } else {
                        if (parent.children[i].children.length > 0) {
                            getAllNonNativeElements(parent.children[i]);
                        }
                    }
                }
            }

            getAllNonNativeElements(div);


            for (var i = 0; i < elements.length; i++) {
                var regString = "(<)(" + elements[i] + ".*?)(>)"
                var regex = new RegExp(regString, "ig");
                textToRender = textToRender.replace(regex, '&lt;$2&gt;')
            }
            return textToRender;
        }catch (e) {
            return textToRender;
        }
    }

    //// ENUMs
    QuizQuestionClass.DifficultyLevels = {
        EASY: 1,
        MEDIUM: 2,
        DIFFICULT: 3
    };

    QuizQuestionClass.QuestionTypes = {
        MULTIPLECHOICE: 1
    };

    return QuizQuestionClass;

})();

module.exports = Skilltron.model.quiz.QuizQuestion;
