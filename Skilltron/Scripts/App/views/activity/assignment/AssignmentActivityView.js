Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");
SkilltronUI.view.assignment.AssignmentActivityView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        assignmentId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool,
        onDone: React.PropTypes.func,
        forceActivityTracking: React.PropTypes.bool,
        activityTitle: React.PropTypes.string,
        isPersonalized: React.PropTypes.bool,
        moduleAuthorUserId: React.PropTypes.number,
        subjectId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        moduleStatus: React.PropTypes.number,
        moduleType: React.PropTypes.number,
        activity: React.PropTypes.object,
        isEditable: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            forceActivityTracking: false,
            activityTitle: "",
            isEditable: true,
            moduleType: null
        };
    },

    getInitialState: function () {
        return {
            assignmentData: null,
            isQuestionEmpty: true, // state varible for maintaining flag whether editor has text or not
            viewState: this.props.defaultToAnalyticsMode ? 2 : 1, // 1 assignment activity view and 2 review submissions and 3 for Assignment Configure tab and 4 for Analytics
            // assignment settings
            userCategoryViewState: null,
            questionAttachments: [],
            responseAttachments: [],
            managerTypes: [],
            selectedAttachmentNumber: 0,
            selectedAttachmentContext: Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_QUESTION,
            isSaveOperationDone: false,
            questionIndex: 0,
            deleteConfirmationVisible: false,
            showQuestionRubrics: false,
            isNew: this.props.isNew,
            isSaved: !this.props.isNew,
            isFullScreen: false,
            showSettings: false,
            showAnalytics: false,
            showReviewSubmissions: false,
            isMaxPointEmpty: true,
            isCurrentEditorEmpty: true,
            showAnalyticsByDefault : true
        };
    },
    componentWillReceiveProps: function (nextProps) {
        if (nextProps.defaultToAnalyticsMode && this.state.showAnalyticsByDefault) {
            var isReviewMode = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW);
            localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW);
            if(isReviewMode === "true"){
                this.setState({
                    viewState: 2,
                    showReviewSubmissions: true,
                    showAnalytics: false,
                    showAnalyticsByDefault : false
                })
            } 
            else {
                this.setState({
                    showAnalytics: this.state.showAnalyticsByDefault
                })
            }
        }
    },
    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    },

    componentDidMount: function () {
        // Event to handle close button in Creation
        Skilltron.app.AppHelper.bind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.bind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.bind("corporateflow:activityAnalyticsClicked", this.openAnalytics);
        Skilltron.app.AppHelper.bind("corporateflow:assignmentReviewSubmissionsClicked", this.openReviewSubmission);
        var me = this;
        var getAssignmentDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAssignmentDetails/{0}"
                .format(this.props.assignmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var assignmentsDetails = JSON.parse(responseText);
                var assignmentData = new Skilltron.model.assignment.AssignmentActivity(assignmentsDetails);
                if (assignmentsDetails == null) {
                    assignmentData.setEmptyQuestion();
                }
                assignmentData.setPersonalizedValue(me.props.isPersonalized);
                assignmentData.setModuleAuthorUserId(me.props.moduleAuthorUserId);
                assignmentData.setAssignmentEvaluators(assignmentsDetails.evaluators);

                var isDraft = assignmentData.isDraft() &&
                    me.props.user.canEditActivity({isPersonalized: assignmentData.isAssignmentPersonalised()}, this.props?.moduleType);
                if (isDraft && !assignmentData.isAllowedGradingValueDefined()) {
                    var isK12User = me.props.user.isK12Segment();
                    assignmentData.setIsGradingAllowed(isK12User);
                    if (isK12User) {
                        assignmentData.setGradeMaxValues();
                    }
                }
                var isDefaultToAnalytics = false;
                if (!isDraft && assignmentData.isGradingAllowed() && me.props.defaultToAnalyticsMode) {
                    isDefaultToAnalytics = true;
                }

                Skilltron.app.AppHelper.fire("corporateflow:updateActivityDetails", assignmentData);

                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    assignmentData: assignmentData,
                    userCategoryViewState: isDefaultToAnalytics ? 3 : null,
                    initialAssignmentData: new Skilltron.model.assignment.AssignmentActivity(assignmentsDetails)
                },me.getManagerTypes);
            }
        });
        getAssignmentDetails.submitRequest();
        Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    },

    getManagerTypes: function(){
        var me=this;
        var getManagerDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getManagerTypeDefinitions"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function(data){
                var managerDetails = JSON.parse(data);
                managerDetails = managerDetails?.map(({managerTypeId, managerTypeName}) => ({value: managerTypeId , label: managerTypeName}));
                me.setState({
                    managerTypes : managerDetails
                });
            }
        });
        getManagerDetails.submitRequest();
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView iconCls="icon-assignment"
                                            displayMsg={S.getLocaleText("assignmentView.fetchingMessage")}/>);
    },

    showEmptyData: function () {
        return (
            <div>{S.getLocaleText("assignmentView.emptyMessage")}</div>
        );
    },

    showData: function () {
        if (!this.state.isNew) {
            return <div className="assignment-activity-container-v2 full-height">
                {this.displayAssignment()}
                {this.displayDeleteConfirmation()}
                {this.renderSettingsView()}
                {this.renderReviewSubmissionsView()}
                {this.renderAnalyticsView()}
                {this.checkAndRenderDeleteConfirmation()}
            </div>
        } else {
            return <div className="assignment-activity-container-v2 full-height">
                <div className={"assignment-type-selector-ctr"}>
                    <div className={"assignment-type-selector"}>
                        <div className={"header"}>
                            {S.getLocaleText("assignmentView.assignmentTypeSelectorMsg")}
                        </div>
                        <SkilltronUI.util.RadioGroup key={1}
                                                     options={this.getAssignmentTypes()}
                                                     onChange={this.setIsGradedAssignment}
                                                     ctrCls={"publish-preference"}
                                                     value={this.state.assignmentData.isGradingAllowed()}/>
                    </div>
                    <div className={"btn-ctr"}>
                        <AppButton buttonLabel={S.getLocaleText("common.proceed")}
                                   clickHandler={this.goToAssignmentDefinition}/>
                    </div>
                </div>
            </div>
        }
    },

    checkAndRenderDeleteConfirmation: function () {
        var deleteConfirmation = "";
        if (this.state.showDeleteConfirmation) {
            var contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(function (language) {
                return language.lang === this.props.activity.contentLanguage;
            }, this);
            var deleteConfirmationMessage = contentLanguage && this.props.user.isMultiContentLanguageEnabled() ? S.getLocaleText("interactiveActivityView.deleteinteractive").format(contentLanguage.display) : S.getLocaleText("interactiveActivityView.deleteinteractiveactivity");
            deleteConfirmation = (
                <SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert onSubmit={this.deleteAssignment}
                                                                     messageText={deleteConfirmationMessage}
                                                                     onCancel={this.cancelDelete}
                                                                     noButtonText={S.getLocaleText("common.cancelButton")}
                                                                     yesButtonText={S.getLocaleText("common.okayButton")}
                    />
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return deleteConfirmation;
    },


    showDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: true
        });
    },

    cancelDelete: function () {
        this.setState({
            showDeleteConfirmation: false
        });
    },

    deleteAssignment: function () {
        var me = this;
        this.setState({
            showDeleteConfirmation: true
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivityDelete", me);
        });
    },

    renderSettingsView: function () {
        if (this.state.showSettings) {
            return <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay analytics-overlay quiz-overlay {0}".format(this.state.isFullScreen ? "fullscreen-overlay" : "")}>
                <div className={"overlay-container"}>
                    <div className={"overlay-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("common.settings")}
                        </div>
                        <div className={"btn-container"}>
                            <AppButton
                                buttonCls={"toggle-fullscreen-btn"}
                                buttonIconCls={this.state.isFullScreen ? "icon-exit-fullscreen-transparent" : "icon-fullscreen-transparent"}
                                clickHandler={this.toggleFullScreen}/>
                        </div>
                    </div>
                    <div className={"overlay-body"}>
                        <div className="assignment-view-v2 col-xs-offset-1 col-xs-11 ">
                            <SkilltronUI.view.assignment.AssignmentSettingsView
                                assignmentData={this.state.assignmentData}
                                moduleId={this.props.moduleId}
                                moduleStatus={this.props.moduleStatus}
                                moduleType={this.props.moduleType}
                                user={this.props.user}
                                assignmentId={this.props.assignmentId}
                                skillId={this.props.subjectId}
                                onSave={this.saveAssignmentSetting}
                                onCancel={this.hideSettings}
                                onChangeAssignment={this.updateAssignmentData}
                                defaultAssignmentData={this.state.initialAssignmentData}
                                managerTypes={this.state.managerTypes}
                                isEditable={this.props.isEditable}/>
                        </div>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return "";
    },

    renderReviewSubmissionsView: function () {
        if (this.state.showReviewSubmissions) {
            return <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay analytics-overlay quiz-overlay {0}".format(this.state.isFullScreen ? "fullscreen-overlay" : "")}>
                <div className={"overlay-container"}>
                    <div className={"overlay-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("assignmentView.reviewSubmissionTab")}
                        </div>
                        <div className={"btn-container"}>
                            <AppButton
                                buttonCls={"toggle-fullscreen-btn"}
                                buttonIconCls={this.state.isFullScreen ? "icon-exit-fullscreen-transparent" : "icon-fullscreen-transparent"}
                                clickHandler={this.toggleFullScreen}/>
                            <AppButton
                                buttonCls={"close-btn"}
                                buttonIconCls={"corp-close-icon"}
                                isNewIcon={true}
                                clickHandler={this.hideReviewSubmissions}/>
                        </div>
                    </div>
                    <div className={"overlay-body"}>
                        <SkilltronUI.view.assignment.AssignmentGradeUserListing
                            assignmentData={this.state.assignmentData}
                            userCategoryViewState={this.state.userCategoryViewState}
                            assignmentId={this.props.assignmentId}
                            ctrCls={this.props.ctrCls}
                            activityTitle={this.props.activityTitle}
                            user={this.props.user}
                            isLearner={this.props.isLearner}
                            displayAssignmentForUser={this.displayAssignmentForUser}
                            removeAnalyticsView={this.removeAnalyticsView}
                            onAttachmentSelection={this.props.onAttachmentSelection}
                            onAttachmentCancel={this.props.onAttachmentCancel}
                            onDone={this.onDone}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return "";
    },
    renderAnalyticsView: function () {
        const isGradedAssessment = this.state.assignmentData.isGradingAllowed();
        if (this.state.showAnalytics && isGradedAssessment) {
            return <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay analytics-overlay quiz-overlay {0}".format(this.state.isFullScreen ? "fullscreen-overlay" : "")}>
                <div className={"overlay-container"}>
                    <div className={"overlay-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("common.analytics")}
                        </div>
                        <div className={"btn-container"}>
                            <AppButton
                                buttonCls={"toggle-fullscreen-btn"}
                                buttonIconCls={this.state.isFullScreen ? "icon-exit-fullscreen-transparent" : "icon-fullscreen-transparent"}
                                clickHandler={this.toggleFullScreen}/>
                            <AppButton
                                buttonCls={"close-btn"}
                                buttonIconCls={"corp-close-icon"}
                                isNewIcon={true}
                                clickHandler={this.hideAnalytics}/>
                        </div>
                    </div>
                    <div className={"overlay-body"}>
                        <SkilltronUI.view.assignment.AssignmentAnalyticsView key={1}
                                                                             assignmentData={this.state.assignmentData}
                                                                             assignmentId={this.props.assignmentId}
                                                                             activityTitle={this.props.activityTitle}
                                                                             ctrCls={this.props.ctrCls}
                                                                             user={this.props.user}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return "";
    },

    setIsGradedAssignment: function (option) {
        var assignmentData = this.state.assignmentData;

        if (!option.value) {
            assignmentData.removeGradeValues();
        } else {
            assignmentData.setGradeMaxValues();
        }
        assignmentData.setIsGradingAllowed(option.value);
        Skilltron.app.AppHelper.fire("corporateflow:updateActivityDetails", assignmentData);
        this.setState({
            assignmentData: assignmentData
        })
    },

    getAssignmentTypes: function () {
        return [
            {
                value: true,
                label: S.getLocaleText("assignmentView.gradedAssignment")
            },
            {
                value: false,
                label: S.getLocaleText("assignmentView.notGradedAssignment")
            }
        ];

    },

    goToAssignmentDefinition: function () {
        this.setState({
            isNew: false
        })
    },

    onTabSelection: function (tabIndex, viewState) {
        if (this.refs.questionEditor) {
            // this.refs.questionEditor will be valid only if previous tab contains QuestionEditor
            var assignmentQuestionObject = this.refs.questionEditor.getEditorContentDefinition();
            // updating question value on Tab change value persist
            this.state.assignmentData.setAssignmentQuestionValue(this.state.questionIndex, JSON.stringify(assignmentQuestionObject));
        }
        this.setState({viewState: viewState});
    },

    removeAnalyticsView: function () {
        this.setState({viewState: 1});
    },

    displayAssignment: function () {
        var attachmentView = "";
        var assignmentViewCls = "";
        if (this.state.selectedAttachmentNumber > 0) {
            assignmentViewCls += " attachments-included col-xs-12 ";
            attachmentView = this.renderAttachmentView();
        } else {
            assignmentViewCls += " col-lg-offset-1 col-lg-10 ";
        }
        if (Heuristix.support.isMobilePhone()) {
            assignmentViewCls += " is-mobile ";
        }
        return (
            <div className={"assignment-view-v2 " + assignmentViewCls + this.props.ctrCls}>
                {this.getQuestion()}
                {attachmentView}
            </div>);
    },
    canRenderWarningIcon: function(index)
    {
        var questionObject = this.state.assignmentData.getEditorInstanceOfQuestionObject(index);
        var questionText =JSON.parse(questionObject)?.blocks[0]?.text;
        var isQuestionTextEmpty= questionText?.trim() === ""|| questionText === undefined;
        var questionMaxpoint = this.state.assignmentData.getMaxPointsForQuestion(index);
        var isQuestionMaxpointEmpty=typeof(questionMaxpoint)==='string'?questionMaxpoint?.trim()==="": questionMaxpoint===0;
        var isMaxPointEmpty=(this.state.isMaxPointEmpty && isQuestionMaxpointEmpty) || questionMaxpoint==null;
        var isCurrentQuestion= (index=== this.state.questionIndex);
        if(!this.state.assignmentData.isGradingAllowed())
        {
            return (isCurrentQuestion)? this.state.isQuestionEmpty || this.state.isCurrentEditorEmpty : isQuestionTextEmpty
        }
        else{
            return(isCurrentQuestion ?(isMaxPointEmpty || questionMaxpoint==="" || this.state.isCurrentEditorEmpty): isQuestionTextEmpty || isMaxPointEmpty)
        }
    },

    getQuestionNavigator: function () {
        var questionsLength = this.state.assignmentData.getTotalNumbersOfQuestion();
        var questionThumbnails = [];
        var me = this;
        var isDraft = this.state.assignmentData.isDraft() &&
            this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType) && this.props.isEditable;

        if (questionsLength === 1 && !isDraft) {
            return "";
        }
        for (var i = 0; i < questionsLength; i++) {
            var questionId = this.state.assignmentData.getQuestionId(i), mandatoryIcon = "";
            if(this.canRenderWarningIcon(i))
            {
                mandatoryIcon = (<AppIcon iconCls="icon-alert" ctrCls="required-field-icon validity-indicator"/>);
            }
            var cls = "question-thumbnail {0}".format((i === me.state.questionIndex) ? "current-question" : "");
            questionThumbnails.push(
                <div key={questionId} className={cls} data-questionnumber={i}
                     onClick={me.switchQuestion}>{i + 1}{mandatoryIcon}</div>
            )
        }
        if (isDraft) {
            questionThumbnails.push(
                <div key="add" className="question-thumbnail" onClick={me.createNewQuestion}
                     disabled={!me.canAddQuestion()}>+</div>
            );
        }
        return (
            <div className="question-navigator">
                <div className="question-scroller">
                    {questionThumbnails}
                </div>
            </div>
        );
    },

    switchQuestion: function (e) {
        var questionNumber = parseInt(e.currentTarget.getAttribute("data-questionnumber"));
        this.updateCurrentQuestionDefinition();
        if (this.state.selectedAttachmentNumber > 0) {
            this.closeAttachment();
        }
        this.setState({
            questionIndex: questionNumber
        });
    },

    canAddQuestion: function () {
        return this.state.questionIndex == 0;
    },

    getQuestion: function () {
        var assignmentFormCls = "col-xs-12", mandantoryIcon = "", buttonContainer = "";
        var questionsLength = this.state.assignmentData.getTotalNumbersOfQuestion();
        var canEditActivity = this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType);
        var isDraft = this.state.assignmentData.isDraft() && canEditActivity && this.props.isEditable;
        if (this.state.selectedAttachmentNumber > 0) {
            assignmentFormCls = "col-xs-6";
        }
        var nextPreviousQuestionCls = (questionsLength === 1) ? "hide" : "hidden-xs";
        var deleteBtn = "";
        if (isDraft && !this.state.isSaveOperationDone) {
            mandantoryIcon = (<AppIcon iconCls="icon-required-field" ctrCls="required-field-icon"/>);
            var saveAllowed = this.canSave() && (!this.state.assignmentData.isGradingAllowed() || this.state.assignmentData.getTotalMaxPoints() > 0);
            // if(this.props.user.isMultiContentLanguageEnabled()) {
            //     deleteBtn = <AppButton buttonLabel="common.delete"
            //                            buttonIconCls="icon-reupload"
            //                            buttonCls="secondary-button reupload-activity-button hidden-xs hidden-sm shidden-md secondary-button"
            //                            clickHandler={this.showDeleteConfirmation}/>
            // }


            buttonContainer = (
                <div className="button-container">
                    <AppButton buttonLabel={S.getLocaleText("common.previousButton")}
                               clickHandler={this.moveUserToPreviousQuestion}
                               disabled={(this.state.questionIndex === 0)}
                               buttonCls={nextPreviousQuestionCls}
                               buttonIconCls="icon-previous"/>
                    {deleteBtn}
                    <AppButton buttonLabel="common.saveButton" clickHandler={() => this.saveQuestionDefinition()}
                               buttonCls="action"
                               buttonIconCls="icon-save" disabled={!saveAllowed}/>
                    <AppButton buttonLabel={S.getLocaleText("common.nextButton")}
                               clickHandler={this.moveUserToNextQuestion}
                               disabled={(this.state.questionIndex + 1 === questionsLength)}
                               buttonCls={nextPreviousQuestionCls}
                               buttonIconCls="icon-next"/>
                </div>);
        } else {
            buttonContainer = (
                <div className="button-container">
                    <AppButton buttonLabel={S.getLocaleText("common.previousButton")}
                               clickHandler={this.moveUserToPreviousQuestion}
                               disabled={(this.state.questionIndex === 0)}
                               buttonCls={nextPreviousQuestionCls}
                               buttonIconCls="icon-previous"/>
                    <AppButton buttonLabel={S.getLocaleText("common.nextButton")}
                               clickHandler={this.moveUserToNextQuestion}
                               disabled={(this.state.questionIndex + 1 === questionsLength)}
                               buttonCls={nextPreviousQuestionCls}
                               buttonIconCls="icon-next"/>
                </div>);
        }

        if (questionsLength === 1 && !isDraft) {
            buttonContainer = "";
        }
        var questionId = this.state.assignmentData.getQuestionId(this.state.questionIndex);
        var maxPointsCheckbox = "", qustionContainerCls = "question-response-container";
        if (this.state.assignmentData.isGradingAllowed()) {
            var maxPointValue = this.state.assignmentData.getMaxPointsForQuestion(this.state.questionIndex);
            var isRubricsGrading = this.state.assignmentData.getIsRubricsGrading(this.state.questionIndex);
            maxPointsCheckbox = (
                (isDraft) ?
                    <div className="checkbox-container maxpoint-container data-input-form">
                        <SkilltronUI.util.ActionInput
                            ctrCls="grading-input allowed-marks-input"
                            allowDecimal={true}
                            key={"{0}-{1}".format(questionId, maxPointValue)}
                            placeholder={S.getLocaleText("assignmentView.assignmentSettings.maxPointsText")}
                            value={maxPointValue}
                            readonly={!isDraft || isRubricsGrading}
                            onBlur={this.updateData}
                            onChange={this.setMaxPoints}
                            autoFocus={true}
                            onFocus={this.onFocus}
                        />
                        <div className="points-ctr">
                            {mandantoryIcon}
                            {S.getLocaleText("assignmentView.pointsLabel")}
                        </div>
                        <div className={"rubrics-btn-ctr"}>
                            <SkilltronUI.util.Checkbox cls="enabled-status"
                                                       checked={isRubricsGrading}
                                                       onCheckboxChange={this.setIsRubricsGrading} data={"-1"}/>
                            <div className="section-text">
                                {S.getLocaleText("assignmentView.allowRubrics")}
                            </div>
                            <SkilltronUI.view.assignment.AssignmentRubricsView key={this.state.questionIndex}
                                                                               assignmentData={this.state.assignmentData}
                                                                               questionIndex={this.state.questionIndex}
                                                                               isLearnerView={false}
                                                                               user={this.props.user}
                                                                               isButtonDisabled={!isRubricsGrading}
                                                                               onRubricsUpdate={this.updateRubricsData}
                            />
                        </div>
                    </div>
                    :
                    <div className="checkbox-container maxpoint-container question-meta-label">
                        ({"{0} {1}".format(maxPointValue, S.getLocaleText("assignmentView.pointsLabel"))})
                    </div>
            );
        } else {
            qustionContainerCls += " flex";
        }

        var respAttachmentMandatoryDisplay = "";
        if (this.state.assignmentData.isAttachmentAllowed()||this.state.assignmentData.isYoutubeAllowed()||this.state.assignmentData.isWebcamAllowed()) {
            var isResponseAttachmentMandatory = this.state.assignmentData.getResponseAttachmentMandateValue(this.state.questionIndex);
            if (isDraft) {
                respAttachmentMandatoryDisplay =
                    <div className={"settings-container"}>
                        <SkilltronUI.util.Checkbox
                            cls="download-setting-checkbox"
                            checked={isResponseAttachmentMandatory}
                            onCheckboxChange={this.updateMandatoryState}/>
                        <div className="settings-text">{S.getLocaleText("assignmentView.mandateAttachmentLabel")}</div>
                    </div>;
            } else if (isResponseAttachmentMandatory) {
                respAttachmentMandatoryDisplay =
                    <div
                        className={"mandatory-msg question-meta-label"}>({S.getLocaleText("assignmentView.mandatoryAttachmentMsg")})</div>;
            }
        }

        return (
            <div className={assignmentFormCls + " assignment-form"}>
                {this.getQuestionNavigator()}
                <div className="question-text-container">
                    <div className="question-text">
                        {"{0} {1} ".format(S.getLocaleText("assignmentView.questionText"), this.state.questionIndex + 1)}
                        {mandantoryIcon}
                    </div>
                    {!isDraft ? "" :
                        <AppButton buttonLabel={S.getLocaleText("assignmentView.deleteQuestionLabel")}
                                   clickHandler={this.enableDeleteConfirmation}
                                   buttonCls="assignment-question-delete-btn cta-button"
                                   disabled={questionsLength === 1}
                                   buttonIconCls="icon-trash"/>
                    }
                    {respAttachmentMandatoryDisplay}
                    {maxPointsCheckbox}
                </div>
                <Scrollbars>
                    <div className={qustionContainerCls}>
                        <SkilltronUI.util.RichTextEditor
                            key={questionId}
                            rawDataForEditor={this.state.assignmentData.getEditorInstanceOfQuestionObject(this.state.questionIndex)}
                            ref="questionEditor"
                            placeholderText={S.getLocaleText("assignmentView.typeQuestionInstructionPlaceholder")}
                            onEditorUpdate={this.updateEditorContent}
                            isCurrentEditorContentEmpty={this.isCurrentEditorContentEmpty}
                            disabled={!isDraft}/>
                        {this.checkAndShowQuestionAttachments()}
                        {this.checkAndShowAssignmentAttachments()}
                    </div>
                </Scrollbars>
                {buttonContainer}
            </div>
        );
    },
    onFocus:function(e) {
        var val = e.target.value;
        e.target.value = '';
        e.target.value = val;
    },
    updateRubricsData: function (assignmentData) {
        this.setState({
            assignmentData: assignmentData
        })
    },

    setIsRubricsGrading: function (state) {
        this.state.assignmentData.setIsRubricsGrading(this.state.questionIndex, !state);
        this.state.assignmentData.setMaxPoints(this.state.questionIndex, null);
        this.setState({});
    },

    updateMandatoryState: function (state) {
        this.state.assignmentData.setResponseAttachmentMandatoryValue(this.state.questionIndex, !state);
        this.setState({});
    },

    setMaxPoints: function (newAllowedMaxpoint) {
       this.setState({isMaxPointEmpty: newAllowedMaxpoint.trim().length==0})
       this.state.assignmentData.setMaxPoints(this.state.questionIndex, newAllowedMaxpoint);
    },

    updateData: function () {
        this.setState({});
    },

    canSave: function () {
        var editorResponseCollection = [], totalNoOfQuestions = this.state.assignmentData.getTotalNumbersOfQuestion();
        var isCurrentResponseEmpty = this.state.isCurrentEditorEmpty;
        for (var i = 0; i < totalNoOfQuestions; i++) {
            if (this.state.questionIndex === i) {
                editorResponseCollection.push(!isCurrentResponseEmpty);
            } else {
                var questionObject = this.state.assignmentData.getEditorInstanceOfQuestionObject(i);
                var questionText =JSON.parse(questionObject)?.blocks[0]?.text;
                editorResponseCollection.push(questionText?.trim() !=="");
            }
        }
        var isNegativePresent = editorResponseCollection.findIndex(function (item) {
            return !item
        });

        var allGradesAreNonEmpty = true;
        if (this.state.assignmentData.isGradingAllowed()) {
            var gradeCollection = this.state.assignmentData.getGradeArray();
            var totalQuestions = this.state.assignmentData.getTotalNumbersOfQuestion();
            if (gradeCollection.length < totalQuestions) {
                allGradesAreNonEmpty = false;
            } else {
                gradeCollection.forEach(function (gradeItem) {
                    allGradesAreNonEmpty = allGradesAreNonEmpty && (gradeItem.maxPoint !== "") && (gradeItem.maxPoint !== null) && (gradeItem.maxPoint !== '0');
                });
            }
        }
        return (isNegativePresent === -1 && allGradesAreNonEmpty);
    },

    renderAttachmentView: function () {
        var contextId, attachmentInfo;
        if (this.state.selectedAttachmentContext === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_QUESTION) {
            var currentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
            attachmentInfo = currentQuestion.questionAttachments[this.state.selectedAttachmentNumber - 1];
            contextId = currentQuestion.questionId;
        }
        else {
            contextId = this.props.assignmentId;
            attachmentInfo = this.state.assignmentData.assignmentAttachments[this.state.selectedAttachmentNumber - 1];
        }
        //var mediaAttachmentCls = (attachmentInfo.attachmentType === Skilltron.model.FileAttachment.AttachmentTypes.AUDIO) ? "media-record" : "";
        var contentVaultConfig = Skilltron.app.SimpleFileHelper.getContentVaultConfig(this.props.user, 1, this.props.subjectId);
        var attachmentViewCls = "";
        if (Heuristix.support.isMobilePhone()) {
            attachmentViewCls = "col-xs-12";
        } else {
            attachmentViewCls = "col-xs-6";
        }
        return (<div
            className={"{0} assignment-attachment attachment-panel position-relative ".format(attachmentViewCls)}>
            <SkilltronUI.view.attachment.AttachmentView key={attachmentInfo.attachmentId}
                                                        user={this.props.user}
                                                        isPublished={false}
                                                        contextId={contextId}
                                                        attachmentType={this.state.attachmentType}
                                                        contextType={this.state.selectedAttachmentContext}
                                                        mediaType={this.state.mediaType}
                                                        attachmentData={attachmentInfo}
                                                        onAttachmentEmbed={this.updateAttachmentData}
                                                        selectedAttachmentNumber={this.state.selectedAttachmentNumber}
                                                        contentVaultConfig={contentVaultConfig}
                                                        onRemoveAttachment={this.deleteFileAttachment}
                                                        allowContentVaultUpload={this.props.user.isK12Segment()}
                                                        onCancel={this.closeAttachment}/>
            <AppButton buttonCls="attachment-close-btn" buttonIconCls="icon-close-delete"
                       clickHandler={this.closeAttachment}/>
        </div>);
    },

    checkAndShowQuestionAttachments: function () {
        var attachmentsDisplay = "";
        var isDraft = this.state.assignmentData.isDraft() &&
            this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType) && this.props.isEditable; 
        var currentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];

        if (isDraft || currentQuestion.questionAttachments.length > 0) {
            var showSettings = this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType);
            var isQuestionAttachment = this.state.selectedAttachmentContext === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_QUESTION;
            var attachmentItems = [];
            currentQuestion.questionAttachments.forEach(function (attachment, index) {
                attachmentItems.push(
                    <SkilltronUI.view.attachment.AttachmentItemDisplay key={attachment.attachmentId}
                                                                       onAttachmentSelection={this.openAttachment}
                                                                       isSelected={(this.state.selectedAttachmentNumber === index + 1) && isQuestionAttachment}
                                                                       attachmentData={attachment}
                                                                       contextId={currentQuestion.questionId}
                                                                       onDownloadStateUpdate={this.updateDownloadableState}
                                                                       showDownloadSettings={showSettings}
                                                                       user={this.props.user}
                                                                       notDeletable={!isDraft}
                                                                       onRemoveAttachment={this.deleteFileAttachment}/>);
            }, this);
            attachmentsDisplay = (
                <div className="attachments-container">
                    <div className="setting-heading">
                        {S.getLocaleText("assignmentView.settingsHeading")}
                        {!isDraft ? "" :
                            <AppButton buttonIconCls="icon-attachment" buttonLabel="assignmentView.addAttachment"
                                       buttonCls="add-attachment-btn cta-button"
                                       buttonData={Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_QUESTION}
                                       clickHandler={this.showFileSelection}/>
                        }
                    </div>
                    {attachmentItems.length === 0 ? "" :
                        <ul className="file-attachments-list">
                            {attachmentItems}
                        </ul>
                    }
                </div>
            );
        }

        return attachmentsDisplay;
    },

    checkAndShowAssignmentAttachments: function () {
        var commonAttachmentsDisplay = "";
        var assignmentAttachments = this.state.assignmentData.assignmentAttachments;
        var isDraft = this.state.assignmentData.isDraft() &&
            this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType) && this.props.isEditable;
        if (isDraft || assignmentAttachments.length > 0) {
            var attachmentItems = [];
            var showSettings = this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType);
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
                        {!isDraft ? "" :
                            <AppButton buttonIconCls="icon-attachment" buttonLabel="assignmentView.addAttachment"
                                       buttonCls="add-attachment-btn cta-button"
                                       buttonData={Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_ATTACHMENT}
                                       clickHandler={this.showFileSelection}/>
                        }
                    </div>
                    {attachmentItems.length === 0 ? "" :
                        <ul className="file-attachments-list">
                            {attachmentItems}
                        </ul>
                    }
                </div>);
        }

        return commonAttachmentsDisplay;
    },

    getCurrentAttachmentsBasedOnContext: function (context) {
        var assignmentData = this.state.assignmentData;
        var currAttachments = [];
        if (context === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_QUESTION) {
            var currentQuestion = assignmentData.assignmentQuestions[this.state.questionIndex];
            currAttachments = currentQuestion.questionAttachments;
        }
        else {
            currAttachments = this.state.assignmentData.assignmentAttachments;
        }
        return currAttachments;
    },

    updateDownloadableState: function (questionId, attachment) {
        var assignmentData = this.state.assignmentData;
        var currentQuestion = assignmentData.assignmentQuestions.find(function (question) {
            return question.questionId === questionId;
        });
        var currAttachments = currentQuestion.questionAttachments;
        var attachmentToUpdate = currAttachments.find(function (attachmentItem) {
            return attachmentItem.attachmentId === attachment.attachmentId;
        });
        attachmentToUpdate.isDownloadable = attachment.isDownloadable;
        this.setState({
            assignmentData: assignmentData
        });
    },

    deleteFileAttachment: function (attachmentId, isNew, attachment) {

        var removeAttachmentFromListing = function () {
            var assignmentData = this.state.assignmentData;
            var currentQuestion = assignmentData.assignmentQuestions[this.state.questionIndex];
            var currAttachments = this.getCurrentAttachmentsBasedOnContext(attachment.attachmentContextType);
            if (currAttachments.length > 0) {
                var indexOfItemToRemove = currAttachments.findIndex(function (a) {
                    return a.attachmentId === attachmentId;
                });
                var removedItem = currAttachments.findAndRemove(function (a) {
                    return a.attachmentId === attachmentId;
                });
                if (removedItem) {
                    if (attachment.attachmentContextType === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_QUESTION) {
                        currentQuestion.questionAttachments = currAttachments;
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
                    else {
                        assignmentData.assignmentAttachments = currAttachments;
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
            }
        };

        if (isNew) {
            removeAttachmentFromListing.call(this);
            return;
        }

        var me = this;
        var deleteQuestionAttachment = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/deleteFileAttachment/{0}".format(attachmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);

                // Remove the deleted attachment from the UI listing
                removeAttachmentFromListing.call(me);
            }
        });
        deleteQuestionAttachment.submitRequest();
    },

    openAttachment: function (attachment) {
        var currAttachments = this.getCurrentAttachmentsBasedOnContext(attachment.attachmentContextType);
        var indexOfItemToOpen = currAttachments.findIndex(function (a) {
            return a.attachmentId === attachment.attachmentId;
        });

        if (indexOfItemToOpen >= 0) {
            this.setState({
                selectedAttachmentNumber: indexOfItemToOpen + 1,
                selectedAttachmentContext: attachment.attachmentContextType
            }, this.props.onAttachmentSelection);
        }
    },

    updateAttachmentData: function (attachmentId, updatedAttachment) {
        var assignmentData = this.state.assignmentData;
        var isAssignmentAttachment = (updatedAttachment.attachmentContextType === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_ATTACHMENT);
        var currentQuestion = assignmentData.assignmentQuestions[this.state.questionIndex];
        var currAttachments = this.getCurrentAttachmentsBasedOnContext(updatedAttachment.attachmentContextType);
        if (currAttachments.length > 0) {
            var indexOfItemToReplace = currAttachments.findIndex(function (a) {
                return a.attachmentId === attachmentId;
            });
            if (indexOfItemToReplace === -1) {
                currAttachments.push(new Skilltron.model.FileAttachment(updatedAttachment));
            } else {
                currAttachments[indexOfItemToReplace] = new Skilltron.model.FileAttachment(updatedAttachment);
            }
            if (isAssignmentAttachment) {
                assignmentData.assignmentAttachments = currAttachments;
            }
            else {
                currentQuestion.questionAttachments = currAttachments;
                assignmentData.assignmentQuestions[this.state.questionIndex] = currentQuestion;
            }
            this.setState({
                assignmentData: assignmentData
            });
        }
    },

    closeAttachment: function () {
        this.setState({
            selectedAttachmentNumber: 0
        }, function () {
            if (!Heuristix.support.isMobilePhone()) {
                this.props.onAttachmentCancel();
            }
        });
    },

    updateEditorContent: function (isEmpty) {
        this.setState({isQuestionEmpty: isEmpty});
    },
    isCurrentEditorContentEmpty: function(isEmpty){
        this.setState({isCurrentEditorEmpty: isEmpty})
    },
    showCaptureVideo: function () {
        this.setState({
            attachmentType: Skilltron.model.FileAttachment.AttachmentTypes.VIDEO,
            mediaType: Skilltron.model.FileAttachment.MediaTypes.VIDEO
        }, this.showFileSelectionForNewAttachment);
    },

    showFileSelection: function (e, attachmentContextType) {
        this.setState({
                attachmentType: Skilltron.model.FileAttachment.AttachmentTypes.FILE,
                mediaType: Skilltron.model.FileAttachment.MediaTypes.FILE,
                selectedAttachmentContext: attachmentContextType
            },
            this.showFileSelectionForNewAttachment(attachmentContextType)
        );
    },

    showFileSelectionForNewAttachment: function (attachmentContextType) {
        var currAttachments = [];
        if (attachmentContextType === Skilltron.model.FileProcessing.FileContextTypes.ASSIGNMENT_QUESTION) {
            var currentQuestion = this.state.assignmentData.assignmentQuestions[this.state.questionIndex];
            currAttachments = currentQuestion.questionAttachments;
        }
        else {
            currAttachments = this.state.assignmentData.assignmentAttachments;
        }
        currAttachments.push(new Skilltron.model.FileAttachment({
            attachmentId: new Date().valueOf(),
            attachmentType: this.state.attachmentType,
            attachmentContextType: attachmentContextType,
            mediaType: this.state.mediaType
        }));
        this.setState({
            currAttachments: currAttachments,
            selectedAttachmentNumber: currAttachments.length
        }, this.props.onAttachmentSelection);
    },

    updateAssignmentData: function () {
        this.setState({});
    },

    saveAssignmentSetting: function (updatedAssignmentData) {
        var updatedAssignmentData = updatedAssignmentData;
        const me = this;
        updatedAssignmentData.assignmentQuestions=this.state.assignmentData.assignmentQuestions;
        this.setState({
            assignmentData: updatedAssignmentData,
            showSettings: false
        }, function () {
            me.props.onDone({
                metaInformation: JSON.stringify({approxTimeToComplete: me.state.assignmentData.approxTimeToComplete}),
                activityVolume: me.state.assignmentData.assignmentQuestions.length,
                isActivityValid: me.isAssignmentValid()
            });
            setTimeout(() => {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.hideSettings();
            }, 2000);
        });
    },

    saveQuestionDefinition: function (onAddQuestion = false) {
        var questionDefinition = this.refs.questionEditor.getEditorContentDefinition();
        this.state.assignmentData.setAssignmentQuestionValue(this.state.questionIndex, JSON.stringify(questionDefinition));

        var questionRepresentationCollection = this.state.assignmentData.assignmentQuestions.map(function (question) {
            return {
                questionId: question.questionId,
                questionObject: question.questionRawText,
                questionContextID: this.props.assignmentId
            };
        }, this);

        var assignmentRepresentation = {
            assignmentId: this.props.assignmentId,
            assignmentQuestions: questionRepresentationCollection,
            assignmentMetaData: JSON.stringify({
                approxTimeToComplete: this.state.assignmentData.getApproxTimeToComplete(),
                evaluators: this.state.assignmentData.getAssignmentEvaluators(),
                evaluatorType: this.state.assignmentData.getAssignmentEvaluatorType(),
                passPercentage : this.state.assignmentData.getPassPercentage(),
                isPassNeeded : this.state.assignmentData.getIsPassNeeded(),
                reattemptsAllowed : this.state.assignmentData.getAllowedReattempts(),
                isPassCriteriaEditable : this.state.assignmentData.getIsPassCriteriaEditable(),
                minEvaluatorCount : this.state.assignmentData.getNumberOfRequiredEvaluators()
            }),
            responseSettings: JSON.stringify({
                allowAttachment: this.state.assignmentData.isAttachmentAllowed(),
                allowYoutube: this.state.assignmentData.isYoutubeAllowed(),
                allowWebcam: this.state.assignmentData.isWebcamAllowed()
            }),
            gradingSettings: JSON.stringify({
                allowGrading: this.state.assignmentData.isGradingAllowed(),
                grades: this.state.assignmentData.getGradeDetails()
            }),
            isValid: this.isAssignmentValid() // TODO: Assignment question validation pending
        };

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("assignmentView.saveInProgress")});

        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/saveAssignmentDefinition"),
            parameterString: JSON.stringify(assignmentRepresentation),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                // to-do check and remove isSaveOperationDone variable
                // me.setState({isSaveOperationDone: true});
                if (!onAddQuestion) {
                    me.props.onDone({
                        metaInformation: JSON.stringify({approxTimeToComplete: me.state.assignmentData.approxTimeToComplete}),
                        activityVolume: me.state.assignmentData.assignmentQuestions.length,
                        isActivityValid: me.isAssignmentValid()
                    });
                    me.setState({
                        isSaved: true
                    },()=>{
                        me.updateActivityVolume();
                    })
                } else {
                    me.props.onDone({
                        isActivityValid: false
                    })
                    me.updateActivityVolume();
                }
            }
        });
        saveOperation.submitRequest();
    },

    updateActivityVolume:function(){

        let updateAssignmentVolume = this.props.activity;

        updateAssignmentVolume.volume = this.state.assignmentData.assignmentQuestions.length;
        Skilltron.app.AppHelper.fire("corporateflow:onActivityUpdate", updateAssignmentVolume);
    },

    onDone: function () {
        this.props.onDone({
            metaInformation: JSON.stringify({approxTimeToComplete: this.state.assignmentData.approxTimeToComplete}),
            activityVolume: this.state.isSaved ? this.state.assignmentData.assignmentQuestions.length : 0,
            isActivityValid: this.isAssignmentValid()
        });
    },

    isAssignmentValid: function () {
        var questionObject, isQuestionValid = this.state.assignmentData.assignmentQuestions.length > 0, questionText;
        for (var i = 0; i < this.state.assignmentData.assignmentQuestions.length; i++) {
            questionObject = this.state.assignmentData.getEditorInstanceOfQuestionObject(i);
            if (questionObject == null) {
                isQuestionValid = false;
                break;
            }
            questionText = JSON.parse(questionObject);
            if (questionText.blocks && questionText.blocks[0].text == "") {
                isQuestionValid = false;
                break;
            }

        }
        return this.props.user.isK12Segment() || isQuestionValid;
    },

    createNewQuestion: function () {
        // this.state.assignmentData.setEmptyQuestion();
        // this.setState({
        //     questionIndex:this.state.questionIndex++
        // });
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("assignmentView.addingNewQuestionLabel")});

        var questionDefinition = this.refs.questionEditor.getEditorContentDefinition();
        this.state.assignmentData.setAssignmentQuestionValue(this.state.questionIndex, JSON.stringify(questionDefinition));

        var me = this;
        var questionsLength = this.state.assignmentData.getTotalNumbersOfQuestion();

        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/addNewQuestion/{0}".format(this.props.assignmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var assignmentQuestion = JSON.parse(response);
                me.state.assignmentData.addNewQuestion(assignmentQuestion);
                me.state.assignmentData.insertEmptyMaxValue();
                me.setState({
                    selectedAttachmentNumber: 0,
                    questionIndex: questionsLength //adding new question at last positions
                }, () => {
                    // Set isvalid false for activity when add question to prevent publish without type question
                    me.saveQuestionDefinition(true);
                });
            }
        });
        saveOperation.submitRequest();
    },

    deleteThisQuestion: function () {
        this.removeDeleteConfirmation();
        var me = this;
        var questionId = this.state.assignmentData.getQuestionId(this.state.questionIndex);
        var questionsLength = this.state.assignmentData.getTotalNumbersOfQuestion();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("assignmentView.deletingQuestionLabel")});

        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/deleteQuestion/{0}/{1}".format(this.props.assignmentId, questionId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.state.assignmentData.removeQuestion(questionId, function (noOfQuestions) {
                    var updatedQuestionIndex = (me.state.questionIndex === 0) ? 0 : (me.state.questionIndex === noOfQuestions) ? noOfQuestions - 1 : me.state.questionIndex - 1;
                    me.setState({
                        questionIndex: updatedQuestionIndex
                    },()=>{
                        me.saveQuestionDefinition();
                    });
                });
            }
        });
        saveOperation.submitRequest();
    },

    moveUserToPreviousQuestion: function () {
        if (this.state.questionIndex === 0) {
            return;
        }
        this.updateCurrentQuestionDefinition();
        if (this.state.selectedAttachmentNumber > 0) {
            this.closeAttachment();
        }
        this.setState({
            questionIndex: this.state.questionIndex - 1
        });
    },

    moveUserToNextQuestion: function () {
        if (this.state.questionIndex + 1 < this.state.assignmentData.getTotalNumbersOfQuestion()) {
            this.updateCurrentQuestionDefinition();
            if (this.state.selectedAttachmentNumber > 0) {
                this.closeAttachment();
            }
            this.setState({
                questionIndex: this.state.questionIndex + 1
            });
        }
        return;
    },

    updateCurrentQuestionDefinition: function () {
        var isDraft = this.state.assignmentData.isDraft() &&
            this.props.user.canEditActivity({isPersonalized: this.state.assignmentData.isAssignmentPersonalised()}, this.props?.moduleType) && this.props.isEditable;
        if (isDraft && !this.state.isSaveOperationDone) {
            if (this.state.isQuestionEmpty) {
                this.state.assignmentData.setAssignmentQuestionValue(this.state.questionIndex, null);
            } else {
                var questionDefinition = this.refs.questionEditor.getEditorContentDefinition();
                this.state.assignmentData.setAssignmentQuestionValue(this.state.questionIndex, JSON.stringify(questionDefinition));
            }
        }
    },
    displayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.deleteConfirmationVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay "}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"delete-assignment-question-confirmation"}
                                                                     messageText={"Are you sure you want to remove this question?"}
                                                                     onCancel={this.removeDeleteConfirmation}
                                                                     onSubmit={this.deleteThisQuestion}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    removeDeleteConfirmation: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({deleteConfirmationVisible: false});
    },

    enableDeleteConfirmation: function () {
        this.setState({deleteConfirmationVisible: true});
    },

    openSettings: function () {
        this.setState({
            showSettings: true
        })
    },

    openAnalytics: function () {
        this.setState({
            showAnalytics: true
        })
    },

    openReviewSubmission: function () {
        this.setState({
            showReviewSubmissions: true
        })
    },

    hideSettings: function () {
        this.setState({
            showSettings: false
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivitySettingClose", this);
        });
    },

    hideAnalytics: function () {
        this.setState({
            showAnalytics: false,
            showAnalyticsByDefault:  false
        }, this.onDone)
    },

    hideReviewSubmissions: function () {
        this.setState({
            showReviewSubmissions: false
        }, this.onDone)
    },

    toggleFullScreen: function () {
        var isFullScreen = !this.state.isFullScreen;
        this.setState({
            isFullScreen: isFullScreen
        })
    },

});
