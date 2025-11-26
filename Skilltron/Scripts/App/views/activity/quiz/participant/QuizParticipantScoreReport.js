Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizParticipantScoreReport = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        questions: React.PropTypes.array.isRequired,
        quizSettings: React.PropTypes.object.isRequired,
        onReview: React.PropTypes.func,
        showReview: React.PropTypes.bool,
        quizId: React.PropTypes.number.isRequired,
        onDone: React.PropTypes.func,
        attemptCount: React.PropTypes.number,
        onQuizReattempt: React.PropTypes.func,
        identityResult: React.PropTypes.string,
        modifiedResult: React.PropTypes.string,
        canHideResults: React.PropTypes.bool,
        shouldRevealCorrectnessOfSelectedOption: React.PropTypes.bool,
        checkAndSetIfUserScoredPerfectScore: React.PropTypes.func
    },
    getInitialState: function () {
        return {
            viewState: 1, // 1: Score report , 2 :Benchmark Report,
            showMarkingScheme: false,
            showReattemptConfirmation: false
        }

    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onReview: Utils.emptyFn,
            onDone: Utils.emptyFn,
            onQuizReattempt: Utils.emptyFn,
            identityResult: null,
            modifiedResult: null,
            canHideResults: false,
            shouldRevealCorrectnessOfSelectedOption: false,
            checkAndSetIfUserScoredPerfectScore: Utils.emptyFn
        };
    },
    render: function () {
        var quizParticipantAnswerSummaryObject = new Skilltron.model.quiz.QuizParticipantAnswerSummary(this.props.questions, this.props.quizSettings);
        var isNormal = true;
        var difficultylevel = this.props.questions[0].difficultyLevel;
        for (var i = 1; i <= this.props.questions.length - 1; i++) {
            if (difficultylevel !== this.props.questions[i].difficultyLevel) {
                isNormal = false;
                break;
            }
        }
        if (isNormal) {
            return <div className={"learner-quiz-score-view"}>
                {this.renderNormalView(quizParticipantAnswerSummaryObject)}
                {this.renderReattemptConfirmationPopup()}
            </div>
        } else {
            return <div className={"learner-quiz-score-view"}>
                {this.renderDifficultyWiseBreakDownView(quizParticipantAnswerSummaryObject)}
                {this.renderReattemptConfirmationPopup()}
            </div>
        }
    },

    renderNormalView: function (quizParticipantAnswerSummaryObject) {
        var headerSection = this.renderHeader(quizParticipantAnswerSummaryObject, true);
        var buttonList = this.renderActionButtons(quizParticipantAnswerSummaryObject);
        if (quizParticipantAnswerSummaryObject.getTotalScore() > 0 && !this.props.canHideResults) {
            return (
                <div
                    className={"corp-quiz-score-view {0}".format(this.props.quizSettings.isProctoredQuiz && this.props.identityResult != null ? "show-identified-score" : "")}>
                    {headerSection}
                    <div className={"user-score-view"}>
                        <div className={"question-status-ctr first right"}>
                            <div className={"question-status"}>
                                <AppIcon ctrCls={"answer-icon"} iconCls={"icon-okay"}/>
                                {S.getLocaleText("quizView.learner.scorereport.rightCountLabel").format(quizParticipantAnswerSummaryObject.getTotalRightCount())}
                            </div>
                            <div className={"questions-status-score"}>
                                {S.getLocaleText("quizView.learner.scorereport.scoreCountLabel").format(quizParticipantAnswerSummaryObject.getTotalRightAnswerScore())}
                            </div>
                        </div>
                        <div className={"question-status-ctr wrong"}>
                            <div className={"question-status"}>
                                <AppIcon ctrCls={"answer-icon"} iconCls={"icon-close-delete"}/>
                                {S.getLocaleText("quizView.learner.scorereport.wrongCountLabel").format(quizParticipantAnswerSummaryObject.getTotalWrongCount())}
                            </div>
                            <div className={"questions-status-score"}>
                                {S.getLocaleText("quizView.learner.scorereport.scoreCountLabel").format(quizParticipantAnswerSummaryObject.getTotalWrongAnswerScore())}
                            </div>
                        </div>
                        <div className={"question-status-ctr unanswered"}>
                            <div className={"question-status"}>
                                <AppIcon ctrCls={"answer-icon"} iconCls={"icon-remove"}/>
                                {S.getLocaleText("quizView.learner.scorereport.unAnsweredCountLabel").format(quizParticipantAnswerSummaryObject.getTotalUnansweredCount())}
                            </div>
                            <div className={"questions-status-score"}>
                                {S.getLocaleText("quizView.learner.scorereport.scoreCountLabel").format(0)}
                            </div>
                        </div>
                    </div>
                    {this.getIdentityResult()}
                    {buttonList}
                </div>)
        } else {
            return this.getSurveyScoreView(buttonList)
        }
    },

    renderDifficultyWiseBreakDownView: function (quizParticipantAnswerSummaryObject) {
        var headerSection = this.renderHeader(quizParticipantAnswerSummaryObject, false);
        var buttonList = this.renderActionButtons(quizParticipantAnswerSummaryObject);
        if (quizParticipantAnswerSummaryObject.getTotalScore() > 0 && !this.props.canHideResults) {
            return (
                <div
                    className={"corp-quiz-score-view {0}".format(this.props.quizSettings.isProctoredQuiz && this.props.identityResult != null ? "show-identified-score" : "")}>
                    {headerSection}
                    <div className={"user-score-view difficuly-breakdown-view"}>
                        <div className={"question-status-ctr {0}".format(!this.state.showMarkingScheme ? "first" : "")}>
                            <div className={"difficulty-type-ctr"}>
                                <AppIcon ctrCls={"stat-icon"} iconCls={"icon-difficulty-easy"} isNewIcon={true}/>
                                {S.getLocaleText("quizView.learner.scorereport.easyLabel")}
                            </div>
                            <div className={"difficulty-lvl-score-view"}>
                                <div className={"user-score"}>
                                    <div className={"total-questions"}>
                                        {S.getLocaleText("quizView.learner.scorereport.totalQuestionCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelTotalCount(0))}
                                    </div>
                                    <div className={"total-score"}>
                                        {S.getLocaleText("quizView.learner.scorereport.scoreCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelScore(0))}
                                    </div>
                                </div>
                                <div className={"user-question-status-ctr"}>
                                    <div className={"right"}>
                                        {S.getLocaleText("quizView.learner.scorereport.rightCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelRightCount(0))}
                                    </div>
                                    <div className={"wrong"}>
                                        {S.getLocaleText("quizView.learner.scorereport.wrongCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelWrongCount(0))}
                                    </div>
                                    <div className={"unanswered"}>
                                        {S.getLocaleText("quizView.learner.scorereport.unAnsweredCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelUnAnsweredQuestions(0))}
                                    </div>
                                </div>
                            </div>
                        </div>
                        <div className={"question-status-ctr"}>
                            <div className={"difficulty-type-ctr"}>
                                <AppIcon ctrCls={"stat-icon"} iconCls={"icon-difficulty-medium"} isNewIcon={true}/>
                                {S.getLocaleText("quizView.learner.scorereport.mediumLabel")}
                            </div>
                            <div className={"difficulty-lvl-score-view"}>
                                <div className={"user-score"}>
                                    <div className={"total-questions"}>
                                        {S.getLocaleText("quizView.learner.scorereport.totalQuestionCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelTotalCount(1))}
                                    </div>
                                    <div className={"total-score"}>
                                        {S.getLocaleText("quizView.learner.scorereport.scoreCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelScore(1))}
                                    </div>
                                </div>
                                <div className={"user-question-status-ctr"}>
                                    <div className={"right"}>
                                        {S.getLocaleText("quizView.learner.scorereport.rightCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelRightCount(1))}
                                    </div>
                                    <div className={"wrong"}>
                                        {S.getLocaleText("quizView.learner.scorereport.wrongCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelWrongCount(1))}
                                    </div>
                                    <div className={"unanswered"}>
                                        {S.getLocaleText("quizView.learner.scorereport.unAnsweredCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelUnAnsweredQuestions(1))}
                                    </div>
                                </div>
                            </div>
                        </div>
                        <div className={"question-status-ctr"}>
                            <div className={"difficulty-type-ctr"}>
                                <AppIcon ctrCls={"stat-icon"} iconCls={"icon-difficulty-difficult"} isNewIcon={true}/>
                                {S.getLocaleText("quizView.learner.scorereport.difficultLabel")}
                            </div>
                            <div className={"difficulty-lvl-score-view"}>
                                <div className={"user-score"}>
                                    <div className={"total-questions"}>
                                        {S.getLocaleText("quizView.learner.scorereport.totalQuestionCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelTotalCount(2))}
                                    </div>
                                    <div className={"total-score"}>
                                        {S.getLocaleText("quizView.learner.scorereport.scoreCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelScore(2))}
                                    </div>
                                </div>
                                <div className={"user-question-status-ctr"}>
                                    <div className={"right"}>
                                        {S.getLocaleText("quizView.learner.scorereport.rightCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelRightCount(2))}
                                    </div>
                                    <div className={"wrong"}>
                                        {S.getLocaleText("quizView.learner.scorereport.wrongCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelWrongCount(2))}
                                    </div>
                                    <div className={"unanswered"}>
                                        {S.getLocaleText("quizView.learner.scorereport.unAnsweredCountLabel").format(quizParticipantAnswerSummaryObject.getDifficultyLevelUnAnsweredQuestions(2))}
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                    <div className={"marking-scheme-ctr {0}".format(!this.state.showMarkingScheme ? "collapsed" : "")}>
                        <div className={"heading"} onClick={this.showQuizMarkingScheme}>
                            <div className="heading-text">{S.getLocaleText("quizView.quizSettings.markingSchemeLabel")}
                                <AppButton buttonIconCls="icon-next-resp" isNewIcon={true}
                                           buttonCls={"accordion-icon action-button {0}".format(this.state.showMarkingScheme ? "up-arrow" : "down-arrow")}/>
                            </div>
                        </div>
                        <div className={"marking-schemes {0}".format(this.state.showMarkingScheme ? "show" : "hide")}>
                            <div className={"marking-scheme-row "}>
                                <div className={"user-answer-status"}></div>
                                <div className={"marking-scheme"}>
                                    <div className={"difficluty-type txt-disabled"}>
                                        {S.getLocaleText("quizView.learner.scorereport.easyLabel")}
                                    </div>
                                    <div className={"difficluty-type txt-disabled"}>
                                        {S.getLocaleText("quizView.learner.scorereport.mediumLabel")}
                                    </div>
                                    <div className={"difficluty-type txt-disabled"}>
                                        {S.getLocaleText("quizView.learner.scorereport.hardLabel")}
                                    </div>
                                </div>
                            </div>
                            <div className={"marking-scheme-row border-bottom-grey"}>
                                <div className={"user-answer-status right"}>
                                    <AppIcon ctrCls={"answer-icon"} iconCls={"icon-okay"}/>
                                    {S.getLocaleText("quizView.learner.scorereport.rightLabel")}
                                </div>
                                <div className={"marking-scheme"}>
                                    <div className={"difficluty-type align-left"}>
                                        {this.props.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY).positivePoints}
                                    </div>
                                    <div className={"difficluty-type"}>
                                        {this.props.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM).positivePoints}
                                    </div>
                                    <div className={"difficluty-type align-right"}>
                                        {this.props.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT).positivePoints}
                                    </div>
                                </div>
                            </div>
                            <div className={"marking-scheme-row "}>
                                <div className={"user-answer-status wrong"}>
                                    <AppIcon ctrCls={"answer-icon"} iconCls={"icon-close-delete"}/>
                                    {S.getLocaleText("quizView.learner.scorereport.wrongLabel")}
                                </div>
                                <div className={"marking-scheme"}>
                                    <div
                                        className={"difficluty-type {0}".format(this.props.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY).negativePoints === 0 ? "align-left" : "align-negative-left")}>
                                        {this.props.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY).negativePoints}
                                    </div>
                                    <div className={"difficluty-type"}>
                                        {this.props.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM).negativePoints}
                                    </div>
                                    <div className={"difficluty-type align-right"}>
                                        {this.props.quizSettings.getMarkingSchemeForDifficultyLevel(Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT).negativePoints}
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                    {this.getIdentityResult()}
                    {buttonList}
                </div>)
        } else {
            return this.getSurveyScoreView(buttonList)
        }
    },

    getIdentityResult: function () {
        var proctoredQuizResult = this.props.modifiedResult || this.props.identityResult;
        if (this.props.quizSettings.isProctoredQuiz && this.props.identityResult != null) {
            return <div className="identity-result">
                {S.getLocaleText("quizView.learner.scorereport.identityResult")}
                <span className={proctoredQuizResult.toLowerCase()}>{proctoredQuizResult}</span>
            </div>;
        }
        return "";
    },

    getSurveyScoreView: function (buttonList) {
        return (
            <div className={"corp-quiz-score-view survey-view"}>
                <div className={"no-score-view"}>
                    <div className={"image-ctr"}>
                        <img className={"success-image"} src={"Images/illustrations/Survey.svg"} alt={""}/>
                    </div>
                    <div className={"msg-ctr"}>
                        <div className={"text-1"}>
                            {S.getLocaleText("quizView.learner.scorereport.thankyou")}
                        </div>
                    </div>
                </div>
                {buttonList}
            </div>
        )
    },

    showQuizMarkingScheme: function () {
        this.setState({
            showMarkingScheme: !this.state.showMarkingScheme
        })
    },


    renderHeader: function (quizParticipantAnswerSummaryObject, isNormal) {
        var userStatus = this.calculateUserPassFailCriteria(quizParticipantAnswerSummaryObject);
        var themelist = new Skilltron.model.ThemeList();
        var questionCount = this.props.quizSettings.getNumberOfQuestionsToLaunch(this.props.questions.length);
        var renderConfetti = "";
        var threshold = this.props.quizSettings.passCriteria;
        var headerLabel = S.getLocaleText("quizView.learner.scorereport.youScoredHeaderText")
        if (threshold !== "") {
            var studentScore = Math.round(Math.max(0, quizParticipantAnswerSummaryObject.getParticipantScore()) * 100 / quizParticipantAnswerSummaryObject.getTotalScore());
            if (studentScore >= threshold) {
                renderConfetti = <AppIcon ctrCls={"quiz-score-confetti"} iconCls={"icon-leaderboard-confetti"}/>
                headerLabel = S.getLocaleText("quizView.learner.scorereport.appriciateMsg")
            }
        }
        var lbl = S.getLocaleText("quizView.learner.scorereport.totalQuestionCountLabel").format(questionCount)
        if (!isNormal) {
            lbl = S.getLocaleText("quizView.learner.scorereport.scoreBreakUpLabel")
        }
        var participantScore = quizParticipantAnswerSummaryObject.getParticipantScore() < 0 ? 0 : quizParticipantAnswerSummaryObject.getParticipantScore();
        return (
            <div className={"corp-quiz-score-view-header "}>
                <div className={"header-label"}>
                    {S.getLocaleText("quizView.learner.scorereport.yourScoreCardLabel")}
                    {userStatus}
                </div>
                <div className={"user-total-score {0}".format(!this.state.showMarkingScheme ? "show" : "hide")}>
                    <div className={"header-lbl"}>
                        {headerLabel}
                    </div>
                    <div className={"user-sccore-knob"}>
                        <SkilltronUI.view.admin.KnobWidget
                            totalCount={quizParticipantAnswerSummaryObject.getTotalScore()}
                            activeCount={participantScore}
                            innerTextRender={this.renderUserScore.bind(null, quizParticipantAnswerSummaryObject)}
                            id="quizParticipantSCore"
                            radialColor={themelist.getCurrentAccentColor()}/>
                    </div>
                    {renderConfetti}
                </div>
                <div
                    className={"quiz-question-count {0} {1}".format(!isNormal ? "breakup" : "", !this.state.showMarkingScheme ? "show" : "hide")}>
                    {lbl}
                </div>
            </div>
        )
    },

    renderUserScore: function (quizParticipantAnswerSummaryObject) {
        var percentageScored = "{0}%".format(Math.round(Math.max(0, quizParticipantAnswerSummaryObject.getParticipantScore()) / quizParticipantAnswerSummaryObject.getTotalScore() * 100));
        return (
            <div className={"knob-text"}>
                <div className={"score-value"}>
                    <div className={"participant-score"}>
                        {percentageScored}
                    </div>
                </div>
            </div>
        )
    },

    renderActionButtons: function (quizParticipantAnswerSummaryObject) {
        var reviewBtn = this.props.showReview || this.props.shouldRevealCorrectnessOfSelectedOption ?
            <AppButton buttonLabel="quizView.learner.scorereport.reviewButton"
                       clickHandler={this.props.onReview}/> : "";
        var reattemptButton = "";
        var isUserScoredCent = quizParticipantAnswerSummaryObject.getParticipantScore() === quizParticipantAnswerSummaryObject.getTotalScore();
        this.props.checkAndSetIfUserScoredPerfectScore(isUserScoredCent, this.isUserPassed())
        const reaAttemptCnt = this.props.quizSettings.reattemptsAllowed - this.props.attemptCount;
        if ((reaAttemptCnt || this.props.quizSettings.reattemptsAllowed === -1) && (!this.isUserPassed() || this.props.quizSettings.isReattemptToBeatScore) && !isUserScoredCent) {
            var btnLbl = "";
            var attemptLabel = reaAttemptCnt === 1 ? S.getLocaleText("quizView.learner.scorereport.attempt_1") : S.getLocaleText("quizView.learner.scorereport.attempt_n");
            if (this.props.quizSettings.reattemptsAllowed === -1) {
                btnLbl = S.getLocaleText("quizView.learner.scorereport.reAttempt");
                if (this.props.quizSettings.isReattemptToBeatScore && this.isUserPassed()) {
                    btnLbl = S.getLocaleText("quizView.learner.scorereport.beatScoreLbl");
                }

            } else if (this.props.quizSettings.isReattemptToBeatScore && this.isUserPassed()) {
                btnLbl = S.getLocaleText("quizView.learner.scorereport.beatScoreBtn").format(reaAttemptCnt, attemptLabel);
            } else {
                btnLbl = S.getLocaleText("quizView.learner.scorereport.reattemptButton").format(reaAttemptCnt, attemptLabel);
            }
            reattemptButton = <div className={"beat-btn"}>
                <AppButton buttonLabel={btnLbl} buttonIconCls="icon-edit"
                           clickHandler={this.showReattemptConfirmationPopup}/>
                {this.props.quizSettings.isReattemptToBeatScore && this.isUserPassed() ?
                    <div className={"info-ctr"}>
                        <AppIcon isNewIcon={true} iconCls={"corp-info-icon"} ctrCls={"info-icon"}/>
                        <div
                            className={"info-text"}> {S.getLocaleText("quizView.learner.scorereport.beatScoreMsg")}</div>
                    </div>
                    : ""}
            </div>
            reviewBtn = this.props.shouldRevealCorrectnessOfSelectedOption ? reviewBtn : "";
        }

        return (
            <div className="action-buttons-container">
                {reviewBtn}
                <AppButton buttonLabel="common.doneButton" buttonIconCls="icon-okay"
                           clickHandler={this.onDone}/>
                {reattemptButton}
            </div>)
    },

    onDone: function () {
        this.props.onDone({
            isPassed: (this.props.quizSettings.isPassNeeded) ? this.isUserPassedQuiz() : true
        });
    },

    showBenchMarkReport: function () {
        this.setState({
            viewState: 2
        });
    },
    backToScoreReport: function () {
        this.setState({
            viewState: 1
        });
    },

    isUserPassedQuiz: function () {
        var threshold = this.props.quizSettings.passCriteria;
        var quizParticipantAnswerSummaryObject = new Skilltron.model.quiz.QuizParticipantAnswerSummary(this.props.questions, this.props.quizSettings);
        var isPassed = true;
        if (threshold !== "") {
            var studentScore = Math.round(Math.max(0, quizParticipantAnswerSummaryObject.getParticipantScore()) * 100 / quizParticipantAnswerSummaryObject.getTotalScore());
            isPassed = studentScore >= threshold;
        }
        return isPassed;
    },

    calculateUserPassFailCriteria: function (quizParticipantAnswerSummaryObject) {
        var threshold = this.props.quizSettings.passCriteria;
        if (threshold !== "") {
            var studentScore = Math.round(Math.max(0, quizParticipantAnswerSummaryObject.getParticipantScore()) * 100 / quizParticipantAnswerSummaryObject.getTotalScore());
            if (studentScore >= threshold) {
                return (
                    <div className="learner-pass-fail-criteria ">:
                        <div
                            className={"pass text-uppercase"}>{S.getLocaleText("quizView.learner.scorereport.passedLabel")}</div>
                    </div>
                );
            } else {
                return (
                    <div className="learner-pass-fail-criteria ">:
                        <div
                            className={"failed text-uppercase"}>{S.getLocaleText("quizView.learner.scorereport.failedLabel")}</div>
                    </div>
                );
            }
        }
        return "";
    },

    isUserPassed: function () {
        var threshold = this.props.quizSettings.passCriteria;
        var quizParticipantAnswerSummaryObject = new Skilltron.model.quiz.QuizParticipantAnswerSummary(this.props.questions, this.props.quizSettings);

        if (threshold !== "") {
            var studentScore = Math.round(Math.max(0, quizParticipantAnswerSummaryObject.getParticipantScore()) * 100 / quizParticipantAnswerSummaryObject.getTotalScore());
            if (studentScore >= threshold) {
                return true;
            } else {
                return false;
            }
        }

        return true;
    },

    showReattemptConfirmationPopup: function () {
        this.setState({
            showReattemptConfirmation: true
        })
    },

    hideReattemptConfirmationPopup: function () {
        this.setState({
            showReattemptConfirmation: false
        })
    },

    renderReattemptConfirmationPopup: function () {

        if (!this.state.showReattemptConfirmation) {
            return "";
        }

        return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
            <SkilltronUI.util.CorporateUserConfirmationAlert
                messageText={S.getLocaleText("quizView.learner.scorereport.reattemptConfirmationMsg")}
                yesButtonText={S.getLocaleText("common.proceed")}
                noButtonText={S.getLocaleText("common.cancelButton")}
                onSubmit={this.onQuizReattempt} onCancel={this.hideReattemptConfirmationPopup}/>
        </SkilltronUI.util.LocalizedOverlay>
    },

    onQuizReattempt: function () {
        var me = this;
        this.setState({
            showReattemptConfirmation: false
        }, function () {
            me.props.onQuizReattempt();
        });
    }

});
