Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.VideoOverlayQuizQuestion = React.createClass({
    propTypes: {
        videoActivityId: React.PropTypes.number.isRequired,
        interactiveQuestion: React.PropTypes.object.isRequired,
        editable: React.PropTypes.bool,
        readOnlyMode: React.PropTypes.bool,
        onQuestionClose: React.PropTypes.func,
        onQuestionUpdate: React.PropTypes.func,
        onRemoveQuestion: React.PropTypes.func,
        rewatchClipFromPreviousCuepoint: React.PropTypes.func,
        deletable:React.PropTypes.bool,
        nextQuestionProjectsOn: React.PropTypes.number,
        allowSelectiveEdit:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            editable: false,
            readOnlyMode: false,
            deletable:false,
            onQuestionClose: Utils.emptyFn,
            onQuestionUpdate: Utils.emptyFn,
            onRemoveQuestion: Utils.emptyFn,
            nextQuestionProjectsOn:0,
            allowSelectiveEdit:false
        };
    },

    getInitialState: function () {
          var questionToRender = new Skilltron.model.quiz.QuizQuestion(this.props.interactiveQuestion.cloneQuestionObject()),
            optionCount = questionToRender.getOptionCount();
        return {
            questionToRender: questionToRender,
            allowOptionAddition: optionCount < 6,
            allowOptionRemoval: optionCount > 2,
            // if question is readOnlyMode the select correctAnswer default
            selectedAnswer: (!this.props.readOnlyMode) ? questionToRender.participantAnswer : questionToRender.questionObject.getCorrectAnswers()[0],
            deleteConfirmationShown: false,
            userConfirmationShown: false,
            answerSubmitted: false,
            didSkillMasterUpdatedQuestion: false,
            invalidQuestionPopup: null,
            isOptionEdited:false
        };
    },

    render: function () {
        var time = moment("2015-01-01").startOf('day')
            .milliseconds(this.props.interactiveQuestion.timeToProjectQuestion)
            .format('mm:ss');
        var isAnswerCorrect = this.state.questionToRender.questionObject.isCorrectAnswer([this.state.selectedAnswer]);
        var activeColor = (this.props.editable || this.props.allowSelectiveEdit) ? "master":"";
        if(this.state.answerSubmitted){
          if (isAnswerCorrect) {
            activeColor ="correct";
          }else{
            activeColor ="incorrect";
          }
        }
        var readonly = (this.props.readOnlyMode)?"read-only ":"";
        return (
                <div className="video-interactive-question question-detail-ctr">
                    <div className="question-detail-inner-ctr">
                        <div className={"video-overlay-interactive-question"}>
                            <div className={"question-info "+activeColor}>
                                 <div className="question-marker-container  ">
                                     <AppIcon iconCls="icon-questions" ctrCls="question-info-icon"/>
                                     <div className="summary-text">{S.getLocaleText("widgets.videoOverlayQuizQuestion.questionInfoText").format(time)}</div>
                                 </div>

                                <SkilltronUI.view.quiz.QuestionItem
                                    sno={1}
                                    tabIndex={1}
                                    readonly={!this.props.allowSelectiveEdit}
                                    text={this.state.questionToRender.getQuestionText()}
                                    handleTextChange={this.updateQuestionText}/>
                                <div className="icons-container">
                                  <AppButton buttonCls={"close-btn" + ((this.props.editable ||  this.props.readOnlyMode || this.props.allowSelectiveEdit) ? "" : " hide")}
                                              clickHandler={this.hideInteractiveQuestion} buttonIconCls="icon-close-delete"/>
                                  <AppButton buttonCls={"close-btn deletion-icon" + ((this.props.deletable) ? "" : " hide")}
                                  clickHandler={this.promptUserForDeleteConfirmation} buttonIconCls="icon-trash"/>
                                </div>
                            </div>
                            <div className={"question-detail "+readonly+activeColor}>
                                {(!this.state.answerSubmitted) ?
                                    this.renderInteractiveQuestion() : this.renderInteractiveQuestionResult()
                                }
                            </div>
                            {this.displayDeleteConfirmation()}
                            {this.displayUserConfirmation()}
                        </div>
                    </div>
            </div>);
    },

    hideInteractiveQuestion: function (e) {
        e.stopPropagation();
        if (this.props.editable || this.props.allowSelectiveEdit) {
            // this.props.onQuestionAddition();
            if (this.hasQuestionBeenEdited() || this.state.isOptionEdited) {
                this.setState({
                    userConfirmationShown: true
                });
            } else {
                  this.props.onQuestionClose();
            }
        } else if (this.props.readOnlyMode) { // if readOnlyMode  then dismiss question
          this.props.onQuestionClose();
        }
    },

    hasQuestionBeenEdited: function () {
        var originalQuestion = this.props.interactiveQuestion.questionObject,
            currentQuestion = this.state.questionToRender.questionObject;

        var isNotChanged = originalQuestion.question.itemText == currentQuestion.question.itemText;
        if (isNotChanged) {
            isNotChanged = originalQuestion.options.length == currentQuestion.options.length;
        }
        if (isNotChanged) {
            for (var i = 0; i < originalQuestion.options.length; i++) {
                isNotChanged = originalQuestion.options[i].itemText == currentQuestion.options[i].itemText;
                if (isNotChanged) {
                    continue;
                }
            }
        }
        if (isNotChanged) {
            isNotChanged = originalQuestion.getCorrectAnswers()[0] === currentQuestion.getCorrectAnswers()[0];
        }

        return !isNotChanged;
    },

    renderInteractiveQuestion: function () {
        var optionsHtml = this.props.editable || this.props.allowSelectiveEdit ? this.optionsHtmlForMaster() : this.optionsHtmlForLearner();

        var invalidQuestion = "";

        if(this.state.invalidQuestionPopup){
            invalidQuestion = (<span className="invalid-question-container">{this.state.invalidQuestionPopup}</span>);
        }
        return (
            <div>
                {optionsHtml}
                {invalidQuestion}
                <div className={"row text-center" + (!this.props.editable ? " hide" : "")}>
                  <AppButton buttonLabel={S.getLocaleText("widgets.videoOverlayQuizQuestion.nextOption")} clickHandler={this.addNextOption} buttonCls="add-button"
                    buttonIconCls="icon-add2"  disabled={!this.state.allowOptionAddition}
                    />
                  <AppButton buttonLabel={S.getLocaleText("common.proceed")} clickHandler={this.updateQuestion} buttonCls="action"
                    buttonIconCls="icon-next"/>
                </div>
            </div>
        );
    },

    renderInteractiveQuestionResult: function () {
        var isAnswerCorrect = this.state.questionToRender.questionObject.isCorrectAnswer([this.state.selectedAnswer]),
            toRender;
        if (isAnswerCorrect) {
            toRender = (
                <div className="row text-center">
                    <AppIcon iconCls="icon-correct" ctrCls="icon-wrong"/>
                    <div className="summary-text-correct">{S.getLocaleText("widgets.videoOverlayQuizQuestion.correctAnswer")}</div>
                </div>);
        } else {
            toRender = (
                <div className="row text-center">
                    <AppIcon iconCls="icon-wrong" ctrCls="icon-wrong"/>
                    <div className="summary-text">{S.getLocaleText("widgets.videoOverlayQuizQuestion.wrongAnswer")}</div>
                        <AppButton buttonLabel={S.getLocaleText("widgets.videoOverlayQuizQuestion.reWatchClip")} clickHandler={this.rewatchClip}
                               />
                    <AppButton buttonLabel={S.getLocaleText("widgets.videoOverlayQuizQuestion.reTakeQuestion")} clickHandler={this.retakeQuestion}
                               />
                </div>);
        }
        return (
            <div className="interactive-quiz-question-result">
                {toRender}
            </div>
        );
    },

    optionsHtmlForMaster: function () {
        var questionToRender = this.state.questionToRender;
        var optionsHtml = [], uniqueKey;
        for (var o = 1; o <= questionToRender.getOptionCount(); o++) {
            uniqueKey = "{0}-{1}".format(questionToRender.questionObject.questionId, questionToRender.getOptionId(o));
            optionsHtml.push(
                <SkilltronUI.view.quiz.OptionItem sno={o}
                                                  key={uniqueKey}
                                                  tabIndex={o + 1}
                                                  checkboxVisible={this.props.editable || questionToRender.isOptionPartOfCorrectAnswer(o)}
                                                  canCheck={this.props.editable}
                                                  checked={questionToRender.isOptionPartOfCorrectAnswer(o)}
                                                  canModify={this.props.editable || this.props.allowSelectiveEdit}
                                                  text={questionToRender.getOptionText(o)}
                                                  isCheckBoxChangeRequired={false}
                                                  focused={Heuristix.support.os.desktop && questionToRender.isOptionNew(o)}
                                                  handleOptionRemoval={this.removeOptionFromQuestion}
                                                  handleTextChange={this.updateOptionText}
                                                  handleOptionChecked={this.setOptionAsCorrectAnswerForMaster}
                                                  allowOptionRemoval={this.state.allowOptionRemoval && this.props.editable}/>);
        }
        return optionsHtml;
    },

    optionsHtmlForLearner: function () {
        var questionToRender = this.state.questionToRender;
        var optionsHtml = [], uniqueKey;

        for (var o = 1; o <= questionToRender.getOptionCount(); o++) {
            uniqueKey = "{0}-{1}".format(questionToRender.questionObject.questionId, questionToRender.getOptionId(o));
            optionsHtml.push(
                <SkilltronUI.view.quiz.OptionItem sno={o}
                                                  key={uniqueKey}
                                                  checkboxVisible={this.props.isAnswering}
                                                  canCheck={this.props.isAnswering}
                                                  canModify={false}
                                                  text={questionToRender.getOptionText(o)}
                                                  checked={o === this.state.selectedAnswer}
                                                  focused={false}
                                                  handleOptionChecked={this.setOptionAsCorrectAnswerForLearner}/>);
        }
        return optionsHtml;
    },

    rewatchClip: function (e) {
        e.stopPropagation();
        this.props.rewatchClipFromPreviousCuepoint(this.props.interactiveQuestion.timeToProjectQuestion/1000);
    },

    retakeQuestion: function (e) {
        e.stopPropagation();
        this.setState({answerSubmitted: false});
    },

    updateQuestionText: function (newText) {
        var question = this.state.questionToRender;
        question.setQuestionText(newText);
        this.setState({
            questionToRender: question
        });
    },

    promptUserForDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            deleteConfirmationShown: true
        });
    },

    removeOptionFromQuestion: function (optionNumber) {
        var question = this.state.questionToRender;
        question.removeOption(optionNumber);
        this.setState({
            questionToRender: question
        }, function () {
            this.checkAndEnableOptionButtons();
        });
    },

    updateOptionText: function (optionNumber, newText) {
        var question = this.state.questionToRender;
        var oldOptionText=question.getOptionText(optionNumber);
        question.setOptionText(optionNumber, newText);
        this.setState({
            questionToRender: question,
            isOptionEdited:oldOptionText.trim()!==newText.trim()
        });
    },

    setOptionAsCorrectAnswerForMaster: function (optionNumber) {
        var question = this.state.questionToRender;
        question.setCorrectAnswers([optionNumber]);
        this.setState({
            questionToRender: question
        });
    },

    addNextOption: function () {
        var question = this.state.questionToRender;
        question.addOption("");
        this.setState({
            questionToRender: question
        }, function () {
            this.checkAndEnableOptionButtons();
        });
    },

    checkAndEnableOptionButtons: function () {
        var checkAndInvertStateVariable = function (stateVariable, valueToCheck) {
            if (this.state[stateVariable] === valueToCheck) {
                var newState = {};
                newState[stateVariable] = !valueToCheck;
                this.setState(newState);
            }
        };

        // Check option count to determine if user can be allowed to add more options or not
        var optionCount = this.state.questionToRender.getOptionCount();

        if (optionCount === 2) {
            checkAndInvertStateVariable.call(this, "allowOptionRemoval", true);
        } else if (optionCount > 2 && optionCount < 6) {
            checkAndInvertStateVariable.call(this, "allowOptionAddition", false);
            checkAndInvertStateVariable.call(this, "allowOptionRemoval", false);
        } else if (optionCount === 6) {
            checkAndInvertStateVariable.call(this, "allowOptionAddition", true);
        }
    },

    submitAnswer: function () {
        var questionToRender = this.state.questionToRender;
        var answerMetadata = {
            answer: this.state.selectedAnswer,
            isCorrect: questionToRender.questionObject.isCorrectAnswer([this.state.selectedAnswer])
        };
        this.props.submitAnswerRemotely(answerMetadata, this.props.interactiveQuestion);
        if (questionToRender.questionObject.isCorrectAnswer([this.state.selectedAnswer])) {
            var me = this;
            var timeoutPeriod = 5000;
            if (this.props.nextQuestionProjectsOn !== 0) {
                timeoutPeriod = Math.min(5000, this.props.nextQuestionProjectsOn - this.props.interactiveQuestion.timeToProjectQuestion - 100);
            }
            setTimeout(function () {
                me.props.onQuestionClose();
             }, timeoutPeriod);
        }
        this.setState({answerSubmitted: true});
    },

    setOptionAsCorrectAnswerForLearner: function (optionNumber) {
        //update option only if it is not in readonly mode
        if (!this.props.readOnlyMode) {
            //for learner
            if (optionNumber !== this.state.selectedAnswer) {
                this.setState({
                    selectedAnswer: optionNumber
                }, function () {
                    this.submitAnswer();
                });
                // this.props.onAnswerSelection(this.props.currentQuestionNumber, optionNumber);
            }
        }
    },

    displayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.deleteConfirmationShown) {
            var time = moment("2015-01-01").startOf('day')
                .milliseconds(this.props.interactiveQuestion.timeToProjectQuestion)
                .format('mm:ss');
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="confirmation-alert">
                        <div className="module-buttons-container">
                            <div className="heading-text">
                                {S.getLocaleText("widgets.videoOverlayQuizQuestion.getRidOfQuestion").format(time)}
                            </div>
                            <AppButton buttonLabel="common.yesButton"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-okay"
                                       clickHandler={this.removeQuestion}/>
                            <AppButton buttonLabel="common.noButton"
                                       buttonCls="text-uppercase secondary-button"
                                       buttonIconCls="icon-close-delete"
                                       clickHandler={this.cancelDeletion}/>
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    displayUserConfirmation: function () {
        var toRender = "";
        if (this.state.userConfirmationShown) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="confirmation-alert">
                        <div className="module-buttons-container">
                                <div className="heading-text">{S.getLocaleText("widgets.videoOverlayQuizQuestion.questionChangeConfirmation")}</div>
                                
                            <AppButton buttonLabel={S.getLocaleText("common.discardChanges")}
                                    buttonCls="secondary-outline-button"
                                    clickHandler={this.discardQuestionChanges}/>
                            <AppButton buttonLabel={S.getLocaleText("common.saveAndClose")}
                                    clickHandler={this.updateQuestion}/>
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    updateQuestion: function () {

        var isQuestionValid = this.state.questionToRender.questionObject.validateQuestion();
        var isNew = this.props.interactiveQuestion.isNew(),
            generatedQuestionId = this.props.interactiveQuestion.questionId, me = this;
        this.props.interactiveQuestion.setQuestionObject(this.state.questionToRender.questionObject);
        var interactiveVideoQuestionObj = {
            questionId: isNew ? 0 : this.props.interactiveQuestion.questionId,
            questionObject: this.props.interactiveQuestion.serializeForDataSave(),
            questionContextType: 1,
            questionContextID: this.props.videoActivityId
        };


        var questionInvalidPopup = this.props.interactiveQuestion.isQuestionValidPopupValue();

        var saveInteractiveQuestionOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/saveInteractiveQuestionsForActivity"),
            parameterString: JSON.stringify(interactiveVideoQuestionObj),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();

                var savedQuestionResponse = JSON.parse(responseText),
                    updatedQuestion = Skilltron.model.video.VideoInteractiveQuestion.
                        deserializeFromSavedData(savedQuestionResponse);
                me.props.onQuestionUpdate(isNew, updatedQuestion, generatedQuestionId);
            }
        });
        if(questionInvalidPopup.length == 0){
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("widgets.videoOverlayQuizQuestion.saveInteractiveQuestionInProgress")});
            saveInteractiveQuestionOperation.submitRequest();
        }else{
            this.setState({invalidQuestionPopup:questionInvalidPopup});
        }
    },

    removeQuestion: function () {
        this.setState({
            deleteConfirmationShown: false
        });

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("widgets.videoOverlayQuizQuestion.removeInteractiveQuestionInProgress")});
        var me = this, questionIdToRemove = this.props.interactiveQuestion.questionId;
        var deleteInteractiveQuestion = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/deleteInteractiveQuestionForActivity/{0}"
                .format(this.props.interactiveQuestion.questionId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(responseText);
                me.props.onRemoveQuestion(questionIdToRemove);
            }
        });
        deleteInteractiveQuestion.submitRequest();
    },

    cancelDeletion: function () {
        this.setState({
            deleteConfirmationShown: false
        });
    },

    discardQuestionChanges: function () {
        this.setState({
            userConfirmationShown: false
        }, function () {
            this.props.onQuestionClose();
        });
    }

});
