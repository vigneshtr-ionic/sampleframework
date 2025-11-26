import getErrorMessage from '../../../../App/errors/baseErrorCode';
import { isJSON } from '../../../helpers/JsonHelper';
Utils.namespace("Skilltron.ui.quiz");

Skilltron.ui.quiz.QuizDataHelper = (function () {

    var QUIZ_TYPES = {
        OFFLIVE: 1,
        LIVE: 2
    };

    var _saveQuiz = function (quizId, quizData, onSaveCompletion) {
        var quizMetaData = JSON.stringify(quizData.quizSettings),
            quizStatus = quizData.viewStatus,
            createdBy = quizData.user.userId,
            isRevealed = quizData.isRevealed,
            questionCount = quizData.quizQuestions.length,
            questions = [],
            isQuizValid = quizData.isQuizValid;
        const groupQuestions = [...new Set(quizData.quizQuestions?.map(q => q.sectionName))];

        quizData.quizQuestions.forEach(function (q, i) {
            const newSectionId = (groupQuestions?.findIndex(s => s === q.sectionName)) + 1;
            questions.push({
                questionNo: i + 1,
                serializedString: Heuristix.Serializer.serialize(q.questionObject),
                questionType: Skilltron.model.quiz.QuizQuestion.QuestionTypes.MULTIPLECHOICE,
                difficultyLevel: q.difficultyLevel,
                sectionName: q.sectionName,
                sectionId: q?.sectionId || newSectionId || null,
                questionExplanationText: q.questionExplanationText,
                quizQuestionMetadata: q.quizQuestionMetadata ? JSON.stringify(q.quizQuestionMetadata) : ""
            });
        });

        var dataToSave = {
            quizId: quizId,
            quizType: QUIZ_TYPES.OFFLIVE,
            status: quizStatus,
            createdBy: createdBy,
            questionCount: questionCount,
            quizMetaData: quizMetaData,
            isMandatory: quizData.isMandatory,
            isRevealed: isRevealed,
            questions: questions,
            isValid: isQuizValid,
            isPublished: quizData.isPublished
        };

        var saveQuizOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/save"),
            parameterString: JSON.stringify(dataToSave),
            callback: onSaveCompletion
        });
        saveQuizOperation.submitRequest();
    };

    var _retrieveQuiz = function (quizId, userName, onFetch, language = null) {
        onFetch = onFetch || Utils.emptyFn;
        var processQuizData = function (data) {
            var quizData = JSON.parse(data);
            var quizQuestions = [];
            var dataToReturn = {
                viewStatus: Skilltron.ui.quiz.QuizViewStates.DRAFT,
                quizQuestions: quizQuestions
            };
            if (quizData) {
                quizData.questions.forEach(function (question) {
                    var questionObject = Heuristix.Serializer.deSerialize(question.serializedString);
                    questionObject.curateData(); // Reg backward compatibility for Quiz question object with z_correctAnswers
                    let quizQuestionMetadata = (question.quizQuestionMetadata) ? JSON.parse(question.quizQuestionMetadata) : '';
                    var quizQuestion = new Skilltron.model.quiz.QuizQuestion(questionObject, question.difficultyLevel, question.sectionName, question.questionExplanationText, question.questionNo, quizQuestionMetadata, question.sectionId);
                    quizQuestions.push(quizQuestion);
                });

                dataToReturn.viewStatus = quizData.status;
                dataToReturn.quizSettings = (quizData.quizMetaData) ? new Skilltron.model.quiz.QuizSettings(JSON.parse(quizData.quizMetaData)) : new Skilltron.model.quiz.QuizSettings();
                dataToReturn.isMandatory = quizData.isMandatory;
                dataToReturn.isRevealed = quizData.isRevealed;
                dataToReturn.isPersonalized = quizData.isPersonalized; // ONLY FOR EDU FLOW
                dataToReturn.isPublished = quizData.isPublished;
                dataToReturn.activityId = quizId;
                if(language){
                    dataToReturn.contentLanguage = language;
                }
            } else {
                dataToReturn.exists = false;
            }
            onFetch(dataToReturn);
        };

        var getQuizOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getQuiz/{0}".format(quizId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: userName,
            callback: processQuizData
        });
        getQuizOperation.submitRequest();
    };

    var _retrieveQuizForParticipant = function (quizId, participantUserId, userName, dbPointer,moduleId,isHostedModule, onFetch, isReattempt) {
        onFetch = onFetch || Utils.emptyFn;
        isReattempt = isReattempt || false;
        var processQuizParticipantData = function (data) {
            var dataToReturn;

            var quizParticipantData = JSON.parse(data);
            var quizResponseData = null;
            if(!isReattempt){
                quizResponseData = JSON.parse(quizParticipantData.metaData);
                var quizResponseDataLocal = Skilltron.app.AppHelper.retriveQuizParticipantFromLocal(dbPointer, participantUserId, quizId);
                if(quizResponseDataLocal && quizResponseData && quizResponseDataLocal.TimeLeftToComplete < quizResponseData.TimeLeftToComplete){
                    quizResponseData = quizResponseDataLocal;
                }
            }

            var quizQuestionAnswers = [];
            dataToReturn = {
                analyticsId: quizParticipantData.analyticsId,
                attemptCount: quizParticipantData.attemptCount,
                viewStatus: quizParticipantData.participantStatus || Skilltron.ui.quiz.QuizParticipantViewStates.NOT_STARTED,
                quizQuestionAnswers: quizQuestionAnswers,
                isRevealed: quizParticipantData.isRevealed,
                currentQuestionNumber: quizResponseData ? quizResponseData.currentQuestionToView : 1,
                timeLeftToComplete: quizResponseData ? quizResponseData.TimeLeftToComplete  - (15 *1000) : null, // this is penalty time reduced if user enter and leaves
                identityResult: quizParticipantData.identityResult,
                modifiedResult: quizParticipantData.modifiedResult,
                isTimeLeftToCompleteHasValue: quizResponseData ? quizResponseData.TimeLeftToComplete>0 : false
            };

            var responseQuestionList = quizResponseData ? quizResponseData.responseQuestionList : null;

            var isMultiselectEnabledForLearner = false;
            quizParticipantData.questionAnswers.forEach(function (questionAnswer,i) {
                var questionObject = Heuristix.Serializer.deSerialize(questionAnswer.serializedString);
                questionObject.curateData(); // Reg backward compatibility for Quiz question object with z_correctAnswers
                var quizQuestionAnswer = new Skilltron.model.quiz.QuizQuestionAnswer({
                    questionObject: questionObject,
                    difficultyLevel: questionAnswer.difficultyLevel,
                    participantAnswerData: questionAnswer.participantAnswerData ? JSON.parse(questionAnswer.participantAnswerData) : null,
                    isCorrect: questionAnswer.isCorrect,
                    questionNo: questionAnswer.questionNo,
                    sectionName: questionAnswer.sectionName,
                    questionExplanationText: questionAnswer.questionExplanationText
                });
                if(responseQuestionList != null){
                    var responsedAnswer = responseQuestionList.find(function(question){
                        return question.questionNumber === questionAnswer.questionNo
                    });
                    if(responsedAnswer != null && responsedAnswer.participantAnswers != null && responsedAnswer.participantAnswers?.length > 0){
                        quizQuestionAnswer.setParticipantAnswers(responsedAnswer.participantAnswers);
                    }
                }

                if (questionObject.getCorrectAnswers().length > 1) {
                    isMultiselectEnabledForLearner = true;
                }
                quizQuestionAnswers.push(quizQuestionAnswer);
            });
            dataToReturn.isMultiselectEnabledForLearner = isMultiselectEnabledForLearner;
            dataToReturn.quizSettings = new Skilltron.model.quiz.QuizSettings(JSON.parse(quizParticipantData.quizMetaData));

            if(quizResponseData != null){
                dataToReturn.quizResponseToSave = quizResponseData;
            }
           
            var quizResponseData = {
                TimeLeftToComplete: null,
                currentQuestionToView: 1
            }
            if(quizQuestionAnswers){
                quizResponseData["responseQuestionList"] = quizQuestionAnswers.map(function(quizQuestion){
                    return {
                        questionNumber: quizQuestion.questionNo,
                        participantAnswers: null
                    }
                })
            }
            dataToReturn.quizResponseToSave = quizResponseData;
           

            onFetch(dataToReturn);
        };

        var getParticipantQuizOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/quiz/getQuizForParticipant?quizId=${quizId}&isLearner=true&isReattempt=${isReattempt}&moduleId=${moduleId}&isHostedModule=${isHostedModule}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: userName,
            callback: processQuizParticipantData
        });
        getParticipantQuizOperation.submitRequest({
            scope: this,
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                if(response.errorCode == "DIS_Quiz_006"){
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("quizView.learner.quizInprogressErrorMsg"),
                        okButtonClickHandler: Skilltron.app.AppHelper.navigateToUrl("/l/landingpage")
                    });
                    }
            }});
    };

    var _submitQuizResponsesForParticipant = function (quizId, participantUserId, questionAnswersToSubmit, timeSpent, isLastAttempt,moduleId, isHostedModule,metadata, onComplete) {
        var dataToSave = {
            quizId: quizId,
            isLastAttempt: isLastAttempt,
            participantUserId: participantUserId,
            questionAnswers: [],
            timeSpent: timeSpent,
            metadata:metadata,
        };

        questionAnswersToSubmit.forEach(function (questionAnswer, i) {
            var isCorrect = questionAnswer.isRight(true);
            questionAnswer.setCorrect(isCorrect);
            dataToSave.questionAnswers.push({
                questionNo: questionAnswer.getQuestionNo(),
                participantAnswerData: JSON.stringify(questionAnswer.getParticipantAnswerData()),
                quizResponse: Skilltron.app.EncryptionHelper.doAESEncryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, "{0}+{1}".format(isCorrect, new Date().valueOf()))
            });
        });

        var submitOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/quiz/submitQuizResponsesForParticipant?moduleId=${moduleId}&isHostedModule=${isHostedModule}`),
            parameterString: JSON.stringify(dataToSave),
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: function (data) {
                var result = JSON.parse(data);
                if (result.status) {
                    var evaluatedQuestionAnswers = [].concat(questionAnswersToSubmit);
                    onComplete(evaluatedQuestionAnswers, result.assignedRemedials);
                }
            }
        });
        submitOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                let response = JSON.parse(responseText);
                response = isJSON(response) ? JSON.parse(response) : isJSON(response?.message) ? JSON.parse(response?.message) : response; 
                const prevHistoryUrl = Skilltron.app.AppHelper.getLastPrevHistoryURL();
                if(response){
                    Skilltron.app.AppHelper.clearPrevHistory(prevHistoryUrl);
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: getErrorMessage(response?.errorCode) || response?.message,
                        okButtonClickHandler: (response.errorCode == "DIS_Quiz_006" || response.errorCode == "DIS_Quiz_010")? Skilltron.app.AppHelper.navigateToUrl("/l/landingpage") : () => Skilltron.app.AppHelper.navigateToUrl(prevHistoryUrl, true, true) 
                    });
                }
            },
        });

    };

    var _saveQuizResponsesForParticipant = function (quizId, participantUserId, questionAnswersToSubmit, timeSpent, onComplete, quizResponse, moduleId, isHostedModule) {
        var dataToSave = {
            quizId: quizId,
            participantUserId: participantUserId,
            questionAnswers: [],
            timeSpent: timeSpent,
            metaData: quizResponse
        };
        
        questionAnswersToSubmit.forEach(function (questionAnswer, i) {
            var isCorrect = questionAnswer.isRight(true);
            questionAnswer.setCorrect(isCorrect);
            dataToSave.questionAnswers.push({
                questionNo: questionAnswer.getQuestionNo(),
                participantAnswerData: JSON.stringify(questionAnswer.getParticipantAnswerData()),
                quizResponse: Skilltron.app.EncryptionHelper.doAESEncryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, "{0}+{1}".format(isCorrect, new Date().valueOf()))
            });
        });

        var submitOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/quiz/saveQuizResponsesForParticipant?moduleId=${moduleId}&isHostedModule=${isHostedModule}`),
            parameterString: JSON.stringify(dataToSave),
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: function (data) {
                var result = JSON.parse(data);
                if (result) {
                    var evaluatedQuestionAnswers = [].concat(questionAnswersToSubmit);
                    onComplete(evaluatedQuestionAnswers);
                }
            }
        });
        submitOperation.submitRequest({
            scope: this,
            offlineNotAvailableHandler: function () { // For offline mode, assume responses have been submitted
                var evaluatedQuestionAnswers = [].concat(questionAnswersToSubmit);
                setTimeout(function () {
                    onComplete(evaluatedQuestionAnswers);
                }, 1000);
            },
            errorHandler: function (status, statusText, responseText) {
                let response = JSON.parse(responseText);
                response = isJSON(response) ? JSON.parse(response) : isJSON(response?.message) ? JSON.parse(response?.message) : response; 
                const prevHistoryUrl = Skilltron.app.AppHelper.getLastPrevHistoryURL();
                if(response){
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: getErrorMessage(response?.errorCode) || response?.message,
                        okButtonClickHandler: ()=>{
                            Skilltron.app.AppHelper.clearPrevHistory(prevHistoryUrl);
                            Skilltron.app.AppHelper.navigateToUrl("/l/landingpage")
                        }
                    });
                }
            }
        });

    };

    var _retrieveQuizAnalyticsForParticipant = function (quizId, onFetch) {
        onFetch = onFetch || Utils.emptyFn;
        var processQuizData = function (data) {
            var quizData = JSON.parse(data);
            onFetch(quizData);
        };

        var getQuizOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getQuizOverallParticipantAnalyitics/{0}".format(quizId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: processQuizData
        });
        getQuizOperation.submitRequest();
    };
    
    var _toValidateQuiz = function(moduleStatus,isValidQuizStructure)
    {
        const { States } = Skilltron.model.skill.SkillModule;
        var isDraftOrReopened = (moduleStatus === States.DRAFT || moduleStatus === States.REOPENED); //to check whether the module is in draft or reopened state
        var isPublishedOrRepublished = (moduleStatus === States.PUBLISHED || moduleStatus === States.REPUBLISHED) && isValidQuizStructure; // to check whether the quiz has valid structure when the module is in published or republished state.
        return (isDraftOrReopened || isPublishedOrRepublished)

    };

    return {
        saveQuiz: _saveQuiz,
        retrieveQuiz: _retrieveQuiz,
        retrieveQuizForParticipant: _retrieveQuizForParticipant,
        submitQuizResponsesForParticipant: _submitQuizResponsesForParticipant,
        saveQuizResponsesForParticipant: _saveQuizResponsesForParticipant,
        retrieveQuizAnalyticsForParticipant: _retrieveQuizAnalyticsForParticipant,
        toValidateQuiz: _toValidateQuiz
    };
})();
