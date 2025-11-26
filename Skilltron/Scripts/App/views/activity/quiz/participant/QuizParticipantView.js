Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");
import getErrorMessage from "../../../../errors/baseErrorCode";
SkilltronUI.view.quiz.QuizParticipantView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    timerId: 0,
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        onDone: React.PropTypes.func,
        liveClassId: React.PropTypes.number,
        quizId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        isHostedModule: React.PropTypes.bool,
        activityData: React.PropTypes.object,
        onCancel: React.PropTypes.func,
        openSelectedActivity: React.PropTypes.func,
        showPopup:React.PropTypes.bool,
        selectedActivityToOpen: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isHostedModule: false,
            onDone: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            answeredQuestionsCount: 0,
            viewStatus: null,
            currentQuestionNumber: 1,
            quizQuestionAnswers: null,
            quizSettings: null,
            usageAnalyticsModel: null,
            showViewReportButton: false,
            usageTimestamp: new Date().valueOf(),
            answeringTimestamp: new Date().valueOf(),
            isMultiselectEnabledForLearner: false,
            quizResponseToSave: null,
            timeLeftToComplete: null,
            frequencyCount: 0,
            isQuizUpdated: false,
            intialquizQuestionAnswers : null,
            isNavigatingAwayOnQuizCompletion:false,
            isTimeLeftToCompleteHasValue: false
        }
    },

    componentDidMount: function () {
        this._isMounted = true;
        this.retrieveQuiz();
        Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
        Skilltron.app.AppHelper.bind("corporateflow:onQuizParticipantUnMount",this.handleQuizParticipantUnMount);
    },

    retrieveQuiz: function (isReattempt) {
        var me = this, userId = this.props.user.userId;
        Skilltron.ui.quiz.QuizDataHelper.retrieveQuizForParticipant(this.props.quizId, userId,
            this.props.user.userName,
            this.props.user.dbPointer,
            this.props.moduleId,
            this.props.isHostedModule,
            function (quizParticipantViewData) {
                me.setState({
                    intialquizQuestionAnswers:  JSON.parse(JSON.stringify(quizParticipantViewData.quizQuestionAnswers))
                });

                if (me._isMounted) {
                    if (quizParticipantViewData.analyticsId) {
                        Skilltron.app.AppHelper.fire("appflow:analyticsIdReceived", quizParticipantViewData.analyticsId);
                    }

                    var quizParticipantState = Utils.extend({
                        loadingState: quizParticipantViewData.quizQuestionAnswers.length === 0 ?
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    }, quizParticipantViewData);

                    // If in ANSWERING state, add usageAnalyticsModel into the State
                    if (quizParticipantViewData.viewStatus === Skilltron.ui.quiz.QuizParticipantViewStates.ANSWERING) {
                        Utils.extend(quizParticipantState, {
                            usageAnalyticsModel: new Skilltron.activity.model.ActivityItemsUsageAnalyticsModel({
                                activityItemsCount: quizParticipantViewData.quizQuestionAnswers.length
                            }),
                            usageTimestamp: new Date().valueOf(),
                            answeringTimestamp: new Date().valueOf()
                        });
                    }

                    me.setState(quizParticipantState, function () {
                        if (quizParticipantViewData.viewStatus === Skilltron.ui.quiz.QuizParticipantViewStates.ANSWERING) {
                            me.updateCurrentUsageAnalytics();
                            if (quizParticipantState.quizSettings.getAllowedDuration() > 0) {
                                me.frequentCall();
                            }
                        }
                    });
                }

            }, isReattempt);
    },

    componentWillUnmount: function () {
        this._isMounted = false;
        if (this.state.viewStatus === Skilltron.ui.quiz.QuizParticipantViewStates.ANSWERING) {
            const quizResponseToSaveCopy = this.state.quizResponseToSave;
            if(this.state.quizSettings.getAllowedDuration() > 0)
            {
                quizResponseToSaveCopy.TimeLeftToComplete = this.getTimeLeftToComplete();
                this.savePartcipantResponseToLocal(quizResponseToSaveCopy);
            }
            this.savePartcipantResponse(JSON.stringify(quizResponseToSaveCopy), true);
        }
        this.killTimer();
        Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
        Skilltron.app.AppHelper.unbind("corporateflow:onQuizParticipantUnMount",this.handleQuizParticipantUnMount);
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
            S.getLocaleText("quizView.fetchInProgress"), true);
    },

    showEmptyData: function () {
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
            S.getLocaleText("quizView.emptyMessage"));
    },

    isUserPassedQuiz: function () {
        var threshold = this.state.quizSettings.passCriteria;
        var quizParticipantAnswerSummaryObject = new Skilltron.model.quiz.QuizParticipantAnswerSummary(this.state.quizQuestionAnswers, this.state.quizSettings);
        var isPassed = true;
        if (threshold !== "") {
            var studentScore = Math.round(quizParticipantAnswerSummaryObject.getParticipantScore() * 100 / quizParticipantAnswerSummaryObject.getTotalScore());
            isPassed = studentScore >= threshold;
        }
        return isPassed;
    },

    showData: function () {
        var QuizParticipantViewStates = Skilltron.ui.quiz.QuizParticipantViewStates;

        if (this.state.quizSettings.isProctoredQuiz && this.state.viewStatus !== QuizParticipantViewStates.SUBMITTED) {
            return this.webNotSuportMsg();
        }
        var toRender;
        switch (this.state.viewStatus) {
            case QuizParticipantViewStates.NOT_STARTED:
                // show splashscreen to Start Answering
                var quizInstruction = this.getQuizInstructionForParticipant();
                var quizReminder = this.getQuizInstructionReminderForParticipant();
                var quizMultiSelectReminder = this.getQuizMultiselectReminderForParticipant();
                var timedQuizInstruction = this.getTimedQuizRemainder();
                var forwardNavigationQuizInstruction = this.getForwardNavigationQuizInstruction();
                toRender =
                    this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
                        <div className="text-center center-message quiz-not-started">
                            <div className="quiz-instruction-block">
                                <div className="quiz-instruction-title">
                                    {S.getLocaleText("quizView.quizInstructionTitle")}
                                </div>
                                <div className="quiz-instruction">
                                    {quizInstruction}
                                    {quizMultiSelectReminder}
                                    {timedQuizInstruction}
                                    {forwardNavigationQuizInstruction}
                                    {quizReminder}
                                </div>
                            </div>
                            <AppButton buttonLabel="moduleDetailedView.listing.startNowButton"
                                       buttonCls="action text-uppercase start-now-button" buttonIconCls="icon-start"
                                       clickHandler={this.enterAnsweringMode}/>
                        </div>);
                break;
            case QuizParticipantViewStates.ANSWERING:
                // show one question at a time in answering mode
                var questionToRender = this.state.quizQuestionAnswers[this.state.currentQuestionNumber - 1];
                var uniqueKey = "question-answering-view-{0}-{1}".format(this.state.currentQuestionNumber, questionToRender.getQuestionId());

                var allowedDuration = this.state.quizSettings.getAllowedDuration();
                var {shouldRevealExplanationByQuestion, isRevealCorrectnessOfOption} = this.state.quizSettings;
                var isUserNavigationDisabled = (shouldRevealExplanationByQuestion || isRevealCorrectnessOfOption);
                var showSubmitAnswerButton = (shouldRevealExplanationByQuestion || isRevealCorrectnessOfOption) && (this.getTotalAnsweredCount() < this.state.quizQuestionAnswers.length)
                var showSubmitButton = (!shouldRevealExplanationByQuestion && !isRevealCorrectnessOfOption);
                var showViewReportButton = isRevealCorrectnessOfOption ? this.getTotalAnsweredCount() === this.state.quizQuestionAnswers.length && this.state.showViewReportButton : this.state.showViewReportButton
                if (allowedDuration === -1) {
                    toRender =(
                            <SkilltronUI.view.quiz.QuizQuestionParticipantView
                                key={uniqueKey}
                                ctrCls={this.props.ctrCls || "v-span-viewport-below-top-bar  quiz-participant-view"}
                                isAnswering={true}
                                questions={this.state.quizQuestionAnswers}
                                currentQuestionNumber={this.state.currentQuestionNumber}
                                onQuestionNavigation={this.switchToQuestion}
                                gotoPreviousQuestion={this.gotoPreviousQuestion}
                                gotoNextQuestion={this.gotoNextQuestion}
                                onDone={this.props.onDone}
                                user={this.props.user}
                                onSubmit={this.enterSubmissionConfirmationMode}
                                showViewReportButton={showViewReportButton}
                                onReport={this.showScoreReport}
                                shouldRevealAnswerAfterAttempt={(shouldRevealExplanationByQuestion || isRevealCorrectnessOfOption) && this.state.quizQuestionAnswers[this.state.currentQuestionNumber - 1].isAnswerSaved()}
                                shouldRevealCorrectnessOfSelectedOption={isRevealCorrectnessOfOption}
                                showSubmitAnswerButton={showSubmitAnswerButton}
                                onSubmitAnswer={this.onSubmitAnswer}
                                shouldRevelExplanation={this.state.quizSettings.shouldRevelExplanation}
                                onAnswerSelection={this.updateParticipantAnswerForQuestion}
                                isMultiselectEnabled={this.state.isMultiselectEnabledForLearner}
                                isUserNavigationDisabled={isUserNavigationDisabled}
                                showSubmitButton={showSubmitButton}/>);
                } else {

                    var allowedDurationMs = this.state.timeLeftToComplete || this.state.isTimeLeftToCompleteHasValue ? this.state.timeLeftToComplete : allowedDuration * 60 * 1000;
                    allowedDurationMs = allowedDurationMs < 0 ? 0 : allowedDurationMs;
                    toRender = (
                        <div
                            className={"quiz-participant-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}>
                            <SkilltronUI.util.CountDownTimer ref="countDownTimer" ctrCls="quiz-view-timer"
                                                             countDownDuration={allowedDurationMs}
                                                             onCountDownComplete={this.showTimeUpNotification}/>
                            <SkilltronUI.view.quiz.QuizQuestionParticipantView
                                key={uniqueKey}
                                ctrCls={" quiz-participant-view"}
                                // ctrCls={this.props.ctrCls || "v-span-viewport-below-top-bar"}
                                isAnswering={true}
                                questions={this.state.quizQuestionAnswers}
                                currentQuestionNumber={this.state.currentQuestionNumber}
                                onQuestionNavigation={this.switchToQuestion}
                                gotoPreviousQuestion={this.gotoPreviousQuestion}
                                gotoNextQuestion={this.gotoNextQuestion}
                                onDone={this.props.onDone}
                                user={this.props.user}
                                onSubmit={this.enterSubmissionConfirmationMode}
                                isUserNavigationDisabled={this.state.quizSettings.allowOnlyForwardNavigation}
                                allowOnlyForwardNavigation={this.state.quizSettings.allowOnlyForwardNavigation}
                                showSubmitButton={!this.state.quizSettings.allowOnlyForwardNavigation}
                                onSubmitAndNext={this.onSubmitAndNext}
                                isMultiselectEnabled={this.state.isMultiselectEnabledForLearner}
                                isTimedQuiz={true}
                                isPartialSubmissionAllowed={this.state.quizSettings.allowPartialSubmission}
                                onAnswerSelection={this.updateParticipantAnswerForQuestion}/>);
                        </div>);
                }
                break;
            case QuizParticipantViewStates.SUBMISSION_CONFIRMATION:
                // show Submission Confirmation screen
                var confirmationMessage = this.assessParticipantResponses();
                var isPartialSubmissionCase =
                    confirmationMessage === S.getLocaleText("quizView.learner.partialSubmissionDisallowedMessage");

                var quizTimer = "";
                var allowedDuration = this.state.quizSettings.getAllowedDuration();
                if (allowedDuration != -1) {
                    quizTimer = <SkilltronUI.util.CountDownTimer ref="countDownTimer" ctrCls="quiz-view-timer"/>;
                }
                toRender =
                    (<div className={this.props.ctrCls || "v-span-viewport-below-top-bar"}>
                        {quizTimer}
                        <div className="text-center center-message">
                            <div className="text-center center-message submission-confirmation">
                                {confirmationMessage}
                                <br/><br/>
                                <AppButton buttonLabel="common.yesButton" buttonIconCls="icon-okay"
                                           buttonCls={"action " + (isPartialSubmissionCase ? "hide" : "")}
                                           buttonData={Utils.emptyFn}
                                           clickHandler={this.submitParticipantResponses}/>
                                <AppButton
                                    buttonLabel={isPartialSubmissionCase ? "common.dismissButton" : "common.noButton"}
                                    buttonCls="secondary-button" buttonIconCls="icon-close-delete"
                                    clickHandler={this.backToAnsweringMode}/>
                            </div>
                        </div>
                    </div>);
                break;
            case QuizParticipantViewStates.TIMEUP_NOTIFICATION:
                // show Time Up Alert Screen
                var confirmationMessage = S.getLocaleText("quizView.timeUpAlert");
                toRender =
                    this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
                        <div className="text-center center-message submission-confirmation">
                            {confirmationMessage}
                            <br/><br/>
                            <AppButton buttonLabel="common.okayButton" buttonIconCls="icon-okay"
                                       buttonData={Utils.emptyFn}
                                       clickHandler={this.submitParticipantResponses}/>
                        </div>);
                break;
            case QuizParticipantViewStates.SUBMITTED:
                var {isRevealCorrectnessOfOption} = this.state.quizSettings;
                // show Score Report
                if(!this.state.isNavigatingAwayOnQuizCompletion){
                toRender = (
                    <SkilltronUI.view.quiz.QuizParticipantScoreReport
                        ctrCls={this.props.ctrCls || "v-span-viewport-below-top-bar  quiz-participant-view"}
                        quizSettings={this.state.quizSettings}
                        canHideResults={this.state.quizSettings.canHideResults}
                        quizId={this.props.quizId}
                        user={this.props.user}
                        attemptCount={this.state.attemptCount}
                        questions={this.state.quizQuestionAnswers}
                        identityResult={this.state.identityResult}
                        modifiedResult={this.state.modifiedResult}
                        onDone={this.onDone}
                        onReview={this.enterViewingMode}
                        onQuizReattempt={this.resetQuizProgressAndRestart}
                        shouldRevealCorrectnessOfSelectedOption={isRevealCorrectnessOfOption}
                        showReview={this.state.isRevealed}
                        checkAndSetIfUserScoredPerfectScore={this.checkAndSetIfUserScoredPerfectScore}/>);
                }
                else{
                    toRender = null
                }
                break;
            case QuizParticipantViewStates.VIEWING:
                // show one question at a time in View mode
                var questionToRender = this.state.quizQuestionAnswers[this.state.currentQuestionNumber - 1];
                var uniqueKey = "question-answering-view-{0}-{1}".format(this.state.currentQuestionNumber, questionToRender.getQuestionId());
                toRender = (
                    <SkilltronUI.view.quiz.QuizQuestionParticipantView
                        key={uniqueKey}
                        ctrCls={this.props.ctrCls || "v-span-viewport-below-top-bar quiz-participant-view"}
                        isAnswering={false}
                        shouldRevelExplanation={this.state.quizSettings.shouldRevelExplanation}
                        shouldRevealCorrectnessOfSelectedOption={this.state.quizSettings.isRevealCorrectnessOfOption}
                        isRevealed={this.state.isRevealed}
                        questions={this.state.quizQuestionAnswers}
                        currentQuestionNumber={this.state.currentQuestionNumber}
                        onQuestionNavigation={this.switchToQuestion}
                        gotoPreviousQuestion={this.gotoPreviousQuestion}
                        gotoNextQuestion={this.gotoNextQuestion}
                        onDone={this.props.onDone}
                        onReport={this.showScoreReport}
                        user={this.props.user}
                        isMultiselectEnabled={this.state.isMultiselectEnabledForLearner}
                        onSubmit={this.enterSubmissionConfirmationMode}/>);
                break;
        }

        return toRender;
    },

    resetQuizProgressAndRestart: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.resettingProgress")
        });
        var resetQuizProgressOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/{0}/reset".format(this.props.quizId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.retrieveQuiz(true);
                me.resetQuizData();
            }
        });
        resetQuizProgressOperation.submitRequest();
    },

    checkAndSetIfUserScoredPerfectScore: function (isUserScoredCent, isUserPassed) {
        let activityData = this.props.activityData
        activityData.setIsUserScoredPerfectScore(isUserScoredCent)
        activityData.setIsUserPassedQuiz(isUserPassed)
    },

    onDone: function () {
        this.props.onDone({
            isPassed: (this.state.quizSettings.isPassNeeded) ? this.isUserPassedQuiz() : true,
            activityData: this.props.activityData
        }, this.state.viewStatus === Skilltron.ui.quiz.QuizParticipantViewStates.SUBMITTED);
    },

    /* getNumberOfQuestionsToLaunch: function () {
     var toAnswer = this.state.quizSettings.getSettingValue(Skilltron.model.quiz.QuizSettings.Categories.LAUNCH_COUNT);
     return toAnswer.type === "all" ? this.state.quizQuestionAnswers.length : toAnswer.value;
     },

     getTimingForQuiz: function () {
     var answerTiming = this.state.quizSettings.getSettingValue(Skilltron.model.quiz.QuizSettings.Categories.ANSWER_TIMING);
     return answerTiming.type === "for the quiz" ? answerTiming.value :
     answerTiming.value * this.state.quizQuestionAnswers.length;
     }, */

    webNotSuportMsg: function () {

        return <SkilltronUI.util.LocalizedOverlay ctrCls="not-supported-popup-overlay">
            <div className="not-supported-popup">
                <div className="head-msg">
                    {S.getLocaleText("quizView.unSupportedQuizPopup.notSupported")}
                </div>
                <div className="icon-container">
                    <AppIcon ctrCls="not-supported" iconCls="icon-not-supported" isNewIcon={true}/>
                </div>
                <div className="msg-content">
                    {S.getLocaleText("quizView.unSupportedQuizPopup.proctoredMsg")}
                </div>
                <AppButton buttonCls="" buttonLabel="common.closeButton" clickHandler={this.props.onDone}/>
            </div>
        </SkilltronUI.util.LocalizedOverlay>

    },

    getQuizInstructionForParticipant: function () {
        var toAnswerCount = this.state.quizSettings.getNumberOfQuestionsToLaunch(this.state.quizQuestionAnswers.length),
            timeAllowed = this.state.quizSettings.getAllowedDuration();

        return <div className={"quiz-reminder"}>
            <span className="dot"></span>
            <span className={"note"}>{S.getLocaleText("quizView.learner.questionInstruction").format(
                timeAllowed === -1 ? S.getLocaleText("quizView.timeLimitUnlimited") : timeAllowed,
                timeAllowed === -1 ? S.getLocaleText("quizView.timeLimitLimited") : S.getLocaleText(timeAllowed === 1 ? "common.minute" : "common.minutes"),
                toAnswerCount,
                S.getLocaleText(toAnswerCount === 1 ? "common.question" : "common.questions"))}
                    </span>
        </div>
    },

    getQuizInstructionReminderForParticipant: function () {
        var toRender = "";
        if (this.state.quizSettings.shouldRevealExplanationByQuestion) {
            toRender =
                <div className={"quiz-reminder"}><span className="dot revel-ans"></span> <span className={"note"}>
                {S.getLocaleText("quizView.quizInstructionReminder")}</span>
                </div>
        }
        return toRender;
    },

    getTimedQuizRemainder: function () {
        var toRender = "";
        if (this.state.quizSettings.getAllowedDuration() !== -1) {
            toRender = <div className={"quiz-reminder"}><span className="dot"></span> <span className={"note"}>
                {S.getLocaleText("quizView.timedQuizReminder")}</span>
            </div>
        }
        return toRender;
    },

    getForwardNavigationQuizInstruction: function () {
        var toRender = "";
        if (this.state.quizSettings.allowOnlyForwardNavigation) {
            toRender = <div className={"quiz-reminder"}><span className="dot"></span> <span className={"note"}>
                {S.getLocaleText("quizView.forwardNavigationReminder")}</span>
            </div>
        }
        return toRender;
    },

    getQuizMultiselectReminderForParticipant: function () {
        var toRender = "";
        if (this.props.user.isQuizMultiSelectEnabled() && this.state.isMultiselectEnabledForLearner) {
            toRender = <div className={"quiz-reminder"}><span className="dot"></span> <span className={"note"}>
                            {S.getLocaleText("quizView.quizMultiSelectReminder")}</span>
            </div>
        }
        return toRender;
    },

    enterAnsweringMode: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("quizView.learner.launchingQuiz")});

        // Make ajax call to update quiz participant status
        var me = this, userId = this.props.user.userId;
        var startParticipantQuizOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/quiz/startParticipantQuiz/${this.props.quizId}?moduleId=${this.props.moduleId}&isHostedModule=${this.props.isHostedModule}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                if (result) {
                    me.resetQuizDataAndStart();
                    Skilltron.app.AppHelper.fire("corporateflow:activityDetailFetched", false);
                    me.setState({
                        viewStatus: Skilltron.ui.quiz.QuizParticipantViewStates.ANSWERING,
                        attemptCount: me.state.attemptCount,
                        usageAnalyticsModel: new Skilltron.activity.model.ActivityItemsUsageAnalyticsModel({
                            activityItemsCount: me.state.quizQuestionAnswers.length
                        }),
                        usageTimestamp: new Date().valueOf(),
                        answeringTimestamp: new Date().valueOf()
                    }, function () {
                        me.updateCurrentUsageAnalytics();
                    });
                }
            }
        });
        startParticipantQuizOperation.submitRequest({
            scope: this,
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                if(response){
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: getErrorMessage(response?.errorCode) || response?.message,
                        okButtonClickHandler: () =>  Skilltron.app.AppHelper.navigateToUrl("/l/landingpage")
                    });
                 }
            },
            offlineNotAvailableHandler: function () { // For offline mode, assume answering has started
                this.setState({
                    viewStatus: Skilltron.ui.quiz.QuizParticipantViewStates.ANSWERING,
                    usageAnalyticsModel: new Skilltron.activity.model.ActivityItemsUsageAnalyticsModel({
                        activityItemsCount: this.state.quizQuestionAnswers.length
                    }),
                    usageTimestamp: new Date().valueOf()
                }, function () {
                    this.updateCurrentUsageAnalytics();
                    setTimeout(function () {
                        Skilltron.app.AppHelper.hideLoadingMask();
                    }, 1000);
                });
            }
        });
    },

    resetQuizDataAndStart: function () {
        var activityData = this.props.activityData;
        var userStatus = this.participantStatus.INPROGRESS;

        activityData.setInProgress();
        activityData.setUserStatus(userStatus);
    },

    resetQuizData: function () {
        var activityData = this.props.activityData;
        activityData.isInProgress = false;
        activityData.isCompleted = false;
        activityData.setReattemptsPending(true);
        this.setState({
            showViewReportButton: false
        })
    },

    getResposeStatus: function () {

        var quizResponse = {
            TimeLeftToComplete: null,
            currentQuestionToView: 1
        }
        if (this.state && this.state.quizQuestionAnswers) {
            quizResponse["responseQuestionList"] = this.state.quizQuestionAnswers.map(function (quizQuestion) {
                return {
                    questionNumber: quizQuestion.questionNo,
                    participantAnswers: null
                }
            })
        }
        this.setState({
            quizResponseToSave: quizResponse
        })
    },

    backToAnsweringMode: function () {
        this.setState({
            viewStatus: Skilltron.ui.quiz.QuizParticipantViewStates.ANSWERING
        }, function () {
            if (this.refs.countDownTimer) {
                this.refs.countDownTimer.resumeTimer();
            }
        });
    },

    enterSubmissionConfirmationMode: function () {
        this.setState({
            viewStatus: Skilltron.ui.quiz.QuizParticipantViewStates.SUBMISSION_CONFIRMATION
        }, function () {
            if (this.refs.countDownTimer) {
                this.refs.countDownTimer.pauseTimer();
            }
        });
    },

    showTimeUpNotification: function () {
        this.updateCurrentUsageAnalytics();
        this.setState({
            viewStatus: Skilltron.ui.quiz.QuizParticipantViewStates.TIMEUP_NOTIFICATION
        });
    },

    showScoreReport: function () {
        this.setState({
            currentQuestionNumber: 1, // Take the user to question 1
            viewStatus: Skilltron.ui.quiz.QuizParticipantViewStates.SUBMITTED
        });
    },

    enterViewingMode: function () {
        this.setState({
            viewStatus: Skilltron.ui.quiz.QuizParticipantViewStates.VIEWING
        });
    },

    getTimeLeftToComplete: function () {
        if (this.refs.countDownTimer) {
            var timeLeftToComplete = this.refs.countDownTimer.getCurrentTime();
            return timeLeftToComplete;
        }
        return 0;
    },

    frequentCall: function () {
        var quizResponseToSave = this.state.quizResponseToSave;
        quizResponseToSave.TimeLeftToComplete = this.getTimeLeftToComplete();
        var frequencyCount = this.state.frequencyCount;
        this.setState({
            quizResponseToSave: quizResponseToSave,
            frequencyCount: frequencyCount + 1
        }, function () {
            this.timerId = setTimeout(this.updateQuizResponse, 10000);
        })
    },

    killTimer: function () {
        if (this.timerId) {
            clearTimeout(this.timerId);
            this.timerId = 0;
        }
    },

    updateQuizResponse: function () {
        const quizResponseToSaveCopy = this.state.quizResponseToSave;
        quizResponseToSaveCopy.TimeLeftToComplete = this.getTimeLeftToComplete();
        this.savePartcipantResponse(JSON.stringify(quizResponseToSaveCopy));
        this.savePartcipantResponseToLocal(quizResponseToSaveCopy);
    },

    savePartcipantResponseToLocal: function (quizResponseToSaveCopy) {
        Skilltron.app.AppHelper.storeQuizParticipantToLocal(this.props.user.dbPointer, this.props.user.userId, this.props.quizId, quizResponseToSaveCopy);
    },

    switchToQuestion: function (questionNumber) {
        this.updateCurrentUsageAnalytics();

        var quizResponseToSave = this.state.quizResponseToSave;
        if (quizResponseToSave != null) {
            quizResponseToSave.currentQuestionToView = questionNumber;
            quizResponseToSave.TimeLeftToComplete = this.getTimeLeftToComplete();
        }
        var me = this;
        this.setState({
            quizResponseToSave: quizResponseToSave,
            currentQuestionNumber: questionNumber
        }, function () {
            me.updateCurrentUsageAnalytics();
            if (me.state.quizSettings.getAllowedDuration() > 0) {
                me.savePartcipantResponseToLocal(quizResponseToSave);
                if(me.state.answeredQuestionsCount && me.state.answeredQuestionsCount % 5 == 0){ // stores in DB for every 5 questions answered
                    me.updateQuizResponse();
                }
            }
        });
    },

    onSubmitAndNext: function () {
        if (this.state.quizSettings.allowOnlyForwardNavigation) {
            if (this.state.currentQuestionNumber === this.state.quizQuestionAnswers.length) {
                this.submitParticipantResponses();
            } else {
                this.switchToQuestion(this.state.currentQuestionNumber + 1);
            }
            this.setState({
                quizQuestionAnswers: this.state.quizQuestionAnswers
            });
        }
    },

    gotoPreviousQuestion: function () {
        this.switchToQuestion(this.state.currentQuestionNumber - 1);
    },

    gotoNextQuestion: function () {
        this.switchToQuestion(this.state.currentQuestionNumber + 1);
    },

    savePartcipantResponse: function (quizResponse, isUnMounted, callBack) {
        quizResponse = quizResponse || null;
        callBack = callBack || Utils.emptyFn;
        var now = new Date().valueOf();
        var timeSpent = now - this.state.answeringTimestamp;
        var allowedDuration = 0;
        const isTimedQuiz = this.state.quizSettings.getAllowedDuration() > 0;
        if (isTimedQuiz) {
            allowedDuration = this.state.quizSettings.getAllowedDuration() * 60 * 1000;
        }
        if (timeSpent > allowedDuration && isTimedQuiz) {
            timeSpent = allowedDuration;
        }
        var userId = this.props.user.userId;

        // If the component is unmounted and it's a timed quiz, save immediately to update timeLeft
        if (isUnMounted && isTimedQuiz && this.state.viewStatus === Skilltron.ui.quiz.QuizParticipantViewStates.ANSWERING) {
            Skilltron.ui.quiz.QuizDataHelper.saveQuizResponsesForParticipant(this.props.quizId, userId, this.state.quizQuestionAnswers, timeSpent, callBack, quizResponse, this.props.moduleId, this.props.isHostedModule);
        } else if(!isUnMounted){
            this.setState({
                answeringTimestamp: new Date().valueOf(),
                answeredQuestionsCount: 0 //reseting this, to count next set of answered questions to save
            }, () => {
                Skilltron.ui.quiz.QuizDataHelper.saveQuizResponsesForParticipant(this.props.quizId, userId, this.state.quizQuestionAnswers, timeSpent, callBack, quizResponse, this.props.moduleId, this.props.isHostedModule);
            });
        }
    },

    handleQuizParticipantUnMount: function () {
        var isQuizSubmitted = this.state.viewStatus === Skilltron.ui.quiz.QuizParticipantViewStates.SUBMITTED;

        if (this.state.isQuizUpdated && !this.state.showViewReportButton && !isQuizSubmitted) {
            var now = new Date().valueOf();
            var timeSpent = now - this.state.answeringTimestamp;
            var allowedDuration = 0;

            if (this.state.quizSettings.getAllowedDuration() > 0) {
                allowedDuration = this.state.quizSettings.getAllowedDuration() * 60 * 1000;
            }

            if (timeSpent > allowedDuration && this.state.quizSettings.getAllowedDuration() > 0) {
                timeSpent = allowedDuration;
            }

            var shouldShowPopOver = !this.props.showPopup ||
                                    (this.props.showPopup && this.props.quizId !== (this.props.selectedActivityToOpen && this.props.selectedActivityToOpen.activityId));

            if (shouldShowPopOver) {
                this.showBackNavigationPopOver(JSON.stringify(this.state.quizResponseToSave), timeSpent);
            }
        } else {
            this.setState({
                isNavigatingAwayOnQuizCompletion: this.state.isQuizUpdated && this.state.showViewReportButton
            });

            if (this.props.showPopup) {
                this.props.openSelectedActivity();
            } else {
                if (this.state.isQuizUpdated &&
                    (this.state.showViewReportButton || isQuizSubmitted)) {
                    this.props.onDone({
                        isPassed: this.state.quizSettings.isPassNeeded ? this.isUserPassedQuiz() : true
                    }, true);
                } else {
                    this.props.onCancel();
                }
            }
        }
    },

    showBackNavigationPopOver: function(quizResponse, timeSpent, callBack){
        var isLastQuestion = this.isAllAnswersAvailable();
        if(isLastQuestion) {
            this.setState({
                isNavigatingAwayOnQuizCompletion : true
            })
            var me = this;
            var callBackfunc = function () {
                var questionAnswer = me.state.quizQuestionAnswers[me.state.currentQuestionNumber - 1];
                questionAnswer.participantAnswerSaved = true;
                me.setState({
                    quizQuestionAnswers: me.state.quizQuestionAnswers,
                    isQuizUpdated: false
                })
                me.props.showPopup && me.props.openSelectedActivity();
                me.props.onDone({
                    isPassed: (me.state.quizSettings.isPassNeeded) ? me.isUserPassedQuiz() : true,
                }, true);
            };

            Skilltron.app.AppHelper.showUserAlert({
                messageText: (<SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                            yesButtonText = {S.getLocaleText("common.submitAndExit")}
                            noButtonText = {S.getLocaleText("common.cancelButton")}
                            onSubmit={() => {
                                this.submitParticipantResponses(null,callBackfunc,true);
                                Skilltron.app.AppHelper.hideUserAlert();
                                this.props.showPopup ? this.props.openSelectedActivity() : Utils.emptyFn
                            }}
                            onCancel={() => {
                                Skilltron.app.AppHelper.hideUserAlert();
                            }}
                            messageText={S.getLocaleText("quizView.learner.submitBackNavigation")}/>
                </SkilltronUI.util.LocalizedOverlay>)
            });
        } else {
            const isTimedQuiz = this.state.quizSettings.getAllowedDuration() > 0;
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (<SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                            yesButtonText = {S.getLocaleText("common.saveAndExit")}
                            noButtonText = {S.getLocaleText("common.cancelButton")}
                            onSubmit={() => {
                                // for timed quiz save api will be called in unmount method to save timeleft data
                                !isTimedQuiz && Skilltron.ui.quiz.QuizDataHelper.saveQuizResponsesForParticipant(this.props.quizId, this.props.user.userId, this.state.quizQuestionAnswers, timeSpent, callBack ?? Utils.emptyFn, quizResponse, this.props.moduleId, this.props.isHostedModule);
                                Skilltron.app.AppHelper.hideUserAlert();
                                this.props.showPopup ? this.props.openSelectedActivity() : this.props.onCancel();
                            }}
                            onCancel={() => {
                                Skilltron.app.AppHelper.hideUserAlert();
                            }}
                            messageText={S.getLocaleText("quizView.learner.inprogressBackNavigation")}/>
                </SkilltronUI.util.LocalizedOverlay>)
            });
        }
    },
    submitParticipantResponses: function (e, callBack, canClose = false) {
        if(!this.isAllAnswersAvailable()) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("quizView.learner.partialSubmissionDisallowedMessage")
            });
            return;
        }
        callBack = callBack || Utils.emptyFn;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("quizView.learner.submittingQuiz")});
        var now = new Date().valueOf();
        var timeSpent = now - this.state.answeringTimestamp;
        var allowedDuration = 0;
        if (this.state.quizSettings.getAllowedDuration() > 0) {
            allowedDuration = this.state.quizSettings.getAllowedDuration() * 60 * 1000;
            this.killTimer();
        }
        if (timeSpent > allowedDuration && this.state.quizSettings.getAllowedDuration() > 0) {
            timeSpent = allowedDuration;
        }
        var me = this, userId = this.props.user.userId;
        var isLastAttempt = !this.state.quizSettings.isReattemptAllowed(this.state.attemptCount) && !this.isUserPassed();
        this.setState({
            answeringTimestamp: new Date().valueOf()
        }, function () {
            Skilltron.ui.quiz.QuizDataHelper.submitQuizResponsesForParticipant(this.props.quizId,
                userId,
                this.state.quizQuestionAnswers,
                timeSpent,
                isLastAttempt,
                this.props.moduleId,
                this.props.isHostedModule,
                JSON.stringify(this.state.quizResponseToSave),
                function (evaluatedQuestionAnswers, assignedRemedialModules) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    callBack();
                    if (me.state.quizSettings.getAllowedDuration() !== -1) {
                        me.setState({
                            viewStatus: Skilltron.ui.quiz.QuizParticipantViewStates.SUBMITTED
                        }, function () {
                            me.props.onDone({
                                isPassed: (me.state.quizSettings.isPassNeeded) ? me.isUserPassedQuiz() : true
                            }, canClose); // To Update the consumption analytics to the backend to ensure the timings captured properly

                        });
                    }
                    if (assignedRemedialModules && assignedRemedialModules.length > 0) {
                        var moduleNames = assignedRemedialModules.map(function (module) {
                            return module.name;
                        });
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: <SkilltronUI.util.LocalizedOverlay ctrCls={"remedial-assigned-alert"}>
                                <div className="corp-user-confirm-box user-alert">
                                    <AppIcon ctrCls="alert-notification-icon not-themed" iconCls="icon-notifications"/>
                                    <div className="user-alert-text">
                                        {S.getLocaleText("quizView.learner.remedialAssignmentAlert")}
                                        <div className={"module-names"}>{moduleNames.join(", ")}</div>
                                    </div>
                                    <AppButton buttonIconCls="icon-okay" buttonLabel="common.okayButton"
                                               clickHandler={function () {
                                                   Skilltron.app.AppHelper.hideUserAlert();
                                               }}/>
                                </div>
                            </SkilltronUI.util.LocalizedOverlay>
                        });
                    }
                    if (Skilltron.app.AppHelper.learnerInsideLiveClass()) {
                        Skilltron.app.LiveSessionsHelper.sendActivitySubmissionMessageFromLearner({
                            liveSessionId: Skilltron.app.AppHelper.getLiveSessionId(),
                            quizId: me.props.quizId
                        });
                    }
                    var {shouldRevealExplanationByQuestion, isRevealCorrectnessOfOption} = me.state.quizSettings;
                    if (shouldRevealExplanationByQuestion || isRevealCorrectnessOfOption) {
                        me.setState({
                            showViewReportButton: true,
                            quizQuestionAnswers: evaluatedQuestionAnswers
                        });
                    } else {
                        me.setState({
                            viewStatus: Skilltron.ui.quiz.QuizParticipantViewStates.SUBMITTED,
                            currentQuestionNumber: 1, // Take the user to question 1
                            quizQuestionAnswers: evaluatedQuestionAnswers
                        });
                    }
                }
            );
        });
    },


    isUserPassed: function () {
        var threshold = this.state.quizSettings.passCriteria;
        var quizParticipantAnswerSummaryObject = new Skilltron.model.quiz.QuizParticipantAnswerSummary(this.state.quizQuestionAnswers, this.state.quizSettings);

        if (threshold !== "") {
            var studentScore = quizParticipantAnswerSummaryObject.getParticipantScore() * 100 / quizParticipantAnswerSummaryObject.getTotalScore();
            if (studentScore >= threshold) {
                return true;
            } else {
                return false;
            }
        }

        return true;
    },

    assessParticipantResponses: function () {
        var unansweredQuestions = [];
        this.state.quizQuestionAnswers.forEach(function (questionAnswer, i) {
            if (!questionAnswer.isAnswered()) {
                unansweredQuestions.push(i + 1);
            }
        });

        if (!this.state.quizSettings.allowPartialSubmission && unansweredQuestions.length > 0) {
            return S.getLocaleText("quizView.learner.partialSubmissionDisallowedMessage");
        }

        var message = S.getLocaleText("quizView.learner.submitConfirmation"), info = "";
        if (unansweredQuestions.length === 1) {
            info = S.getLocaleText("quizView.learner.unansweredQuestion").format(unansweredQuestions[0]);
        } else if (unansweredQuestions.length > 1) {
            info = S.getLocaleText("quizView.learner.unansweredQuestions").format(unansweredQuestions.join(", "));
        }
        return (info + message);
    },

    updateParticipantAnswerForQuestion: function (questionNumber, participantAnswer) {
        var questionAnswer = this.state.quizQuestionAnswers[questionNumber - 1];
        var participantAnswers = questionAnswer.getParticipantAnswers();
        var isMultipleAnswerQuestion = questionAnswer.questionObject.doesQuestionHaveMultipleCorrectAnswers();
        if (this.props.user.isQuizMultiSelectEnabled() && this.state.isMultiselectEnabledForLearner && isMultipleAnswerQuestion) {
            var index = participantAnswers.indexOf(participantAnswer);
            if (index === -1) {
                participantAnswers.push(participantAnswer);
            } else {
                participantAnswers.splice(index, 1);
            }
        } else {
            var index = participantAnswers.indexOf(participantAnswer);
            if (index === -1) {
                participantAnswers[0] = participantAnswer;
            } else {
                participantAnswers = [];
            }
        }
        questionAnswer.setParticipantAnswers(participantAnswers);
        var responseToSave = {
            questionNumber: questionAnswer.getQuestionNo(),
            participantAnswers: participantAnswers
        }
        var quizResponse = this.state.quizResponseToSave;
        if (quizResponse != null) {
            quizResponse.responseQuestionList[questionNumber - 1] = responseToSave;
        }
        this.setState(({
            quizResponseToSave: quizResponse,
            quizQuestionAnswers: this.state.quizQuestionAnswers,
            answeredQuestionsCount: this.state.answeredQuestionsCount + 1,
            isQuizUpdated: JSON.stringify(this.state.intialquizQuestionAnswers) !== JSON.stringify(this.state.quizQuestionAnswers)
        }));
    },

    updateCurrentUsageAnalytics: function (onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;
        var {shouldRevealExplanationByQuestion, isRevealCorrectnessOfOption} = this.state.quizSettings;
        // Analytics to be captured only in Answering mode when an analyticsModel has been initialized post-fetch of quiz questions
        var isRevealedQuizCompleted = (shouldRevealExplanationByQuestion || isRevealCorrectnessOfOption) && (this.state.viewStatus === Skilltron.ui.quiz.QuizParticipantViewStates.SUBMITTED || this.state.showViewReportButton);
        if (this.state.viewStatus !== Skilltron.ui.quiz.QuizParticipantViewStates.ANSWERING || isRevealedQuizCompleted) {
            if (this.state.usageAnalyticsModel) {
                onUpdate({
                    metaData: this.state.usageAnalyticsModel ? JSON.stringify(this.state.usageAnalyticsModel.getCurrentUsageAnalytics()) : "",
                    markComplete: (this.state.viewStatus === Skilltron.ui.quiz.QuizParticipantViewStates.SUBMITTED || this.state.viewStatus === Skilltron.ui.quiz.QuizParticipantViewStates.VIEWING || isRevealedQuizCompleted),
                    isPassed: isRevealedQuizCompleted ?
                        this.state.quizSettings.isPassNeeded ? this.isUserPassedQuiz() : true
                        : null
                });
            } else {
                onUpdate({});
            }
            return;
        }

        var usageAnalyticsModel = this.state.usageAnalyticsModel;
        var now = new Date().valueOf();
        usageAnalyticsModel.updateCurrentUsageAnalytics(this.state.currentQuestionNumber, now - this.state.usageTimestamp);
        this.setState({
            usageAnalyticsModel: usageAnalyticsModel,
            usageTimestamp: now
        });

        // Trigger the callback with usage analytics data
        onUpdate({
            metaData: JSON.stringify(usageAnalyticsModel.getCurrentUsageAnalytics()),
            markComplete: this.state.isNavigatingAwayOnQuizCompletion
        });
    },

    getTotalAnsweredCount: function () {
        var totalAnsweredQuestions = 0;
        this.state.quizQuestionAnswers.forEach(function (item) {
            if (item.isAnswered() && item.isAnswerSaved()) {
                totalAnsweredQuestions++;
            }
        });
        return totalAnsweredQuestions;
    },

    /**
     * Method to determine whether all answers are available when partial submission is not enabled.
     * @returns
     */
    isAllAnswersAvailable: function () {
        return (
            this.state.quizSettings.allowPartialSubmission ||
            (this.state.quizSettings.allowedDuration != -1 && this.getTimeLeftToComplete() <= 0) ||
            this.state.quizQuestionAnswers.every(
                (item) => item.getParticipantAnswerData().answers.length > 0
            )
        );
    },

    onSubmitAnswer: function () {
        var {shouldRevealExplanationByQuestion, isRevealCorrectnessOfOption} = this.state.quizSettings;
        if ((shouldRevealExplanationByQuestion || isRevealCorrectnessOfOption) && this.state.quizQuestionAnswers[this.state.currentQuestionNumber - 1].isAnswered()) {
            var totalAnsweredQuestions = this.getTotalAnsweredCount();
            var me = this;

            var callBack = function () {
                var questionAnswer = me.state.quizQuestionAnswers[me.state.currentQuestionNumber - 1];
                questionAnswer.participantAnswerSaved = true;
                me.setState({
                    quizQuestionAnswers: me.state.quizQuestionAnswers
                });
            }
            if (totalAnsweredQuestions === this.state.quizQuestionAnswers.length - 1) {
                this.submitParticipantResponses(null, callBack);
            } else {
                this.savePartcipantResponse(null, false, callBack);
            }
        }
    },

    participantStatus: {
        NOTSTARTED: 0,
        INPROGRESS: 1,
        SUBMITTED: 2
    }
});
