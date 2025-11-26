Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");
SkilltronUI.view.assignment.LearnerAssignmentActivityView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.InActiveActivityTrackerMixin],
    startTime: 0,

    propTypes: {
        ctrCls: React.PropTypes.string,
        assignmentId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool,
        onDone: React.PropTypes.func,
        forceActivityTracking: React.PropTypes.bool,
        activityTitle: React.PropTypes.string,
        isTeacherGrading: React.PropTypes.bool,
        onQuestionNavigate: React.PropTypes.func,
        activityData: React.PropTypes.object,
        moduleType: React.PropTypes.number,
        updateSeenQuestionsIndex : React.PropTypes.func,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            forceActivityTracking: false,
            activityTitle: "",
            isTeacherGrading: false,
            onQuestionNavigate: Utils.emptyFn,
            onAttachmentIndexUpdate: Utils.emptyFn,
            activityData:null,
            moduleType: null,
            updateSeenQuestionsIndex : Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            assignmentData: null,
            isResponseEditorEmpty: true, // state varible for maintaining flag whether editor has text or not
            questionAttachments: [],
            responseAttachments: [],
            selectedAttachmentNumber: 0,
            selectedAttachmentContext: Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE,
            isSubmitActionPerformed: false,
            isQuestionVisible: false,
            questionIndex: 0,
            learnerResponseText: "",
            avgScoreValueText: "",
            assignmentRepresentation: {},
            tabViewState : this.tabViewState.QUESTION_VIEW,
            canShowReattemptPopup : false,
            updateKey:new Date().valueOf(),
        };
    },

    componentWillUnmount: function () {
        this._isMounted = false;
        this.startTime = 0;
        Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
        this.cleanupActivityTimeTracker();
    },

    componentDidMount: function () {
        this.getAssignmentDetail();
        // First question is visible to the evaluator as soon as the page loads.
        this.props.updateSeenQuestionsIndex(0);
    },

    getAssignmentDetail: function(canReset){
        this._isMounted = true;
        var me = this;
        var getAssignmentUrl = "api/assignment/getStudentAssignment/{0}/{1}/{2}/{3}".format(this.props.assignmentId, this.props.forceActivityTracking, this.props.user.userId, this.props.isLearner);
        if (this.props.isTeacherGrading) {
            getAssignmentUrl = "api/assignment/getStudentAssignmentForGrading/{0}/{1}".format(this.props.assignmentId, this.props.userToGradeId);
        }
        var getAssignmentDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(getAssignmentUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                if (me._isMounted) {
                    var assignmentsDetails = JSON.parse(responseText);
                    var assignmentData = new Skilltron.model.assignment.LearnerAssignmentActivity(assignmentsDetails);
                    me.startTime = Date.now();
                    me.setupActivityTimeTracker();
                    if (assignmentsDetails.analyticsId) {
                        Skilltron.app.AppHelper.fire("corporateflow:activityDetailFetched", false);
                        Skilltron.app.AppHelper.fire("appflow:analyticsIdReceived", assignmentsDetails.analyticsId);
                    }
                    var rawObjectForEditor = assignmentData.getEditorInstanceOfResponseObject(me.state.questionIndex);
                    var learnerResponseText = (rawObjectForEditor) ? Draft.convertFromRaw(JSON.parse(rawObjectForEditor)).getPlainText() : "";
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        assignmentData: assignmentData,
                        learnerResponseText:learnerResponseText,
                        /*questionAttachments: (assignmentData.assignmentQuestions[0].questionAttachments !== null) ? assignmentData.assignmentQuestions[0].questionAttachments : [],
                        responseAttachments: (assignmentData.assignmentQuestions[0].responseAttachments !== null) ? assignmentData.assignmentQuestions[0].responseAttachments : [],*/
                        isQuestionVisible: !me.props.isTeacherGrading, // question default collapsed while teacher grading
                        updateKey:new Date().valueOf()
                    });
                    if(me.props.isTeacherGrading){
                        me.props.onQuestionNavigate(me.state.questionIndex, assignmentData.assignmentQuestions[me.state.questionIndex].feedbackAttachments);
                    }
                }
            }
        });
        getAssignmentDetails.submitRequest();

        Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView iconCls="icon-lessons"
                                            displayMsg={S.getLocaleText("assignmentView.learner.fetchingMessage")}/>);
    },
    showEmptyData: function () {
        return (
            <div>{S.getLocaleText("assignmentView.learner.emptyMessage")}</div>
        );
    },

    showData: function () {
        var isK12User = this.props.user.isK12Segment();
        var gradeValueSection = "", feedbackHeadingLabel = "", questionSectionCls = "question-section",userScoreCard = "";
        var themelist = new Skilltron.model.ThemeList();
        var assignmentResult = this.state.assignmentData.isLearnerPassed();
        if (isK12User) {
            feedbackHeadingLabel = S.getLocaleText("assignmentView.learner.teacherFeedbackHeading");
        } else {
            feedbackHeadingLabel = S.getLocaleText("assignmentView.learner.evaluatorFeedbackHeading");
        }

        // Show learner grade only when no attachment is selected
        if (this.state.selectedAttachmentNumber === 0 && !this.state.assignmentData.isSubmissionAllowed()) {
            var trainerFeedbackSection = [];
            this.state.assignmentData.getAllEvaluationsForQuestion(this.state.questionIndex).forEach(function (gradeInfo, index, evaluators) {
                var gradeInfoExists = this.state.assignmentData.isGradingAllowed() ? (gradeInfo.grade !== null) : (gradeInfo.comment !== null);
                if (!gradeInfoExists) {
                    return;
                }
                trainerFeedbackSection.push(
                    <div className={"trainer-feedback-container"} key={index}>
                        <div className={"heading from-evaluator"}>
                            {S.getLocaleText("assignmentView.learner.feedbackFromTrainerLabel").format(
                                evaluators.length === 1 ? "" : trainerFeedbackSection.length + 1)}
                            {this.state.assignmentData.getIsRubricsGrading(this.state.questionIndex) ?
                                <SkilltronUI.view.assignment.AssignmentRubricsView
                                    key={"e-" + trainerFeedbackSection.length + 1}
                                    assignmentData={this.state.assignmentData}
                                    questionIndex={this.state.questionIndex}
                                    isLearnerView={true}
                                    isUserGraded={true}
                                    user={this.props.user}
                                    usersRubricGrades={gradeInfo.usersRubricGrades}
                                    buttonCls={"open-activity-icon cta-button "}
                                    headerLbl={S.getLocaleText("assignmentView.feedbackFrom").format(evaluators.length === 1 ? "" : trainerFeedbackSection.length + 1)}
                                    btnLbl={S.getLocaleText("assignmentView.viewGrades")}/> : ""}
                        </div>
                        {gradeInfoExists && gradeInfo.grade !== null ?
                            <div
                                className={"heading"}>{S.getLocaleText("assignmentView.learner.yourGradeLabel")}</div> : ""
                        }
                        {gradeInfoExists && gradeInfo.grade !== null ?
                            <div className={"trainer-grade-section"}>
                                <span>{"{0}/{1}".format(gradeInfo.grade, parseFloat(this.state.assignmentData.getMaxPointsForQuestion(this.state.questionIndex)))}</span>
                            </div> : ""
                        }
                        {gradeInfoExists && gradeInfo.comment !== null ?
                            <div
                                className={"heading"}>{S.getLocaleText("assignmentView.learner.trainerFeedbackCommentLabel")}</div> : ""
                        }
                        {gradeInfoExists && gradeInfo.comment !== null ?
                            <div className="trainer-comment-section">
                                {gradeInfo.comment}
                            </div> : ""
                        }
                        {this.checkAndShowFeedbackAttachments(gradeInfo.gradedByUserId)}
                    </div>);
            }, this);
            if (!this.props.isTeacherGrading) {
                questionSectionCls += " question-with-feedback";
                gradeValueSection = (
                    <Scrollbars className="trainer-grade-and-feedback-section">
                        <div className={"trainer-feedback-section"}>
                            <div className="trainer-feedback-heading">{feedbackHeadingLabel}</div>
                            {trainerFeedbackSection}
                        </div>
                    </Scrollbars>
                );
                userScoreCard=(
                    <div className="avg-score-card">
                        <div className="score-header">
                            {this.state.assignmentData.getPassPercentage() === 0 ?
                                S.getLocaleText("assignmentView.yourScorecardLabel")
                                :
                                <div className="assignment-result">{S.getLocaleText("assignmentView.yourResult")}
                                    <span className={assignmentResult ? "result-pass ":"result-fail "}>{assignmentResult ? S.getLocaleText("assignmentView.passLabel"):S.getLocaleText("assignmentView.failLabel")}</span>
                                </div>
                            }
                        </div>
                        <div  className="percent-text">
                            {S.getLocaleText("assignmentView.yourScoreLabel")}
                        </div>
                        <div className="score-percentage">
                            <SkilltronUI.view.admin.KnobWidget totalCount={this.state.assignmentData.getTotalScore()}
                                                        activeCount={this.state.assignmentData.getAverageScore()}
                                                        innerTextRender={this.renderUserScore.bind(null,this.state.assignmentData)}
                                                        id="assessmentScore"
                                                        radialColor={themelist.getCurrentAccentColor()}/>
                        </div>
                        <div className="overall-score avg-points">
                            {S.getLocaleText("assignmentView.overallScoreLabel")}
                            <span className="score-text">
                                {this.state.assignmentData.calculateAvgActivityScore()}
                            </span>
                        </div>
                        <div className="question-count avg-points">
                            {S.getLocaleText("assignmentView.totalQuestionLabel")}
                            <span className="score-text">
                                {this.state.assignmentData.getTotalNumbersOfQuestion()}
                            </span>
                        </div>
                        {this.state.assignmentData.getRemainingReattempts() >
                            0 &&
                            !assignmentResult && (
                                <div className="reattempt-ctr">
                                    <AppButton
                                        buttonCls="reattempts-remaining"
                                                buttonLabel={
                                                    this.state.assignmentData.getAllowedReattempts() ===
                                                        -1
                                                        ? S.getLocaleText(
                                                            "assignmentView.reattemptLabel"
                                                        )
                                                        : S.getLocaleText(
                                                            "assignmentView.reattemptRemainingLabel"
                                                        ).format(
                                                            this.state.assignmentData.getRemainingReattempts()
                                                        )
                                                }
                                        clickHandler={this.showReattemptPopup}
                                    />
                                    <SkilltronUI.util.Tooltip
                                        message={
                                            S.getLocaleText("assignmentView.assignmentSettings.reattemptToBeatScoreLabel")
                                        }
                                        position={"top"}
                                        ctrCls={"reattempt-tooltip"}
                                    >
                                        <AppIcon
                                            iconCls="corp-info-icon"
                                            isNewIcon={true}
                                        />
                                    </SkilltronUI.util.Tooltip>
                                </div>
                        )}
                    </div>
                );
            }
        }

        var buttonContainer = "";
        var attachmentView = "";
        var assignmentViewCls = "";
        var assignmentFormCls = "col-xs-12 " + (!gradeValueSection ? "col-lg-10 col-lg-offset-1 " : "");
        if (this.state.selectedAttachmentNumber > 0) {
            assignmentViewCls = "assignment-view-v2 attachments-included col-xs-12 ";
            assignmentFormCls = "col-xs-6 ";
            attachmentView = this.renderAttachmentView(true);
        }
        else {
            assignmentViewCls = "assignment-view-v2 col-xs-12 ";
        }

        if (Heuristix.support.isMobilePhone()) {
            assignmentViewCls += " is-mobile ";
        }
        var questionsLength = this.state.assignmentData.getTotalNumbersOfQuestion();
        var nextPreviousQuestionCls = "secondary-button " + (questionsLength === 1 ? "hide" : "hidden-xs");
        if (this.state.assignmentData.isSubmissionAllowed()) {
            var saveAllowed = this.canSubmit();
            var ParticipantStatus =
                Skilltron.model.assignment.LearnerAssignmentActivity.ParticipantAssignmentQuestionStatus;
            buttonContainer = (
                <div className="button-container">
                    <AppButton buttonLabel={"common.previousButton"} clickHandler={this.moveUserToPreviousQuestion}
                               disabled={(this.state.questionIndex === 0)}
                               buttonCls={nextPreviousQuestionCls}
                               buttonIconCls="icon-previous"/>
                    <AppButton buttonLabel="common.saveButton" clickHandler={this.saveParticipantResponse}
                               buttonData={ParticipantStatus.INPROGRESS}
                               buttonIconCls="icon-save"/>
                    <AppButton buttonLabel={"common.submit"} clickHandler={this.saveParticipantResponse}
                               buttonCls="action"
                               buttonData={ParticipantStatus.SUBMITTED}
                               buttonIconCls="icon-okay" disabled={!saveAllowed}/>
                    <AppButton buttonLabel={"common.nextButton"} clickHandler={this.moveUserToNextQuestion}
                               disabled={(this.state.questionIndex + 1 === questionsLength)}
                               buttonCls={nextPreviousQuestionCls}
                               buttonIconCls="icon-next"/>
                </div>);
        } else {
            buttonContainer = (
                <div className="button-container">
                    <AppButton buttonLabel={"common.previousButton"} clickHandler={this.moveUserToPreviousQuestion}
                               disabled={(this.state.questionIndex === 0)}
                               buttonCls={nextPreviousQuestionCls}
                               buttonIconCls="icon-previous"/>
                    <AppButton buttonLabel="common.doneButton" clickHandler={this.props.onDone} buttonCls="action"
                               buttonIconCls="icon-okay"/>
                    <AppButton buttonLabel={"common.nextButton"} clickHandler={this.moveUserToNextQuestion}
                               buttonCls={nextPreviousQuestionCls}
                               disabled={(this.state.questionIndex + 1 === questionsLength)}
                               buttonIconCls="icon-next"/>
                </div>);
        }
        var dropDownIcon = "expand-question not-themed ";
        if (this.state.isQuestionVisible) {
            dropDownIcon += "expanded";
        }

        var tabs = [
        {
            name: S.getLocaleText("assignmentView.questionLabel"),
            data: this.tabViewState.QUESTION_VIEW,
            ctrCls: "question-tab",
            active: this.state.tabViewState === this.tabViewState.QUESTION_VIEW
        }
        ];

        if(this.state.assignmentData.isRequiredEvaluationCompleted() && this.props.isLearner && this.state.assignmentData.isGradingAllowed()){
            tabs.push(
                {
                    name: S.getLocaleText("assignmentView.scoreCardLabel"),
                    data: this.tabViewState.CARD_VIEW,
                    ctrCls: "scorecard-tab",
                    active: this.state.tabViewState === this.tabViewState.CARD_VIEW
                }
            );
        }

        if(this.state.assignmentData.participantStatus === this.participantStatus.SUBMITTED || this.state.assignmentData.participantStatus === this.participantStatus.SUBMITTED_AND_GRADED_BY_MANAGER){
            tabs.reverse();
        }

        var toRender="";
        switch(this.state.tabViewState){

            case this.tabViewState.CARD_VIEW:
                toRender = userScoreCard;
                break;

            case this.tabViewState.QUESTION_VIEW:
                toRender =
                    <div className={"assignment-response-container full-height"}>
                        <div className={questionSectionCls}>
                            {this.getQuestionNavigator()}
                            <Scrollbars>
                                <div className="question-response-container learner-response-container" data-dz-unique-id={"learner-assignment-question-response-1749727071258"}>
                                    
                                    <div className="question-text-container toggle-question"
                                            onClick={this.toggleQuestionVisibility}>
                                        <div className={"question-text"}>
                                            {"{0} {1}".format(S.getLocaleText("common.question"), this.state.questionIndex + 1)}
                                            <AppIcon ctrCls={dropDownIcon} iconCls="icon-dropdown"/>
                                        </div>
                                        {this.renderAttachmentMandate()}
                                        {this.renderPointsForQuestion()}
                                    </div>
                                    {
                                        !this.state.isQuestionVisible ? "" :
                                            <SkilltronUI.util.RichTextEditor
                                                key={this.state.questionIndex}
                                                rawDataForEditor={this.state.assignmentData.getEditorInstanceOfQuestionObject(this.state.questionIndex)}
                                                ref="questionEditor"
                                                disabled={true}/>
                                    }
                                    {
                                        !this.state.isQuestionVisible ? "" : this.checkAndShowQuestionAttachments()
                                    }
                                    {
                                        !this.state.isQuestionVisible ? "" : this.checkAndShowAssignmentAttachments()
                                    }
                                    {this.displayResponseEditor()}
                                    {this.checkAndShowResponseAttachments()}
                                </div>
                            </Scrollbars>
                            {buttonContainer}
                        </div>
                        {gradeValueSection}
                    </div>;
                break;
        }
        var tabView =
        (<TabbedComponent tabs={tabs} ctrCls={"new-tabs-container hidden-xs"} iconCls={"icon-mmodule-count"}
                                   onTabSelection={this.changeViewState}/>);
        return (
            <div className={assignmentViewCls + this.props.ctrCls}>
                <div className={assignmentFormCls + "assignment-form "}>
                    {tabs.length > 1 && tabView}
                    {toRender}
                </div>
                {attachmentView}
                {this.renderSubmitConfirmation()}
                {this.renderReattemptPopup()}
            </div>);
    },

    showReattemptPopup:function(){
        this.setState({
            canShowReattemptPopup:true
        });
    },

    renderReattemptPopup:function(){
        if(this.state.canShowReattemptPopup){
            return(
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={S.getLocaleText("assignmentView.reattemptPopupText")}
                        onCancel={()=>{this.setState({canShowReattemptPopup : false})}}
                        onSubmit={this.resetAssignmentActivity}>
                    </SkilltronUI.util.CorporateUserConfirmationAlert>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
    },

    resetAssignmentActivity:function(){
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("assignmentView.resettingAssignmentText")});
        var resetAssignment = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/{0}/reset".format(me.props.assignmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (data) {
                me.setState({
                    canShowReattemptPopup : false,
                    tabViewState : me.tabViewState.QUESTION_VIEW,
                    questionIndex : 0
                },()=>{
                    me.resetAssignmentData();
                    me.getAssignmentDetail(true);
                    Skilltron.app.AppHelper.hideLoadingMask();
                })
            }
        });
        resetAssignment.submitRequest();
    },

    resetAssignmentData: function(){
        var activityData = this.props.activityData;
        var userStatus = this.participantStatus.INPROGRESS;

        activityData.setInProgress();
        activityData.setUserStatus(userStatus);
        activityData.isCompleted = false;
    },


    getQuestionNavigator: function () {
        var questionsLength = this.state.assignmentData.getTotalNumbersOfQuestion();
        if (questionsLength === 1) {
            return "";
        }
        var questionThumbnails = [];
        var me = this;
        var isDraft = this.state.assignmentData.isDraft() &&
            this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType);
        for (var i = 0; i < questionsLength; i++) {
            var questionId = this.state.assignmentData.getQuestionId(i);
            var cls = "question-thumbnail {0}".format((i === me.state.questionIndex) ? "current-question" : "");
            questionThumbnails.push(
                <div key={questionId} className={cls} data-questionnumber={i} onClick={me.switchQuestion}>{i + 1}</div>
            )
        }
        return (
            <div className="question-navigator">
                <div className="question-scroller">
                    {questionThumbnails}
                </div>
            </div>
        );
    },

    renderUserScore: function (data) {
        var percentageScored = "{0}%".format(Math.round(Math.max(0,data.getAverageScore()) / data.getTotalScore() * 100));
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

    renderAttachmentMandate: function () {
        var respAttachmentMandatoryDisplay = "";
        if (this.state.assignmentData.isAttachmentAllowed() || !this.props.isTeacherGrading) {
            var isResponseAttachmentMandatory = this.state.assignmentData.getResponseAttachmentMandateValue(this.state.questionIndex);
            if (isResponseAttachmentMandatory) {
                respAttachmentMandatoryDisplay =
                    <div
                        className={"mandatory-msg question-meta-label"}>({S.getLocaleText("assignmentView.mandatoryAttachmentMsg")})</div>;
            }
        }
        return respAttachmentMandatoryDisplay;
    },

    renderPointsForQuestion: function () {
        var points = "";
        if (this.state.assignmentData.isGradingAllowed()) {
            var maxPointValue = this.state.assignmentData.getMaxPointsForQuestion(this.state.questionIndex);
            points = <div className="checkbox-container maxpoint-container question-meta-label">
                ({"{0} {1}".format(maxPointValue, S.getLocaleText("assignmentView.pointsLabel"))})
            </div>;
        }
        return points;
    },

    switchQuestion: function (e) {
        var questionNumber = parseInt(e.currentTarget.getAttribute("data-questionnumber"));
        this.updateUserResponse();
        if (this.state.selectedAttachmentNumber > 0) {
            this.closeAttachment();
        }
        var rawObjectForEditor = this.state.assignmentData.getEditorInstanceOfResponseObject(questionNumber);
        this.setState({
            questionIndex: questionNumber,
            learnerResponseText: (rawObjectForEditor) ? Draft.convertFromRaw(JSON.parse(rawObjectForEditor)).getPlainText() : ""
        }, function () {
            if (this.props.isTeacherGrading) {
                this.props.updateSeenQuestionsIndex(questionNumber);
                var currentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
                this.props.onQuestionNavigate(questionNumber, currentQuestion.feedbackAttachments);
            }
        });
    },

    toggleQuestionVisibility: function () {
        this.setState({isQuestionVisible: !this.state.isQuestionVisible});
    },

    showCaptureVideo: function () {
        this.setState({
            attachmentType: 3,
            mediaType: Skilltron.model.FileAttachment.MediaTypes.VIDEO
        }, this.showFileSelectionForNewAttachment)
    },

    showCaptureAudio: function () {
        this.setState({
            attachmentType: 2,
            mediaType: 2
        }, this.showFileSelectionForNewAttachment);
    },

    showFileSelection: function () {
        this.setState({
            attachmentType: Skilltron.model.FileAttachment.AttachmentTypes.FILE,
            mediaType: Skilltron.model.FileAttachment.MediaTypes.FILE
        }, this.showFileSelectionForNewAttachment);
    },

    showFileSelectionForNewAttachment: function () {
        var currentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
        var currAttachments = currentQuestion.responseAttachments;
        currAttachments.push(new Skilltron.model.FileAttachment({
            attachmentId: new Date().valueOf(),
            attachmentType: this.state.attachmentType,
            attachmentContextType: Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE,
            mediaType: this.state.mediaType
        }));
        this.setState({
            currAttachments: currAttachments,
            selectedAttachmentNumber: currAttachments.length
        }, this.props.onAttachmentSelection);
    },

    renderAttachmentView: function (isCalledFromThisComponent) {
        // function is accessed by parent component
        if (this.props.isTeacherGrading && isCalledFromThisComponent) {
            return "";
        }
        if (this.state.selectedAttachmentNumber === 0) {
            return "";
        }
        var attachmentCollection;
        var currentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
        if (this.state.selectedAttachmentContext === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE) {
            attachmentCollection = currentQuestion.responseAttachments;
        }
        else if (this.state.selectedAttachmentContext === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_ATTACHMENT) {
            attachmentCollection = this.state.assignmentData.assignmentAttachments;
        }
        else if (this.state.selectedAttachmentContext === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK){
            attachmentCollection = currentQuestion.feedbackAttachments;
        }
        else {
            attachmentCollection = currentQuestion.questionAttachments;
        }


        var attachmentInfo = attachmentCollection[this.state.selectedAttachmentNumber - 1];
        var attachmentViewCls = "";
        if (Heuristix.support.isMobilePhone()) {
            attachmentViewCls = "col-xs-12";
        } else {
            attachmentViewCls = "col-xs-6";
        }
        return (
            <div
                className={"{0} assignment-attachment attachment-panel full-height position-relative ".format(attachmentViewCls)}>
                <SkilltronUI.view.attachment.AttachmentView key={attachmentInfo.attachmentId}
                                                            user={this.props.user}
                                                            isPublished={false}
                                                            timerSecs={180}
                                                            contextId={currentQuestion.questionId}
                                                            attachmentType={this.state.attachmentType}
                                                            contextType={attachmentInfo.attachmentContextType}
                                                            mediaType={this.state.mediaType}
                                                            attachmentData={attachmentInfo}
                                                            onAttachmentEmbed={this.updateAttachmentData}
                                                            selectedAttachmentNumber={this.state.selectedAttachmentNumber}
                                                            onCancel={this.closeAttachment}/>
                <AppButton buttonCls="attachment-close-btn" buttonIconCls="icon-close-delete"
                           clickHandler={this.closeAttachment}/>
            </div>);
    },

    closeAttachment: function () {
        this.setState({
            selectedAttachmentNumber: 0,
            selectedAttachmentContext: Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE
        }, function () {
            if (this.props.isTeacherGrading) {
                this.props.onAttachmentIndexUpdate(false);
            }
            if (!Heuristix.support.isMobilePhone()) {
                this.props.onAttachmentCancel();
            }
        });
    },

    checkAndShowQuestionAttachments: function () {
        var attachmentsDisplay = "";
        var assignmentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
        var attachments = assignmentQuestion.questionAttachments;
        var isQuestionAttachment = this.state.selectedAttachmentContext === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_QUESTION;
        if (attachments.length > 0) {
            var attachmentItems = [];
            attachments.forEach(function (attachment, index) {
                if (attachment.fileUrl) {
                    attachmentItems.push(
                        <SkilltronUI.view.attachment.AttachmentItemDisplay key={attachment.attachmentId}
                                                                           onAttachmentSelection={this.openAttachment}
                                                                           isSelected={(this.state.selectedAttachmentNumber === index + 1) && isQuestionAttachment}
                                                                           attachmentData={attachment}
                                                                           user={this.props.user}
                                                                           isDownloadable={true}
                                                                           notDeletable={true}
                                                                           onRemoveAttachment={this.deleteFileAttachment}/>);
                }
            }, this);
            if (attachmentItems.length > 0) {
                attachmentsDisplay = (
                    <div className="attachments-container">
                        <div className="setting-heading">
                            {S.getLocaleText("assignmentView.settingsHeading")}
                        </div>
                        <ul className="file-attachments-list">
                            {attachmentItems}
                        </ul>
                    </div>
                );
            }
        }

        return attachmentsDisplay;
    },

    checkAndShowFeedbackAttachments: function (gradedByUserId) {
        var attachmentsDisplay = "";
        var assignmentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
        var attachments = (assignmentQuestion.feedbackAttachments || []).filter(function(attachment){
            return attachment.uploadedBy === gradedByUserId;
        });
        var isQuestionAttachment = this.state.selectedAttachmentContext === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK;
        if (attachments.length > 0) {
            var attachmentItems = [];
            attachments.forEach(function (attachment, index) {
                if (attachment.fileUrl) {
                    attachmentItems.push(
                        <SkilltronUI.view.attachment.AttachmentItemDisplay key={attachment.attachmentId}
                                                                           onAttachmentSelection={this.openAttachment}
                                                                           isSelected={(this.state.selectedAttachmentNumber === index + 1) && isQuestionAttachment}
                                                                           attachmentData={attachment}
                                                                           user={this.props.user}
                                                                           isDownloadable={true}
                                                                           notDeletable={true} />);
                }
            }, this);
            if (attachmentItems.length > 0) {
                attachmentsDisplay = (
                    <div className="feedback-attachments-container attachments-container">
                        <div className="heading">
                            {S.getLocaleText("assignmentView.learner.feedbackAttachmentsHeading")}
                        </div>
                        <ul className="file-attachments-list">
                            {attachmentItems}
                        </ul>
                    </div>
                );
            }
        }

        return attachmentsDisplay;
    },

    checkAndShowAssignmentAttachments: function () {
        var commonAttachmentsDisplay = "";
        var assignmentAttachments = this.state.assignmentData.assignmentAttachments;
        if (assignmentAttachments.length > 0) {
            var attachmentItems = [];
            var showSettings = this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType);
            var isDraft = this.state.assignmentData.isDraft() &&
                this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType);
            var isAssignmentAttachment = this.state.selectedAttachmentContext === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_ATTACHMENT;
            assignmentAttachments.forEach(function (attachment, index) {
                attachmentItems.push(
                    <SkilltronUI.view.attachment.AttachmentItemDisplay key={attachment.attachmentId}
                                                                       onAttachmentSelection={this.openAttachment}
                                                                       isSelected={(this.state.selectedAttachmentNumber === index + 1) && isAssignmentAttachment}
                                                                       attachmentData={attachment}
                                                                       showDownloadSettings={showSettings}
                                                                       user={this.props.user}
                                                                       notDeletable={!isDraft}
                                                                       onRemoveAttachment={this.deleteFileAttachment}/>);
            }, this);

            commonAttachmentsDisplay = (
                <div className="attachments-container common-attachments">
                    <div className="setting-heading">
                        {S.getLocaleText("assignmentView.commonAttachmentsLabel")}
                    </div>
                    <ul className="file-attachments-list">
                        {attachmentItems}
                    </ul>
                </div>);
        }

        return commonAttachmentsDisplay;
    },

    checkAndShowResponseAttachments: function () {
        var attachmentsDisplay = "";
        var assignmentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
        var attachments = assignmentQuestion.responseAttachments;
        var isResponseAttachment = this.state.selectedAttachmentContext === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE;
        var canShowAttachment = this.state.assignmentData.isAttachmentAllowed() || this.state.assignmentData.isWebcamAllowed()
        if ((canShowAttachment && this.state.assignmentData.isSubmissionAllowed()) || attachments.length > 0) {
            var attachmentItems = [];
            attachments.forEach(function (attachment, index) {
                attachment.isDownloadable = true; // Response attachments are always downloadable
                attachmentItems.push(
                    <SkilltronUI.view.attachment.AttachmentItemDisplay key={attachment.attachmentId}
                                                                       onAttachmentSelection={this.openAttachment}
                                                                       isSelected={(this.state.selectedAttachmentNumber === index + 1) && isResponseAttachment}
                                                                       attachmentData={attachment}
                                                                       user={this.props.user}
                                                                       notDeletable={this.props.isTeacherGrading || !this.state.assignmentData.isSubmissionAllowed()}
                                                                       onRemoveAttachment={this.deleteFileAttachment}/>);
            }, this);

            var isResponseAttachmentMandatory = this.state.assignmentData.getResponseAttachmentMandateValue(this.state.questionIndex);
            var mandatoryIcon = !this.props.isTeacherGrading && isResponseAttachmentMandatory ?
                <AppIcon iconCls="icon-required-field" ctrCls="required-field-icon"/> : "";

            attachmentsDisplay = (<div className="attachments-container">
                <div className="setting-heading">
                    {S.getLocaleText("assignmentView.learner.responseAttachmentHeading").format(this.state.questionIndex + 1)}
                    {mandatoryIcon}
                    {this.renderAttachmentButtons()}
                </div>
                <ul className="file-attachments-list">
                    {attachmentItems}
                </ul>
            </div>);
        }

        return attachmentsDisplay;
    },

    deleteFileAttachment: function (attachmentId, isNew, attachment) {
        var removeAttachmentFromListing = function () {
            var assignmentData = this.state.assignmentData;
            var currentQuestion = assignmentData.assignmentQuestions[this.state.questionIndex];
            var currAttachments = currentQuestion.responseAttachments;
            if (Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK === attachment.attachmentContextType) {
                currAttachments = currentQuestion.feedbackAttachments;
            }

            if (currAttachments.length > 0) {
                var indexOfItemToRemove = currAttachments.findIndex(function (a) {
                    return a.attachmentId === attachmentId;
                });
                var removedItem = currAttachments.findAndRemove(function (a) {
                    return a.attachmentId === attachmentId;
                });
                if (removedItem) {
                    if (Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK === attachment.attachmentContextType) {
                        currentQuestion.feedbackAttachments = currAttachments;
                        this.props.onRemoveFeedbackAttachment(currAttachments, indexOfItemToRemove);
                    } else {
                        currentQuestion.responseAttachments = currAttachments;
                    }
                    assignmentData.assignmentQuestions[this.state.questionIndex] = currentQuestion;
                    if (indexOfItemToRemove === this.state.selectedAttachmentNumber - 1) {
                        this.setState({
                            assignmentData: assignmentData,
                            selectedAttachmentNumber: 0
                        });
                    } else if (indexOfItemToRemove < this.state.selectedAttachmentNumber - 1) {
                        this.setState({
                            assignmentData: assignmentData,
                            selectedAttachmentNumber: this.state.selectedAttachmentNumber - 1
                        });
                    } else {
                        this.setState({
                            assignmentData: assignmentData
                        });
                    }
                }
            }
        };

        if (isNew) {
            removeAttachmentFromListing.call(this);
            return;
        }

        var me = this;
        var deleteAttachment = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/deleteFileAttachment/{0}".format(attachmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);

                // Remove the deleted attachment from the UI listing
                removeAttachmentFromListing.call(me);
            }
        });
        deleteAttachment.submitRequest();
    },

    openAttachment: function (attachment) {
        if (this.props.isTeacherGrading) {
            this.props.onAttachmentIndexUpdate(true);
        }
        var indexOfItemToOpen = -1;
        var assignmentData = this.state.assignmentData;
        var currentQuestion = assignmentData.assignmentQuestions[this.state.questionIndex];
        if (Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE === attachment.attachmentContextType) {
            indexOfItemToOpen = currentQuestion.responseAttachments.findIndex(function (a) {
                return a.attachmentId === attachment.attachmentId;
            });
        }
        else if (Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_ATTACHMENT === attachment.attachmentContextType) {
            indexOfItemToOpen = assignmentData.assignmentAttachments.findIndex(function (a) {
                return a.attachmentId === attachment.attachmentId;
            });
        }
        else if (Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK === attachment.attachmentContextType) {
            indexOfItemToOpen = currentQuestion.feedbackAttachments.findIndex(function (a) {
                return a.attachmentId === attachment.attachmentId;
            });
        }
        else {
            indexOfItemToOpen = currentQuestion.questionAttachments.findIndex(function (a) {
                return a.attachmentId === attachment.attachmentId;
            });
        }

        if (indexOfItemToOpen >= 0) {
            var itemToOpen = indexOfItemToOpen + 1;
            this.setState({
                selectedAttachmentNumber: itemToOpen,
                selectedAttachmentContext: attachment.attachmentContextType
            }, function () {
                if (this.props.isTeacherGrading) {
                    this.props.onAttachmentIndexUpdate(true);
                }
                this.props.onAttachmentSelection();
            });
        }
    },

    updateAttachmentData: function (attachmentId, updatedAttachment) {
        var assignmentData = this.state.assignmentData;
        var currentQuestion = assignmentData.assignmentQuestions[this.state.questionIndex];
        var currAttachments = currentQuestion.responseAttachments;
        if (currAttachments.length > 0) {
            var indexOfItemToReplace = currAttachments.findIndex(function (a) {
                return a.attachmentId === attachmentId;
            });
            if (indexOfItemToReplace === -1) {
                currAttachments.push(new Skilltron.model.FileAttachment(updatedAttachment));
            } else {
                currAttachments[indexOfItemToReplace] = new Skilltron.model.FileAttachment(updatedAttachment);
            }
            currentQuestion.responseAttachments = currAttachments;
            assignmentData.assignmentQuestions[this.state.questionIndex] = currentQuestion;

            this.setState({
                assignmentData: assignmentData
            }, function () {
                if (assignmentData.participantStatus === Skilltron.model.assignment.LearnerAssignmentActivity.ParticipantAssignmentQuestionStatus.NOTSTARTED) {
                    assignmentData.partcipantStatus = Skilltron.model.assignment.LearnerAssignmentActivity.ParticipantAssignmentQuestionStatus.INPROGRESS;
                    this.saveParticipantResponse(null, Skilltron.model.assignment.LearnerAssignmentActivity.ParticipantAssignmentQuestionStatus.INPROGRESS);
                }
            });
        }
    },

    renderAttachmentButtons: function () {
        var toRender = [], i = 0;
        if (this.props.isTeacherGrading) {
            return "";
        }
        if (this.state.assignmentData.isSubmissionAllowed()) {
            if (this.state.assignmentData.isAttachmentAllowed() && Skilltron.app.NativeAppHelper.isiOS11()) {
                toRender.push(
                    <AppButton buttonIconCls="icon-attachment" key={i++}
                               buttonLabel={S.getLocaleText("assignmentView.addAttachment")}
                               buttonCls="add-attachment-btn cta-button"
                               clickHandler={this.showFileSelection}/>
                );
            }
            else {
                if (this.state.assignmentData.isAttachmentAllowed()) {
                    toRender.push(
                        <AppButton buttonIconCls="icon-attachment" key={i++}
                                   buttonLabel={S.getLocaleText("assignmentView.addAttachment")}
                                   buttonCls="add-attachment-btn cta-button"
                                   clickHandler={this.showFileSelection}/>);
                }
                if (this.state.assignmentData.isWebcamAllowed()) {
                    toRender.push(
                        <AppButton buttonIconCls="icon-capture" key={i++}
                                   buttonLabel={S.getLocaleText("assignmentView.attachView.recordVideo")}
                                   buttonCls="record-response-btn cta-button"
                                   clickHandler={this.showCaptureVideo}/>);
                    toRender.push(
                        <AppButton buttonIconCls="icon-say" key={i++}
                                   buttonLabel={S.getLocaleText("assignmentView.attachView.recordOnlyAudioMsg")}
                                   buttonCls="record-response-btn cta-button"
                                   clickHandler={this.showCaptureAudio}/>);
                }
            }
        }

        return toRender;
    },

    canSubmit: function () {
        var editorResponseCollection = [], totalNoOfQuestions = this.state.assignmentData.getTotalNumbersOfQuestion();
        var isCurrentResponseEmpty = false;
        var nonMandateAttachmentNotSatisfiedForQuestions =this.state.assignmentData.getResponsesWhichDoNotSatisifiesNonMandateAttachment();
        if (Heuristix.support.isMobilePhone()) {
            isCurrentResponseEmpty = (this.state.learnerResponseText === "");
        } else {
            isCurrentResponseEmpty = this.state.isResponseEditorEmpty;
        }
        for (var i = 0; i < totalNoOfQuestions; i++) {
            if(nonMandateAttachmentNotSatisfiedForQuestions.includes(i+1)){
                if (this.state.questionIndex === i) {
                    editorResponseCollection.push(!isCurrentResponseEmpty);
                } else {
                    var responseObject = this.state.assignmentData.getEditorInstanceOfResponseObject(i);
                    editorResponseCollection.push(responseObject != null);
                }
            }
            else{
                editorResponseCollection.push(true); //Made textInput value always true for Mandatory attachments.
            }
        }
        var isNegativePresent = editorResponseCollection.findIndex(function (item) {
            return !item
        });

        return (isNegativePresent === -1);
    },

    displayResponseEditor: function () {
        var rawObjectForEditor = this.state.assignmentData.getEditorInstanceOfResponseObject(this.state.questionIndex);

        var responseHeading = this.props.isTeacherGrading ? S.getLocaleText("assignmentView.gradeListing.user.responseLabel") : S.getLocaleText("assignmentView.learner.studentResponseHeading");
        var isEditorDisabled = (!this.props.isTeacherGrading) ? !this.state.assignmentData.isSubmissionAllowed() : true;
        var isRubricsGrading = this.state.assignmentData.getIsRubricsGrading(this.state.questionIndex);
        return (
            <div className="response-container">
                <div className="question-text response-text">
                    {responseHeading}
                    {isRubricsGrading && !this.props.isTeacherGrading && !isEditorDisabled ?
                        <SkilltronUI.view.assignment.AssignmentRubricsView key={1}
                                                                           assignmentData={this.state.assignmentData}
                                                                           questionIndex={this.state.questionIndex}
                                                                           isLearnerView={true}

                                                                           user={this.props.user}
                                                                           isUserGraded={false}
                                                                           buttonCls={"open-activity-icon cta-button "}
                                                                           headerLbl={S.getLocaleText("assignmentView.rubricElements")}
                                                                           btnLbl={S.getLocaleText("assignmentView.viewGradingCriteria")}/>
                        : ""}
                </div>
                {
                    (Heuristix.support.isMobilePhone()) ?
                        <SkilltronUI.util.ExpandingTextArea
                            key={this.state.questionIndex || this.state.updateKey}
                            ctrCls="response-mobile-editor"
                            onChange={this.setLearnerResponseText}
                            placeholder={S.getLocaleText("assignmentView.learner.typeYourResponsePlaceholder")}
                            disabled={isEditorDisabled}
                            value={this.state.learnerResponseText}
                        />
                        :
                        <SkilltronUI.util.RichTextEditor
                            ref="answerEditor"
                            key={this.state.questionIndex || this.state.updateKey}
                            ctrCls={isEditorDisabled?"response-text":""}
                            placeholderText={isEditorDisabled?S.getLocaleText("assignmentView.learner.noResponsePlaceholder"):S.getLocaleText("assignmentView.learner.typeYourResponsePlaceholder")}
                            disabled={isEditorDisabled}
                            rawDataForEditor={rawObjectForEditor}
                            onEditorUpdate={this.updateEditorContent}/>

                }
            </div>
        );
    },

    setLearnerResponseText: function (value) {
        this.setState({learnerResponseText: value});
    },

    updateEditorContent: function (isEmpty) {
        this.setState({isResponseEditorEmpty: isEmpty});
    },

    saveParticipantResponse: function (e, participantStatus) {
        var ParticipantStatus = Skilltron.model.assignment.LearnerAssignmentActivity.ParticipantAssignmentQuestionStatus;
        if (participantStatus === ParticipantStatus.SUBMITTED) {
            var mandateAttachmentNotSatisfiedForQuestions = [];
            if (this.state.assignmentData.isAttachmentAllowed()||this.state.assignmentData.isWebcamAllowed()||this.state.assignmentData.isYoutubeAllowed()) {
                mandateAttachmentNotSatisfiedForQuestions = this.state.assignmentData.getResponsesWhichDoNotSatisifiesMandateAttachment();
            }
            if (mandateAttachmentNotSatisfiedForQuestions.length > 0) {
                var questionsLength = this.state.assignmentData.getTotalNumbersOfQuestion();
                var userAlertText = "";
                if (questionsLength === 1) {
                    userAlertText = S.getLocaleText("assignmentView.learner.mandatorySubmissionLabel");
                } else {
                    if (mandateAttachmentNotSatisfiedForQuestions.length === 1) {
                        userAlertText = S.getLocaleText("assignmentView.learner.participantResponse.singular").format(mandateAttachmentNotSatisfiedForQuestions.join());
                    } else {
                        userAlertText = S.getLocaleText("assignmentView.learner.participantResponse.plural").format(mandateAttachmentNotSatisfiedForQuestions.join());
                    }
                }
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: userAlertText
                });

                return;
            }
        }

        var questionResponseDefinition = "";
        if (!Heuristix.support.isMobilePhone()) {
            questionResponseDefinition = this.refs.answerEditor.getEditorContentDefinition();
        } else {
            questionResponseDefinition = Draft.convertToRaw(Draft.ContentState.createFromText(this.state.learnerResponseText));
        }
        this.state.assignmentData.setAssignmentQuestionResponseValue(this.state.questionIndex, JSON.stringify(questionResponseDefinition));

        var questionResponseCollection = this.state.assignmentData.assignmentQuestions.map(function (question) {
            return {
                questionId: question.questionId,
                responseObject: question.responseRawText,
                questionContextID: this.props.assignmentId
            };
        }, this);


        if (participantStatus === ParticipantStatus.SUBMITTED) {
            this.setState({
                assignmentRepresentation: {
                    assignmentId: this.props.assignmentId,
                    timeSpent: Date.now() - this.startTime,
                    assignmentStatus: participantStatus,
                    assignmentQuestions: questionResponseCollection
                },
                showSubmitConfirmation: true
            });
        } else {
            this.setState({
                assignmentRepresentation: {
                    assignmentId: this.props.assignmentId,
                    timeSpent: Date.now() - this.startTime,
                    assignmentStatus: participantStatus,
                    assignmentQuestions: questionResponseCollection
                }
            }, function () {
                this.saveParticipantAssignmentResponse();
            });
        }

    },

    renderSubmitConfirmation: function () {
        if (this.state.showSubmitConfirmation) {
            return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                 displayNoButton={true}
                                                                 yesButtonText={S.getLocaleText("common.yesButton")}
                                                                 noButtonText={S.getLocaleText("common.noButton")}
                                                                 onSubmit={this.submitAssignmentResponse}
                                                                 onCancel={this.hideSubmitConfirmation}
                                                                 messageText={S.getLocaleText("assignmentView.learner.assignmentSubmissionMsg")}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return "";
    },

    submitAssignmentResponse: function () {
        this.setState({
            showSubmitConfirmation: false,
            isSubmitActionPerformed: true
        }, function () {
            var activityData = this.props.activityData;
            if(!this.state.assignmentData.getIsPassNeeded() && this.state.assignmentData.isRequiredEvaluationCompleted()){
                activityData.setCompleted();
            }
            activityData.setIsGraded(false);
            activityData.setIsConsumed();
            activityData.setUserStatus(this.participantStatus.SUBMITTED);
            this.saveParticipantAssignmentResponse();
        })
    },

    hideSubmitConfirmation: function () {
        this.setState({
            showSubmitConfirmation: false,
            assignmentRepresentation: {}
        })
    },

    saveParticipantAssignmentResponse: function () {

        var ParticipantStatus = Skilltron.model.assignment.LearnerAssignmentActivity.ParticipantAssignmentQuestionStatus;
        var message = this.state.assignmentRepresentation.assignmentStatus === ParticipantStatus.SUBMITTED ?
            S.getLocaleText("assignmentView.learner.submitAssignmentInProgress") : S.getLocaleText("assignmentView.learner.saveAssignmentInProgress");
        Skilltron.app.AppHelper.showLoadingMask({text: message});

        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/saveParticipantAssignmentResponse"),
            parameterString: JSON.stringify(this.state.assignmentRepresentation),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                if (me.state.assignmentRepresentation.assignmentStatus === ParticipantStatus.SUBMITTED && Skilltron.app.AppHelper.learnerInsideLiveClass()) {
                    Skilltron.app.LiveSessionsHelper.sendActivitySubmissionMessageFromLearner({
                        liveSessionId: Skilltron.app.AppHelper.getLiveSessionId(),
                        activityId: me.props.assignmentId
                    });
                }
                me.setState({
                    assignmentRepresentation: {}
                }, function () {
                    if (me.state.isSubmitActionPerformed) {
                        me.props.onDone();
                    }
                })
            }
        });
        saveOperation.submitRequest();
    },

    updateCurrentUsageAnalytics: function (onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;
        var isCompleted = this.state.isSubmitActionPerformed;
        var totalTimeSpent = this.handleTimeTrackingOnSubmit();
        onUpdate({
            metaData: "",
            markComplete: !this.state.assignmentData.getIsPassNeeded() ? isCompleted : false,
            actualTimeSpent: totalTimeSpent
        });
    },

    moveUserToPreviousQuestion: function (e, f, cb) {
        if (!cb) {
            cb = Utils.emptyFn;
        }
        if (this.state.questionIndex === 0) {
            return;
        }
        if (this.state.assignmentData) { // if previous button called  from grading view and component not loaded
            if (this.state.assignmentData.isSubmissionAllowed()) {
                this.updateUserResponse();
            }
            //closing attachment
            if (this.state.selectedAttachmentNumber > 0) {
                this.closeAttachment();
            }
            var rawObjectForEditor = this.state.assignmentData.getEditorInstanceOfResponseObject(this.state.questionIndex - 1);

            this.setState({
                questionIndex: this.state.questionIndex - 1,
                learnerResponseText: (rawObjectForEditor) ? Draft.convertFromRaw(JSON.parse(rawObjectForEditor)).getPlainText() : ""
            }, function(){
                this.props.updateSeenQuestionsIndex(this.state.questionIndex);
                var currentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
                cb(currentQuestion.feedbackAttachments);
            });
        }

    },

    moveUserToNextQuestion: function (e, f, cb) {
        if (!cb) {
            cb = Utils.emptyFn;
        }
        if (this.state.assignmentData) { // if next button called  from grading view and component not loaded
            if (this.state.questionIndex + 1 < this.state.assignmentData.getTotalNumbersOfQuestion()) {
                this.updateUserResponse();
                //closing attachment
                if (this.state.selectedAttachmentNumber > 0) {
                    this.closeAttachment();
                }
                var rawObjectForEditor = this.state.assignmentData.getEditorInstanceOfResponseObject(this.state.questionIndex + 1);

                this.setState({
                    selectedAttachmentNumber: 0,
                    questionIndex: this.state.questionIndex + 1,
                    learnerResponseText: (rawObjectForEditor) ? Draft.convertFromRaw(JSON.parse(rawObjectForEditor)).getPlainText() : ""
                }, function(){
                    this.props.updateSeenQuestionsIndex(this.state.questionIndex);
                    var currentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
                    cb(currentQuestion.feedbackAttachments);
                });
            }
        }
        return;
    },

    updateUserResponse: function () {
        if (this.state.assignmentData.isSubmissionAllowed()) {
            if (!Heuristix.support.isMobilePhone()) {
                if (!this.state.isResponseEditorEmpty) {
                    var questionResponseDefinition = this.refs.answerEditor.getEditorContentDefinition();
                    this.state.assignmentData.setAssignmentQuestionResponseValue(this.state.questionIndex, JSON.stringify(questionResponseDefinition));
                } else {
                    this.state.assignmentData.setAssignmentQuestionResponseValue(this.state.questionIndex, "");
                }
            } else {
                var learnerResponseRawObject = Draft.convertToRaw(Draft.ContentState.createFromText(this.state.learnerResponseText));
                this.state.assignmentData.setAssignmentQuestionResponseValue(this.state.questionIndex, JSON.stringify(learnerResponseRawObject));
            }
        }
    },

    changeViewState:function(tabIndex,viewState){
        this.setState({
            tabViewState:viewState
        });
    },

    tabViewState: {
        QUESTION_VIEW : 1,
        CARD_VIEW : 2
    },

    participantStatus:{
        NOTSTARTED : 0,
        INPROGRESS: 1,
        SUBMITTED: 2,
        SUBMITTED_AND_GRADED_BY_MANAGER:7
    }

});
