Utils.namespace("Skilltron.model.quiz");

Skilltron.model.quiz.QuizSettings = (function () {

    var QuizSettingsClass = function (config) {
        config = config || {};

        this.launchCount = config.launchCount;
        this.answerTiming = config.answerTiming;
        this.isRevealedBenchmarkReport = config.isRevealedBenchmarkReport || false;
        this.allowPartialSubmission = config.allowPartialSubmission || false;
        this.allowedDuration = config.allowedDuration || (Skilltron.app.AppHelper.learnerInsideLiveClass() ? 10 : -1); // In minutes, -1 for untimed quiz
        this.shouldJumbleQuestion = config.shouldJumbleQuestion || false;
        this.shouldRevelExplanation = config.shouldRevelExplanation || false;
        this.shouldRevealExplanationByQuestion = config.shouldRevealExplanationByQuestion || false;
        this.passCriteria = config.passCriteria || "";
        this.markingScheme = (config.markingScheme || this.getDefaultMarkingScheme()).map(function (item) {
            return new Skilltron.model.quiz.QuizQuestionDifficultyLevel(item);
        });
        this.selectAllQuestions = (config.selectAllQuestions !== false); // todo set default as false
        this.questionBreakdown = config.questionBreakdown || [];
        this.selectedQuestionCollection = config.selectedQuestionCollection || [];
        this.differentQuestionForLearners = config.differentQuestionForLearners || false;
        this.questionRandomisedBasedOn = config.questionRandomisedBasedOn || Skilltron.model.quiz.QuizSettings.RandomisedState.SECTION_DIFFICULTY_BOTH;
        this.questionCount = config.questionCount || null;
        this.reattemptsAllowed = config.reattemptsAllowed || 0;
        this.isPassNeeded = config.isPassNeeded || false;
        this.isReattemptToBeatScore = config.isReattemptToBeatScore || false;
        this.isProctoredQuiz = config.isProctoredQuiz || false;
        this.canHideResults = config.canHideResults || false;
        this.allowOnlyForwardNavigation = config.allowOnlyForwardNavigation || false;
        this.canEditPassCriteria = config.canEditPassCriteria || false;
        this.defaultQuizLanguage = config.defaultQuizLanguage || "";
        this.isRevealCorrectnessOfOption = config.isRevealCorrectnessOfOption || false;
    };

    Utils.extend(QuizSettingsClass.prototype, {
        getDefaultMarkingScheme: function () {
            return [
                {
                    difficultyLevelId: Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY,
                    get difficultyLevelName() {
                        return S.getLocaleText("quizView.difficultyLevels.easy")
                    },
                    positivePoints: 1,
                    negativePoints: 0
                },
                {
                    difficultyLevelId: Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM,
                    get difficultyLevelName() {
                        return S.getLocaleText("quizView.difficultyLevels.medium")
                    },
                    positivePoints: 2,
                    negativePoints: 0
                },
                {
                    difficultyLevelId: Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT,
                    get difficultyLevelName() {
                        return S.getLocaleText("quizView.difficultyLevels.difficult")
                    },
                    positivePoints: 3,
                    negativePoints: 0
                }
            ];
        },

        setMarkingSchemePoints: function (difficultyLevelId, pointType, points) {
            var markingSchemeItem = this.getMarkingSchemeForDifficultyLevel(difficultyLevelId);
            if (markingSchemeItem) {
                markingSchemeItem.setPoints(pointType, points);
            }
        },

        getMarkingScheme: function () {
            return this.markingScheme;
        },

        getMarkingSchemeForDifficultyLevel: function (difficultyLevelId) {
            var markingSchemeItem = this.markingScheme.find(function (item) {
                return item.difficultyLevelId === difficultyLevelId;
            });
            return markingSchemeItem;
        },

        setAllowedDuration: function (newAllowedDuration) {
            this.allowedDuration = newAllowedDuration;
        },

        setPassCriteriaValue: function (newPassCriteriaValue) {
            this.passCriteria = newPassCriteriaValue;
        },

        setReattemptValue: function (value) {
            this.reattemptsAllowed = value;
        },

        getAllowedDuration: function () {
            return this.allowedDuration;
        },

        getSettingValue: function (settingCategory) {
            var settingValue;
            switch (settingCategory) {
                /*case Skilltron.model.quiz.QuizSettings.Categories.LAUNCH_COUNT:
                    settingValue = this.launchCount;
                    break;
                case Skilltron.model.quiz.QuizSettings.Categories.ANSWER_TIMING:
                    settingValue = this.answerTiming;
                    break;*/
                case Skilltron.model.quiz.QuizSettings.Categories.ALLOWED_DURATION:
                    settingValue = this.allowedDuration;
                    break;
                case Skilltron.model.quiz.QuizSettings.Categories.MARKING_SCHEME:
                    settingValue = this.markingScheme;
                    break;
                default:
                    console.warn("No setting value available for category " + settingCategory);
                    break;
            }
            return settingValue;
        },

        setSettingValue: function (settingCategory, settingValue) {
            switch (settingCategory) {
                /*case Skilltron.model.quiz.QuizSettings.Categories.LAUNCH_COUNT:
                    this.launchCount = settingValue;
                    break;
                case Skilltron.model.quiz.QuizSettings.Categories.ANSWER_TIMING:
                    this.answerTiming = settingValue;
                    break;*/
                case Skilltron.model.quiz.QuizSettings.Categories.ALLOWED_DURATION:
                    this.allowedDuration = settingValue;
                    break;
                case Skilltron.model.quiz.QuizSettings.Categories.MARKING_SCHEME:
                    this.markingScheme = settingValue;
                    break;
                default:
                    console.warn("No setting available for category " + settingCategory);
                    break;
            }
        },

        getNumberOfQuestionsToLaunch: function (questionCount) {
            /*var toAnswer = this.getSettingValue(Skilltron.model.quiz.QuizSettings.Categories.LAUNCH_COUNT);
            return toAnswer.type === "all" ? questionCount : toAnswer.value;*/
            var toReturn = (this.questionCount !== null) ? this.questionCount : questionCount;
            return toReturn;
            // return questionCount;
        },

        shouldDisplayAllQuestionsToLearner: function () {
            return this.selectAllQuestions;
        },

        isRandomisedOnSectionsAndDifficulty: function functionName() {
            return (this.questionRandomisedBasedOn === Skilltron.model.quiz.QuizSettings.RandomisedState.SECTION_DIFFICULTY_BOTH);
        },

        setRandomisedSelection: function (value) {
            this.questionRandomisedBasedOn = value;
            this.questionBreakdown = [];
        },

        resetQuestionBreakDown: function () {
            this.questionBreakdown = [];
            this.selectedQuestionCollection = [];
        },

        setQuestionCount: function (value) {
            this.questionCount = value;
        },

        setQuizproctoredValue: function (value) {
            this.isProctoredQuiz = value;
        },

        setDefaultQuizLanguage(language){
            this.defaultQuizLanguage = language;
        },

        getDefaultQuizLanguage(){
            return this.defaultQuizLanguage;
        },

        clone: function () {
            var quizSettingsMirror = Object.assign({}, this);
            quizSettingsMirror.markingScheme = this.markingScheme.map(function (scheme) {
                var markingScheme = Object.assign({}, scheme);
                return markingScheme;
            });

            quizSettingsMirror.questionBreakdown = this.questionBreakdown.map(function (item) {
                var questionBreakdown = Object.assign({}, item);
                return questionBreakdown;
            });
            quizSettingsMirror.selectedQuestionCollection = [];
            this.selectedQuestionCollection.forEach(function (item) {
                quizSettingsMirror.selectedQuestionCollection.push(item);
            });

            return new Skilltron.model.quiz.QuizSettings(JSON.parse(JSON.stringify(quizSettingsMirror)));
        },

        getSelectedQuestionIds: function (questions) {
            //calculate random questions at client side so that all learners get same question  set
            var selectedQuestions = [];
            var filterCriteriaCollection = this.questionBreakdown;
            var sectionListing = questions.groupBy(function (questionItem) {
                return questionItem?.sectionId;
            });
            var difficultyListing = questions.groupBy(function (questionItem) {
                return questionItem.difficultyLevel;
            });

            if (this.isRandomisedOnSectionsAndDifficulty()) {
                filterCriteriaCollection.forEach(function (criteriaItem) {
                    var selectedSection = sectionListing.find(function (sectionItem) {
                        return (sectionItem.key.replace(/['"]+/g, '') == criteriaItem.id);
                    });

                    criteriaItem.valueCollection.forEach(function (difficultyLevelBreakdown) {
                        var sectionLevelDifficultyListing = selectedSection?.values.filter(function (sectionLevelQuestion) {
                            return (sectionLevelQuestion.difficultyLevel === difficultyLevelBreakdown.id);
                        });
                        if (sectionLevelDifficultyListing.length > 0) {
                            var selectedRandomisedQuestions = this.getRandomQuestion(sectionLevelDifficultyListing, difficultyLevelBreakdown.value);
                            selectedQuestions = selectedQuestions.concat(selectedRandomisedQuestions);
                        }
                    }, this);
                }, this);
            } else {
                filterCriteriaCollection.forEach(function (criteriaItem) {
                    var selectedDifficultyItem = difficultyListing.find(function (sectionItem) {
                        return (parseInt(sectionItem.key) == criteriaItem.id);
                    });
                    if (selectedDifficultyItem) {
                        selectedQuestions = selectedQuestions.concat(this.getRandomQuestion(selectedDifficultyItem.values, criteriaItem.value));
                    }
                }, this);
            }

            var selectedQuestionIds = selectedQuestions.map(function (questionItem) {
                return questionItem.questionNo;
            });

            return selectedQuestionIds;
        },



    // https://stackoverflow.com/questions/19269545/how-to-get-n-no-elements-randomly-from-an-array
    getRandomQuestion: function (fromArray, count) {
        var result = new Array(count),
            len = fromArray.length,
            taken = new Array(len);

        while (count--) {
            var x = Math.floor(Math.random() * len);
            result[count] = fromArray[x in taken ? taken[x] : x];
            taken[x] = --len in taken ? taken[len] : len;
        }
        return result;
    },

        isReattemptAllowed: function (currentAttemptCount) {
            if ((this.reattemptsAllowed !== 0 && currentAttemptCount <= this.reattemptsAllowed) || this.reattemptsAllowed === -1) {
                return true;
            }

            return false;
        },

        isMandatoryPassEnabled: function (isMandatory) {
            var isMandatoryPassEnabled = false;
            if (isMandatory && this.reattemptsAllowed >= 0 && this.passCriteria && this.isPassNeeded) {
                isMandatoryPassEnabled = true;
            }
            return isMandatoryPassEnabled;
        }

    });

    //// ENUMs
    QuizSettingsClass.Categories = {
        ALLOWED_DURATION: 1,
        MARKING_SCHEME: 2
    };

    QuizSettingsClass.RandomisedState = {
        SECTION_DIFFICULTY_BOTH: 1,
        DIFFICULTY_ONLY: 2
    };

    return QuizSettingsClass;

})();

module.exports = Skilltron.model.quiz.QuizSettings;
