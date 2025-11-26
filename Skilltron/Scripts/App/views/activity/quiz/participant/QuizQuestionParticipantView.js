Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizQuestionParticipantView = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        isAnswering: React.PropTypes.bool,
        isRevealed: React.PropTypes.bool,
        questions: React.PropTypes.array,
        currentQuestionNumber: React.PropTypes.number,
        onQuestionNavigation: React.PropTypes.func,
        gotoPreviousQuestion: React.PropTypes.func,
        gotoNextQuestion: React.PropTypes.func,
        onDone: React.PropTypes.func,
        onSubmit: React.PropTypes.func,
        onAnswerSelection: React.PropTypes.func,
        shouldRevelExplanation: React.PropTypes.bool,
        shouldRevealAnswerAfterAttempt: React.PropTypes.bool,
        shouldRevealCorrectnessOfSelectedOption: React.PropTypes.bool,
        showViewReportButton: React.PropTypes.bool,
        showSubmitAnswerButton: React.PropTypes.bool,
        onSubmitAnswer: React.PropTypes.func,
        showSubmitButton: React.PropTypes.bool,
        isUserNavigationDisabled: React.PropTypes.bool,
        allowOnlyForwardNavigation: React.PropTypes.bool,
        onSubmitAndNext: React.PropTypes.func,
        isTimedQuiz: React.PropTypes.bool,
        isPartialSubmissionAllowed: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isAnswering: false,
            isRevealed: false,
            onQuestionNavigation: Utils.emptyFn,
            gotoPreviousQuestion: Utils.emptyFn,
            gotoNextQuestion: Utils.emptyFn,
            onDone: Utils.emptyFn,
            onSubmit: Utils.emptyFn,
            onAnswerSelection: Utils.emptyFn,
            shouldRevelExplanation: false,
            shouldRevealAnswerAfterAttempt: false,
            shouldRevealCorrectnessOfSelectedOption: false,
            showViewReportButton: false,
            showSubmitAnswerButton: false,
            onSubmitAnswer: Utils.emptyFn,
            showSubmitButton: true,
            isMultiselectEnabled: false,
            isUserNavigationDisabled: false,
            allowOnlyForwardNavigation: false,
            onSubmitAndNext: Utils.emptyFn,
            isTimedQuiz: false,
            isPartialSubmissionAllowed:false
        };
    },

    getInitialState: function () {
        return {};
    },
    componentDidMount: function () {
        if (!Heuristix.support.isTablet() && !Heuristix.support.isMobilePhone() && !this.props.isUserNavigationDisabled) {
            document.addEventListener("keydown", this.checkPressedKey, false);
        }
    },

    componentWillUnmount: function () {
        if (!Heuristix.support.isTablet() && !Heuristix.support.isMobilePhone() && !this.props.isUserNavigationDisabled) {
            document.removeEventListener("keydown", this.checkPressedKey, false);
        }
    },

    render: function () {
        // Developer Note: the keys assigned to the components below are Critical for state management

        var questionToRender = this.props.questions[this.props.currentQuestionNumber - 1];
        var optionsHtml = [], uniqueKey, optionItem;
        var participantAnswers = questionToRender.getParticipantAnswers();
        for (var o = 1; o <= questionToRender.getOptionCount(); o++) {
            uniqueKey = "{0}-{1}".format(this.props.currentQuestionNumber, questionToRender.getOptionId(o));
            var correctMarker = undefined;
            if (questionToRender.isOptionPartOfCorrectAnswer(o)) {
                correctMarker = true
            } else if (questionToRender.isOptionParticipantAnswer(participantAnswers, o)) {
                correctMarker = false
            }
            if (this.props.shouldRevealCorrectnessOfSelectedOption && questionToRender.isCorrectAnswerIsNotPartOfParticipantAnswer(participantAnswers, o)) {
                correctMarker = undefined
            }
            var isEditable = true;
            if (this.props.shouldRevealAnswerAfterAttempt) {
                isEditable = !questionToRender.isAnswered();
            }
            optionItem = this.props.isAnswering && isEditable ?
                <SkilltronUI.view.quiz.OptionItem sno={o}
                                                  key={uniqueKey}
                                                  checkboxVisible={this.props.isAnswering}
                                                  canCheck={this.props.isAnswering}
                                                  canModify={false}
                                                  text={questionToRender.getOptionText(o)}
                                                  checked={questionToRender.checkIfParticipantAnswer(o)}
                                                  focused={false}
                                                  isImageAddable={true}
                                                  handleOptionChecked={this.setOptionAsCorrectAnswer}/> :
                <SkilltronUI.view.quiz.ParticipantQuizOptionItem sno={o}
                                                                 key={uniqueKey}
                                                                 text={questionToRender.getOptionText(o)}
                                                                 correctMarker={correctMarker}/>;

            optionsHtml.push(optionItem);
        }

        var questionDetailCls = "col-xs-12 col-sm-offset-2 col-sm-8 col-md-offset-3 col-md-6 question-detail ";
        if (this.props.isAnswering) {
            questionDetailCls += " quiz-answering-mode";
        }

        var isMultipleAnswerQuestion = questionToRender.doesQuestionHaveMultipleCorrectAnswers();
        var multipleAnswerMsg = S.getLocaleText("quizView.participantView.multiChoiceMsg");

        if (this.props.isRevealed || !isEditable) {
            questionDetailCls += " wide-mode";
            multipleAnswerMsg = S.getLocaleText("quizView.participantView.multiChoiceRevealedMsg");
        }

        /*
         * 1) Above question Show timer in answering mode or question navigator with answer correctness
         * 2) In submitted mode, show question difficulty
         * */

        uniqueKey = "{0}-{1}".format(this.props.currentQuestionNumber, questionToRender.getQuestionId());
        var isNextEnabled = true;
        if (this.props.isUserNavigationDisabled) {
            isNextEnabled = this.props.questions[this.props.currentQuestionNumber - 1].isAnswerSaved();
        }
        const isSubmitAnswerDisabled = !this.props.questions[this.props.currentQuestionNumber - 1].isAnswered();
        var cannotGotoPrevious = this.props.currentQuestionNumber === 1 || this.props.allowOnlyForwardNavigation,
            cannotGotoNext = (this.props.currentQuestionNumber === this.props.questions.length || !isNextEnabled || this.props.allowOnlyForwardNavigation);
        const isSubmitAndNextButtonDisabled = this.shouldDisableSubmitAndNextButton() && isSubmitAnswerDisabled;
        return (
            <div className={(this.props.ctrCls || "") + " question-detail-ctr participant-question-detail-ctr"}>
                <div
                    className={"previous-button navigation-buttons {0}".format(cannotGotoPrevious ? "disabled-btn" : "")}>
                    <AppButton buttonIconCls="icon-next-resp"
                               isNewIcon={true}
                               clickHandler={this.props.gotoPreviousQuestion} disabled={cannotGotoPrevious}/>
                </div>
                <div className="question-detail-inner-ctr participant-question-detail-inner-ctr"
                     data-dz-unique-id="participant-quiz-question-response-1749728919637"
                    >
                        
                    <SkilltronUI.view.quiz.ParticipantQuestionNavigator questions={this.props.questions}
                                                                        isNavigationDisabledForUnAnswered={this.props.isUserNavigationDisabled}
                                                                        currentQuestionNumber={this.props.currentQuestionNumber}
                                                                        showCorrectness={!this.props.isAnswering}
                                                                        allowOnlyForwardNavigation={this.props.allowOnlyForwardNavigation}
                                                                        onQuestionNavigation={this.props.onQuestionNavigation}/>
                    <div className="question-detail-wrapper answer-mode">
                        {isMultipleAnswerQuestion ? <div className={"multichoice-msg"}>
                            {multipleAnswerMsg}
                        </div> : ""}
                        <div className={questionDetailCls}>
                            <SkilltronUI.view.quiz.QuestionItem sno={this.props.currentQuestionNumber}
                                                                key={uniqueKey}
                                                                readonly={true}
                                                                isImageAddable={true}
                                                                text={questionToRender.getQuestionText()}/>
                            {optionsHtml}
                            <div className={"row text-center" + (!this.props.editable ? " hide" : "")}>
                                <AppButton
                                    buttonLabel={S.getLocaleText("quizView.participantView.addChoiceButtonLabel")}
                                    clickHandler={this.addNextOption}
                                    disabled={!this.state.allowOptionAddition}/>
                            </div>
                        </div>
                    </div>
                    {this.renderIsCorrectAnswer()}
                    {this.renderQuestionExplaination()}
                </div>
                <div className={"next-button navigation-buttons {0}".format(cannotGotoNext ? "disabled-btn" : "")}>
                    <AppButton buttonIconCls="icon-next-resp"
                               isNewIcon={true}
                               clickHandler={this.props.gotoNextQuestion} disabled={cannotGotoNext}/>
                </div>
                <SkilltronUI.view.quiz.QuizQuestionActionButtons readonly={!this.props.isAnswering}
                                                                 mode="participant"
                                                                 isNavigationButtonRequired={false}
                                                                 gotoPreviousQuestion={this.props.gotoPreviousQuestion}
                                                                 gotoNextQuestion={this.props.gotoNextQuestion}
                                                                 isNextEnabled={isNextEnabled}
                                                                 isPreviousEnabled={true}
                                                                 onSubmit={this.props.onSubmit}
                                                                 isSubmitRequired={this.props.showSubmitButton}
                                                                 onReport={this.props.onReport}
                                                                 onDone={this.props.onDone}
                                                                 showSubmitAnswerButton={this.props.showSubmitAnswerButton && !this.props.questions[this.props.currentQuestionNumber - 1].participantAnswerSaved}
                                                                 isSubmitAnswerDisabled={isSubmitAnswerDisabled}
                                                                 showViewReportButton={this.props.showViewReportButton}
                                                                 currentQuestionNumber={this.props.currentQuestionNumber}
                                                                 onSubmitAnswer={this.props.onSubmitAnswer}
                                                                 totalCount={this.props.questions.length}
                                                                 isSubmitAndNextButtonDisabled={isSubmitAndNextButtonDisabled}
                                                                 allowOnlyForwardNavigation={this.props.allowOnlyForwardNavigation}
                                                                 onSubmitAndNext={this.onSubmitAndNext}/>
            </div>);
    },

    /**
     * If forward navgation is enabled and partial submission is not allowed then disbale submit and next button.  
     * @returns {Boolean} true/false
     */
    shouldDisableSubmitAndNextButton : function () {
        return this.props.allowOnlyForwardNavigation && !this.props.isPartialSubmissionAllowed; 
    },
    
    // Data Change handlers
    setOptionAsCorrectAnswer: function (optionNumber) {
        this.props.onAnswerSelection(this.props.currentQuestionNumber, optionNumber);
    },

    onSubmitAndNext: function () {
        var me = this;
        if (this.props.questions[this.props.currentQuestionNumber - 1].isAnswered()) {
            this.props.onSubmitAndNext();
        } else {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                            ctrCls={"add-team-alert"}
                            yesButtonText={"common.proceed"}
                            onSubmit={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                                me.props.onSubmitAndNext();
                            }}
                            onCancel={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                            }}
                            messageText={S.getLocaleText("quizView.participantView.proceedWithoutAnswer")}/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        }
    },

    renderQuestionExplaination: function () {
        var questionToRender = this.props.questions[this.props.currentQuestionNumber - 1];
        var revealExplanation = false;
        if (this.props.shouldRevealAnswerAfterAttempt) {
            revealExplanation = questionToRender.isAnswered();
        }
        if ((!this.props.isAnswering && this.props.shouldRevelExplanation) || (revealExplanation && this.props.shouldRevelExplanation)) {
            var textToRender = questionToRender.getQuestionExplanation(questionToRender.getQuestionExplanationObject());
            var textElement = '';

            if (String.isRichText(textToRender) && !String.isRichTextEmpty(textToRender)) {
                var renderableRichText = Skilltron.model.quiz.QuizQuestion.curateAssetsInRichText(textToRender);
                textElement = <div className="readonly-question-explanation"
                                   dangerouslySetInnerHTML={{__html: renderableRichText.sanitizeForXSS()}}/>;
            } else if (!String.isRichText(textToRender) && textToRender && textToRender.trim().length > 0) {
                textElement = <div className="readonly-question-explanation">{textToRender}</div>;
            }

            if (textElement !== '') {
                return (
                    <div
                        className="explanation-container readonly-explanation-container col-xs-12 col-sm-offset-2 col-sm-8 col-md-offset-3 col-md-6">
                        <div className="title">{S.getLocaleText("common.explanation")}</div>
                        {textElement}
                    </div>
                );
            }
        }
        return "";
    },

    renderIsCorrectAnswer: function () {
        var questionToRender = this.props.questions[this.props.currentQuestionNumber - 1];
        if (!this.props.isAnswering || (questionToRender.isAnswerSaved() && !this.props.isTimedQuiz && (this.props.shouldRevealCorrectnessOfSelectedOption || this.props.shouldRevealAnswerAfterAttempt))) {
            var msg, iconCls, ctrCls;
            if (questionToRender.isCorrect) {
                msg = S.getLocaleText("quizView.participantView.correctAnswermessage");
                iconCls = "icon-correct";
                ctrCls = "correct-answer"
            } else {
                var participantAnswers = questionToRender.getParticipantAnswers();
                iconCls = "icon-alert";
                ctrCls = "wrong-answer";
                if (participantAnswers.length > 0) {
                    var correctAnswerList = ["A", "B", "C", "D", "E", "F"];
                    var sortedParticipantAnswers = [].concat(participantAnswers);
                    sortedParticipantAnswers.sort(function (a, b) {
                        return a - b;
                    })
                    var selectedAnswerList = sortedParticipantAnswers.map(function (item) {
                        return correctAnswerList[item - 1]
                    });
                    var answerString = selectedAnswerList.join(",");
                    var pos = answerString.lastIndexOf(',');
                    if (pos !== -1) {
                        answerString = answerString.substring(0, pos) + ' and ' + answerString.substring(pos + 1);
                    }
                    msg = S.getLocaleText("quizView.participantView.wrongAnswerMessage").format(answerString);
                } else {
                    msg = S.getLocaleText("quizView.participantView.noAnswerSelectedMessage")
                }
            }

            return (
                <div className={"col-xs-12 col-sm-offset-2 col-sm-8 col-md-offset-3 col-md-6 answer-validity-message"}>
                    <SkilltronUI.view.quiz.ParticipantAnswerValidityMessage message={msg}
                                                                            iconCls={iconCls}
                                                                            ctrCls={ctrCls}/>
                </div>)
        }
        return "";
    },

    checkPressedKey: function (e) {
        e = e || window.event;
        if (e.keyCode === 37 && this.props.currentQuestionNumber !== 1) { // Returns true if left arrow is pressed
            this.props.gotoPreviousQuestion();
        } else if (e.keyCode === 39 && this.props.currentQuestionNumber !== this.props.questions.length) { // Returns true if right arrow is pressed
            this.props.gotoNextQuestion();
        }

    }
});
