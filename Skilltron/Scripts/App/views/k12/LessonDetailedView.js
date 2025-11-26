Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");


SkilltronUI.view.LessonDetailedView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.UIStateMixin],
    _isMounted: false,
    isUserScrolling: false, // used for trigerring scroll events from batchc header to all topics
    propTypes: {
        topicCollection: React.PropTypes.array,
        onActivitySelection: React.PropTypes.func,
        courseData: React.PropTypes.object,
        lessonObject: React.PropTypes.object,
        isCompactView: React.PropTypes.bool,
        planItemIdToSelect: React.PropTypes.number,
        onAnalyticsDisplayed: React.PropTypes.func,
        onAnalyticsRemoved: React.PropTypes.func,
        lessonNumberPrefix: React.PropTypes.number,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        deliveryModel: React.PropTypes.number,
        onBatchCountReady: React.PropTypes.func,
        activityIdForLaunchingActivity: React.PropTypes.number,
        program: React.PropTypes.object,
        displayLessonLevelActivityLaunchPicker: React.PropTypes.bool,
        onHideLessonLevelDatePicker: React.PropTypes.func,
        isSelectionMode: React.PropTypes.bool, // allows only selection of activity and that too only one activity
        selectedActivityId: React.PropTypes.number,
        filterFunction: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            topicCollection: [],
            isCompactView: false,
            planItemIdToSelect: 0,
            onAnalyticsDisplayed: Utils.emptyFn,
            onAnalyticsRemoved: Utils.emptyFn,
            lessonNumberPrefix: 1,
            onBatchCountReady: Utils.emptyFn,
            displayLessonLevelActivityLaunchPicker: false,
            onHideLessonLevelDatePicker: Utils.emptyFn,
            isSelectionMode: false
        };
    },

    getInitialState: function () {
        var currentLiveSessionId = 0;
        var activeSession = Skilltron.app.LiveSessionsHelper.getActiveSessionForCourse(this.props.courseData.courseId);
        if (activeSession) {
            currentLiveSessionId = activeSession.liveSessionId;
        }

        return {
            topicCollection: [].concat(this.props.topicCollection),
            batchCollection: [],
            viewState: 1, // 1 - topic listing, 2 - Activity selector 3- Activity Level Analytics 4 - Session Analytics 5 - Feedback creation 6 - Feedback answering/Feedback Analytics
            isAddButtonVisible: false,
            topicIdForActivityAddition: 0,
            activityTypeForActivityAddition: null,
            isTopicAdditionShown: false,
            isLessonSharingDialogShown: false,
            batchesForSharing: null,
            analyticsViewState: 0, // 1 - student analytics  2 - teacher analytics
            isInClassActivity: false,
            showBatchSelector: false,
            topicTitle: "",
            topicItemClassTitle: "",
            activityLevelAnalytics: null,//for activity level analytics
            activityTitle: "",
            currentLiveSessionId: currentLiveSessionId, // May be re-assigned when Socket fires liveclass:started event
            sessionAnalyticsRequest: null,
            isDeliveryDataPresent: false,
            desktopScroller: null,
            launchIdentifierObject: null,
            isActivityDatesResetOperation: false,
            availableFromDate: null,
            dueDateForActivityLaunch: null,
            isSchedulingVisible: false,
            schedulingClassStartTime: 0,
            schedulingClassEndTime: 0,
            scheduleDateForLiveClass: this.getDefaultScheduleDateValue(),
            lessonFeedback: {},
            currentBatch: {},
            selectedBatchIds: [],
            selectedBatch: 0
        };
    },

    componentDidMount: function () {
        if (this.props.lessonObject != null) {
            this.getTopicsForLesson(this.props.lessonObject.lessonId);
        }
        var isStudent = Skilltron.model.User.isLearner(this.props.userContext);
        if (isStudent) {
            window.addEventListener("message", this.receiveSurveySubmission, false);
            Skilltron.app.LiveSessionsHelper.bind("liveclass:started", this.checkAndUpdateCurrentLiveClassId);
            Skilltron.app.LiveSessionsHelper.bind("liveclass:ended", this.checkAndRemoveCurrentLiveClassId);
        } else {
            Skilltron.app.AppHelper.bind("appflow:assignmentReopen", this.updateActivityCompletionData);
        }
    },

    receiveSurveySubmission: function (e) {
        if (e.data === "form-submit") {
            var lessonFeedback = this.state.lessonFeedback;
            lessonFeedback.responseMeta = "answered";
            lessonFeedback.respondedOn = moment();
            this.setState({
                lessonFeedback: lessonFeedback
            }, function () {
                this.backToListing();
            });
        }
    },

    componentWillUnmount: function () {
        var isStudent = Skilltron.model.User.isLearner(this.props.userContext);
        if (isStudent) {
            window.removeEventListener("message", this.receiveSurveySubmission, false);
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:started", this.checkAndUpdateCurrentLiveClassId);
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:ended", this.checkAndRemoveCurrentLiveClassId);
        } else {
            Skilltron.app.AppHelper.unbind("appflow:assignmentReopen", this.updateActivityCompletionData);
        }
        if (this.state.desktopScroller) {
            this.state.desktopScroller.destroy();
        }
    },

    // UIStateMixin method implementation
    getScrollState: function () {
        var listElement = this.refs.topiclisting;
        this._isMounted = false;
        if (typeof listElement !== 'undefined')
            Skilltron.app.AppHelper.persistUIState(this.props.uiStateId, {
                x: listElement.scrollLeft,
                y: listElement.scrollTop
            });
    },

    setScrollState: function (scrollState) {
        var listElement = this.refs.topiclisting;
        if (typeof listElement !== 'undefined' && !this._isMounted) {
            listElement.scrollTop = scrollState.y;
            this._isMounted = true;
        }
    },

    showEmptyData: function () {
        var toRender = "";
        if (this.state.isTopicAdditionShown) {
            toRender = (
                <div className="topic-wrapper">
                    {this.addTopicAdditionView()}
                </div>);
        } else {
            toRender = (
                <SkilltronUI.util.EmptyDataView ctrCls="topic-wrapper"
                                                displayMsg={S.getLocaleText("lessonPlanningView.lessonDetails.emptyMessage")}
                                                iconCls="icon-lessons"
                                                displayAddBtn={this.props.user.canCreateLessonsAndPlans()}
                                                onAdd={this.displayAddTopicView}/>);
        }

        return (
            <div className={"col-md-8 col-sm-8 topic-listing " + this.props.ctrCls}>
                <div className="topic-view-header">
                    <AppIcon iconCls="icon-activities"/>
                    <div className="summary-text text-uppercase">
                        {S.getLocaleText("lessonPlanningView.lessonDetails.heading").format(this.props.lessonObject.lessonName)}
                    </div>
                </div>
                {toRender}
            </div>);
    },

    showFetchingMessage: function () {
        // mobile mode and no lesson selected
        if (this.props.lessonObject == null) {
            return <div/>;
        }
        return (<SkilltronUI.util.EmptyDataView ctrCls={"col-md-8 col-sm-8 topic-listing " + this.props.ctrCls}
                                                displayMsg={S.getLocaleText("lessonPlanningView.lessonDetails.fetchInProgress")}
                                                iconCls="icon-lessons"/>);
    },

    showData: function () {
        if (this.props.isCompactView) {
            return this.renderCompactTopicListing();
        }

        var shareButton = "", addNewButton = "";
        var canCreateTopics = this.props.lessonObject.isMasterLesson ?
            this.props.user.canCreateMasterLessonsAndPlans() : this.props.user.canCreateLessonsAndPlans();
        if (canCreateTopics && this.state.analyticsViewState === 0) {
            addNewButton = <AppButton buttonCls="floating-action-button hidden-xs"
                                      buttonIconCls="icon-add2"
                                      clickHandler={this.displayAddTopicView}/>;
        }
        var canShareLesson = canCreateTopics && this.props.user.canShareLessonPlans();
        if (canShareLesson && this.state.analyticsViewState === 0) {
            shareButton = <AppButton buttonCls="floating-action-button hidden-xs share-icon"
                                     buttonIconCls="icon-share"
                                     clickHandler={this.checkAndGetDataForLessonSharing}/>;
        }

        var toRender = "";
        switch (this.state.viewState) {
            case 1:
                toRender = this.renderTopics();
                break;
            case 2:
                var inClassActivityCls = this.state.isInClassActivity ? "in-class" : "";
                toRender = (
                    <div className={"col-md-8 col-sm-8 topic-listing " + this.props.ctrCls}>
                        <SkilltronUI.view.module.ActivityTypeSelector
                            user={this.props.user}
                            userContext={this.props.userContext}
                            ctrCls={"topic-view-activity-selector " + inClassActivityCls}
                            onCancel={this.backToListing}
                            onActivityCloned={this.linkActivityToLessonPlan}
                            onSelect={this.onSelectNewActivity}/>
                    </div>);
                return toRender;
            case 3:
                // render analytics
                toRender = (
                    <div className="col-md-12 col-sm-12 topic-listing lesson-activity-analytics-holder">
                        <SkilltronUI.view.LessonActivityAnalyticsView
                            goToBackState={this.removeActivityLevelAnalytics}
                            activityTitle={this.state.activityTitle}
                            batchName={this.state.batchName}
                            activityId={this.state.activityId}
                            activityType={this.state.activityType}
                            analyticsData={this.state.activityLevelAnalytics}/>
                    </div>
                );
                return toRender;
            case 4:
                return toRender = (
                    <SkilltronUI.view.SessionAnalyticsReportView user={this.props.user}
                                                                 userContext={this.props.userContext}
                                                                 sessionParameters={this.state.sessionAnalyticsRequest}
                                                                 onClose={this.removeClassLevelAnalytics}/>);

            case 5:
                var feedbackName = "Feedback for lesson {0}".format(this.props.lessonObject.lessonName);

                toRender =
                    <SkilltronUI.view.LessonFeedBackManager feedbackTitle={feedbackName}
                                                            user={this.props.user}
                                                            courseId={this.props.courseData.courseId}
                                                            lesson={this.props.lessonObject}
                                                            onSave={this.updateFeedbackDetail}
                                                            isLearner={Skilltron.model.User.isLearner(this.props.userContext)}
                                                            feedBack={this.state.lessonFeedback}
                                                            onCancel={this.backToListing}/>;
                return toRender;
            case 6:
                if (Skilltron.model.User.isLearner(this.props.userContext)) {
                    toRender = this.renderSurveyAnswering();
                }
                else {
                    toRender = this.renderSurveyAnalytics();
                }
                return toRender;
        }

        var lessonSharingDialog = "";
        if (this.state.isLessonSharingDialogShown) {
            if (this.state.batchesForSharing.length > 0) {
                lessonSharingDialog = (
                    <SkilltronUI.view.LessonSharingDialog batches={this.state.batchesForSharing}
                                                          onSave={this.updateLessonPlanSharedBatches}
                                                          onClose={this.backToListing}/>);
            } else {
                lessonSharingDialog = (
                    <SkilltronUI.util.LocalizedOverlay>
                        <div className="module-buttons-container">
                            <div className="heading-text">
                                {S.getLocaleText("lessonPlanningView.lessonDetails.lessonSharing.noBatchesFound")}
                            </div>
                            <AppButton buttonLabel="common.okayButton"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-okay"
                                       clickHandler={this.backToListing}/>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>);
            }
        }

        var analyticsCumTopicHeader = "", lessonTitle = "", feedbackBtn = "";
        if (this.state.analyticsViewState !== 0) {
            analyticsCumTopicHeader = (
                <div className="topic-view-header analytics-header">
                    <div className="analytics-title">
                        <AppIcon iconCls="icon-analytics"/>
                        <div className="summary-text text-uppercase">
                            {S.getLocaleText("lessonPlanningView.lessonDetails.analytics.heading")
                                .format(this.props.courseData.name, moment().format("Do MMM, h:mm A"))}
                        </div>
                    </div>
                    <AppButton buttonIconCls="icon-print" buttonCls="analytics-print visible-lg" buttonLabel="Print"
                               clickHandler={this.showPrintSystemDialog}/>
                    <AppButton buttonIconCls="icon-close-delete" buttonCls="analytics-close"
                               clickHandler={this.removeAnalyticsView}/>
                </div>);
            lessonTitle = (
                <div className="topic-view-header topic-lesson-title">
                    <div className="summary-text text-uppercase lesson-name">{this.props.lessonObject.lessonName}</div>
                    {this.displayTeacherFilter()}
                </div>);
        } else {

            var toolTipTitleValue = this.props.lessonObject.lessonName;
            analyticsCumTopicHeader = (
                <div className="topic-view-header" data-placement="auto-right" title={toolTipTitleValue}>
                    <div className={"col-xs-8 heading-part"}>
                        <AppIcon iconCls="icon-activities" ctrCls="hidden-xs"/>
                        <div className="summary-text text-uppercase">
                            {S.getLocaleText("lessonPlanningView.lessonDetails.heading").format(this.props.lessonObject.lessonName)}
                        </div>
                    </div>
                    {this.renderBatchFilter()}
                </div>);
        }
        if ((this.props.user.canCreateMasterLessonsAndPlans() || this.props.user.canCreateLessonsAndPlans()) && !this.isFeedBackAvailable() && this.props.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU) {
            feedbackBtn = <AppButton buttonCls="analytics-button" buttonIconCls="icon-listen"
                                     buttonLabel={"Add Feedback"}
                                     clickHandler={this.showFeedbackForm}/>
        }
        else if ((this.props.user.canCreateMasterLessonsAndPlans() || this.props.user.canCreateLessonsAndPlans()) && this.isFeedBackAvailable() && this.props.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU) {
            feedbackBtn = <AppButton buttonCls="analytics-button" buttonIconCls="icon-listen"
                                     buttonLabel={"Delete Feedback"}
                                     clickHandler={this.showDeleteSurveyConfirmation}/>
        }
        var analyticsButtons = (this.state.analyticsViewState === 0) ? (
            <div className="button-container hidden-xs">
                {
                    (this.props.user.canViewTeacherAnalytics()) &&
                    <AppButton buttonCls="analytics-button" buttonIconCls="icon-analytics" buttonData={2}
                               buttonLabel={S.getLocaleText("lessonPlanningView.lessonDetails.teacherAnalyticsButton")}
                               clickHandler={this.getAnalyticsForBatch}/>
                }
                {
                    (this.props.user.canViewStudentAnalytics()) &&
                    <AppButton buttonCls="analytics-button" buttonIconCls="icon-analytics" buttonData={1}
                               buttonLabel={S.getLocaleText("lessonPlanningView.lessonDetails.studentAnalyticsButton")}
                               clickHandler={this.getAnalyticsForBatch}/>
                }
                {feedbackBtn}
            </div>) : "";


        var topicHeadingPlanContainerCls = "topic-heading-plan-container {0} hidden-xs".format((!Heuristix.support.isTablet()) ? "" : "is-tablet");


        var batchSizeCls = "", batchCollection = this.state.batchCollection;
        if (this.state.selectedBatchIds.length > 0 && this.state.analyticsViewState === 0) {
            var selectedBatchIds = this.state.selectedBatchIds.map(function (batch) {
                return batch.value;
            });
            batchCollection = batchCollection.filter(function (batch) {
                return selectedBatchIds.contains(batch.batchId);
            }, this);
        }
        if (this.state.isDeliveryDataPresent || this.state.analyticsViewState !== 0) {
            if (this.state.analyticsViewState === 0) {
                if (batchCollection.length === 1) {
                    batchSizeCls = "single-batch";
                }
            } else {
                if (this.state.analyticsData.length === 1) {
                    batchSizeCls = "analytics-width single-batch";
                } else {
                    batchSizeCls = "analytics-width"
                }
            }
        } else {
            batchSizeCls = "full-width";
        }
        var planContainerCls = "plan-deliver-container {0} {1}".format(batchSizeCls, (!Heuristix.support.isTablet()) ? "" : "is-tablet");
        var getLessonPlanReportButton = "";
        var isTeacher = this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER;
        if (isTeacher && this.props.deliveryModel !== Skilltron.model.Program.DeliveryModels.ONLINE_EDU && !Heuristix.support.isTablet() && this.state.analyticsViewState === 0) {
            getLessonPlanReportButton = (
                <AppButton buttonLabel={S.getLocaleText("common.exportPlan")} buttonIconCls="icon-publish"
                           buttonCls="deliver-button hidden-xs" clickHandler={this.getLessonPlanReport}/>);
        }
        var launchActivityPicker = "";
        if (this.props.displayLessonLevelActivityLaunchPicker) {
            launchActivityPicker = (
                <SkilltronUI.view.ActivityLaunchView
                    launchIdentifierObject={{
                        lessonId: this.props.lessonObject.lessonId,
                        lessonName: this.props.lessonObject.lessonName
                    }}
                    isLessonLevelLaunch={true}
                    onCancel={this.props.onHideLessonLevelDatePicker}
                    onActivityLaunched={this.udpateLaunchedActivityInfo}
                    batchCollection={this.state.batchCollection}/>
            );
        }
        var dueDateSelectionForLaunch = "", scheduleDivContainer = "";
        if (this.state.isDatePickerShown) {
            dueDateSelectionForLaunch = (
                <SkilltronUI.view.ActivityLaunchView launchIdentifierObject={this.state.launchIdentifierObject}
                                                     lessonId={this.props.lessonObject.lessonId}
                                                     onCancel={this.hideDatePickerForActivityLaunch}
                                                     isResetOperation={this.state.isActivityDatesResetOperation}
                                                     onActivityLaunched={this.updateExecutionInfoLocally}
                                                     availableFromDate={this.state.availableFromDate}
                                                     courseData={this.props.courseData}
                                                     user={this.props.user}
                                                     dueDateForActivityLaunch={this.state.dueDateForActivityLaunch}/>
            );
        }
        if (this.state.isSchedulingVisible) {
            scheduleDivContainer = (
                <SkilltronUI.view.LiveClassSchedulingHelper ref="liveClassScheduler"
                                                            classEndTime={this.state.schedulingClassEndTime}
                                                            classStartTime={this.state.schedulingClassStartTime}
                                                            classDate={this.state.scheduleDateForLiveClass}
                                                            onClassDateChange={this.setDateForSchedulingLiveClass}
                                                            onClassStartTimeChange={this.triggerSchedulingClassStartTime}
                                                            onClassEndTimeChange={this.triggerSchedulingClassEndTime}
                                                            onCancel={this.hideSchedulingDetails}
                                                            onSave={this.saveLiveClassSchedule}/>);
        }

        return (
            <div className={"col-md-8 col-sm-8 topic-listing " + this.props.ctrCls}>
                {analyticsCumTopicHeader}
                {lessonTitle}
                <div className={topicHeadingPlanContainerCls}>
                    <div className={planContainerCls}>
                        <div className="plan-container">
                            <AppIcon iconCls="icon-plan"/>
                            <div
                                className="summary-text text-uppercase">{S.getLocaleText("lessonPlanningView.lessonDetails.topicHeadingPlan")}</div>
                        </div>
                        {getLessonPlanReportButton}
                    </div>
                    {this.showBatchesHeader()}
                </div>
                {toRender}
                {lessonSharingDialog}
                {analyticsButtons}
                {shareButton}
                {addNewButton}
                {launchActivityPicker}
                {dueDateSelectionForLaunch}
                {scheduleDivContainer}
            </div>);
    },


    renderBatchFilter: function () {
        var dropDownOptions = [], toRender = "";
        var toAllowUser = this.props.user.canDeliverLessons() || this.props.user.canUploadStudentAttendance();
        if (this.state.batchCollection.length > 1 && (toAllowUser && this.state.isDeliveryDataPresent)) {
            var defaultOption = {
                label: Skilltron.app.TerminologyHelper.curateTerms("All {term_batch_n}"),
                value: 0
            };
            dropDownOptions.push(defaultOption);
            this.state.batchCollection.forEach(function (batch, index) {
                dropDownOptions.push({
                    label: batch.batchName,
                    value: batch.batchId
                })
            }, this);

            var selectedBatchIds = this.state.selectedBatchIds;
            if (selectedBatchIds.length === 0) {
                selectedBatchIds = [defaultOption];
            }
            var me = this;
            var featuresCheckbox = function (data) {
                var selectedBatchIds = me.state.selectedBatchIds.map(function (batch) {
                    return batch.value;
                });

                var isSelected = selectedBatchIds.contains(data.value);

                if (me.state.selectedBatchIds.length === 0 && data.value === 0) {
                    isSelected = true;
                }

                return (
                    <span className={"option-render"}>
                    <SkilltronUI.util.Checkbox cls="enabled-status"
                                               checked={isSelected}/>
                    <div className="invite-preference-description text-capitalize">
                        {data.label}
                    </div>
                    </span>
                );
            };

            var valueRenderer = function (data) {
                var labelValue = "";
                if (me.state.selectedBatchIds.length > 0 && data.value.value !== 0) {
                    labelValue = "{0} {1}".format(me.state.selectedBatchIds.length, (me.state.selectedBatchIds.length === 1) ?
                        Skilltron.app.TerminologyHelper.curateTerms("{term_batch_1}") : Skilltron.app.TerminologyHelper.curateTerms("{term_batch_n}"));
                } else {
                    labelValue = data.value.label;
                    if (me.state.selectedBatchIds.length === 0 && data.value.value !== 0) {
                        labelValue = Skilltron.app.TerminologyHelper.curateTerms("All {term_batch_n}");
                    }
                }
                return <div className="Select-value">
                    <span className="Select-value-label">{labelValue}</span>
                </div>
            };


            toRender = (<div className={"col-xs-4  batch-selector-container"}>
                <div
                    className={"batch-title"}>{"Filter {0}".format(Skilltron.app.TerminologyHelper.curateTerms("{term_batch_n}"))}</div>
                <SelectControl onChange={this.setSelectedBatchId}
                               removeSelected={false}
                               key={this.state.selectedBatchIds.length}
                               clearable={false}
                               searchable={false}
                               value={this.state.selectedBatch}
                               optionRenderer={featuresCheckbox}
                               valueComponent={valueRenderer}
                               className="user-status dropdown "
                               options={dropDownOptions}/>
            </div>);
        }
        return toRender;
    },

    setSelectedBatchId: function (selectedBatch) {
        var existingValues = this.state.selectedBatchIds;
        var selectedBatchRecords = existingValues;
        var batchIds = existingValues.map(function (batch) {
            return batch.value;
        });
        if (selectedBatch.value === 0) {
            selectedBatchRecords = [];
        }
        else {
            if (batchIds.contains(selectedBatch.value)) {
                existingValues.findAndRemove(function (value) {
                    return value.value === selectedBatch.value;
                });
            } else {
                selectedBatchRecords.push(selectedBatch);
            }
        }


        /*var isAllSelected = selectedBatches.find(function (selectedBatch) {
            return selectedBatch.value === 0;
        });
        var selectedBatchRecords = selectedBatches;

        if ((isAllSelected && selectedBatches.length === 1) || selectedBatches.length === 0) {
            selectedBatchRecords = [];
        } else if (isAllSelected && selectedBatches.length > 1) {
            var isChange = selectedBatches[0].value === 0;
            if (isChange) {
                selectedBatchRecords = selectedBatches.filter(function (selectedBatch) {
                    return selectedBatch.value !== 0;
                });
            }
            else {
                selectedBatchRecords = [];
            }
        } else {
            selectedBatchRecords = selectedBatches.filter(function (selectedBatch) {
                return selectedBatch.value !== 0;
            });
        }*/
        this.setState({
            selectedBatchIds: selectedBatchRecords,
            selectedBatch: selectedBatch.value
        });
    },

    renderSurveyAnswering: function () {
        return <div className="col-xs-12 col-md-8 activity-right-pane live-class-alert-overlay survey-section">
            <AppButton buttonCls="close-alert-button secondary-button"
                       buttonIconCls="icon-close-delete"
                       clickHandler={this.backToListing}/>
            <div className="user-alert full-height">
                <iframe src={this.state.lessonFeedback.previewUrl} className="survey-iframe"/>
            </div>
        </div>;
    },

    showFeedbackForm: function (e) {
        e.stopPropagation();
        if ((Skilltron.model.User.isLearner(this.props.userContext))) {
            return;
        }
        this.setState({
            viewState: 5
        });
    },

    updateFeedbackDetail: function (feedback) {
        var lessonFeedback = this.state.lessonFeedback;
        if (lessonFeedback !== null) {
            if (feedback.lessonFeedback.feedbackId !== 0) { // Update flow will not return the feedbackId
                lessonFeedback.feedbackId = feedback.lessonFeedback.feedbackId;
            }
            lessonFeedback.surveyId = feedback.lessonFeedback.surveyId;
        } else {
            lessonFeedback = feedback.lessonFeedback;
        }
        this.setState({
            lessonFeedback: lessonFeedback
        });
    },

    showAnsweringPanel: function (e) {
        e.stopPropagation();
        this.setState({
            viewState: 6
        });
    },

    showFeedbackAnalytics: function (e, batchData) {
        e.stopPropagation();
        this.setState({
            viewState: 6,
            currentBatch: batchData,
            showBatchSelector: false
        });
    },
    showAggregatedFeedbackAnalytics: function (e) {
        e.stopPropagation();
        this.setState({
            viewState: 6,
            currentBatch: null,
            showBatchSelector: true
        });
    },
    isFeedBackAvailable: function () {
        return (typeof this.state.lessonFeedback !== "undefined" && this.state.lessonFeedback !== null);
    },

    renderLaunchPanel: function () {
        var buttons = [], toRender = "";
        if (this.isFeedBackAvailable()) {
            var sharedBatchIds = [];
            if (this.state.lessonFeedback.feedbackShared !== null) {
                sharedBatchIds = this.state.lessonFeedback.feedbackShared.map(function (sharedBatch) {
                    return sharedBatch.shareEntityId;
                });
            }

            this.state.batchCollection.forEach(function (batch) {
                var batchData = {
                    batchName: batch.batchName,
                    batchId: batch.batchId
                };
                var lockBtn = "";
                if (this.state.lessonFeedback.feedbackShared != null) {
                    this.state.lessonFeedback.feedbackShared.forEach(function (feedback) {
                        if (!feedback.isSurveyLocked) {
                            lockBtn = (<AppButton buttonCls="lock-button"
                                                  buttonIconCls="icon-password"
                                                  buttonLabel={"Lock"}
                                                  buttonData={batchData}
                                                  clickHandler={this.showLockFeedbackConfirmation}/>);
                        }
                    }, this);
                }
                var buttonKey = "{0}-{1}".format("surveylaunch", batch.batchId);
                if (sharedBatchIds.contains(batch.batchId)) {
                    buttons.push(<div className="progress-bar-container lock-btn-container" key={buttonKey}
                                      data-toggle="tooltip" data-placement="auto-right" title={""}>
                        {lockBtn}
                        <AppButton buttonCls="answerAnalyticsBtn"
                                   buttonIconCls="icon-analytics"
                                   buttonLabel={"Analytics"}
                                   buttonData={batchData}
                                   clickHandler={this.showFeedbackAnalytics}/>
                    </div>);
                }
                else {
                    buttons.push(
                        <div className="progress-bar-container" key={buttonKey}
                             data-toggle="tooltip" data-placement="auto-right" title={""}>
                            <AppButton buttonCls="launch-button" buttonIconCls="icon-share2"
                                       buttonLabel={"common.share"}
                                       buttonData={batchData}
                                       clickHandler={this.showLaunchConfirmation}/>
                        </div>);
                }
            }, this);
            toRender = (<div className={"delivery-element "}>
                {buttons}
            </div>);
        }
        return toRender;
    },

    renderFeedbackRow: function () {
        var feedbackRow = "", teacherViewClass = "";
        if (this.isFeedBackAvailable() && this.state.analyticsViewState === 0) {
            var isLearner = (Skilltron.model.User.isLearner(this.props.userContext));
            if (isLearner && this.state.lessonFeedback.feedbackId !== 0) {
                var answerBtn = "";
                if ((this.state.lessonFeedback.responseMeta === null || this.state.lessonFeedback.responseMeta === "") && !this.state.lessonFeedback.isSurveyLocked) {
                    answerBtn = <AppButton buttonCls="answerAnalyticsBtn"
                                           buttonIconCls="icon-okay"
                                           buttonLabel={"Answer Now"}
                                           clickHandler={this.showAnsweringPanel}/>
                }
                else if (this.state.lessonFeedback.responseMeta) {
                    var completionDate = moment(this.state.lessonFeedback.respondedOn).format("MMM Do, YYYY");
                    answerBtn = (
                        <div className="topic-element-completion-details">
                            <div className="completion-container">
                                <AppIcon iconCls="icon-correct" ctrCls="topic-element-completion-icon"/>
                                <div className="summary-text">
                                    {"Answered on {0}".format(completionDate)}
                                </div>
                            </div>
                        </div>);
                }
                feedbackRow = <ul className={"topic-view-items"}>
                    <li className={"topic-delivery-table online-live-class"}>
                        <div className={"topic-element survey-element"} data-placement="auto-right"
                             title={""}>
                            <div className="topic-element-details position-relative">
                                <AppIcon iconCls={"icon-survey"} ctrCls="topic-element-home-icon"/>
                                <div className="topic-text">
                                    <div
                                        className="topic-description">{this.state.lessonFeedback.feedbackName}</div>
                                    {answerBtn}
                                </div>
                            </div>
                        </div>
                    </li>
                </ul>;
            } else if (this.props.user.canDeliverLessons() || this.props.user.canCreateLessonsAndPlans()) {
                var editMethod = ((typeof this.state.lessonFeedback.feedbackShared !== "undefined" && this.state.lessonFeedback.feedbackShared !== null) && this.state.lessonFeedback.feedbackShared.length > 0) ? this.showAggregatedFeedbackAnalytics : this.showFeedbackForm;
                var scrollablePart = "", absoluteCls = " ";
                var singleBatchCls = (this.state.batchCollection.length === 1) ? "single-batch" : "";
                if (this.props.user.canDeliverLessons() && this.state.batchCollection.length > 0) {
                    absoluteCls = "absolute-position ";
                    // Users who can only teach will get this CSS
                    teacherViewClass = this.props.user.canCreateLessonsAndPlans() ? "" : " teacher-view ";
                    scrollablePart = (<ul className={"topic-view-items scroll hide-activity-details  " + singleBatchCls}
                                          ref="feedback-row"
                                          onScroll={this.onBatchScroll}
                                          onMouseOver={this.updateScrollingParams} onClick={this.updateScrollingParams}
                                          onTouchMove={this.updateScrollingParams}
                                          onTouchStart={this.updateScrollingParams}>
                        <li className={"topic-delivery-table online-live-class " + teacherViewClass}>
                            <div className={"topic-element survey-element"} onClick={editMethod}
                                 data-placement="auto-right"
                                 title={""}>
                                <div className="topic-element-details position-relative">
                                    <AppIcon iconCls={"icon-survey"} ctrCls="topic-element-home-icon"/>
                                    <div className="topic-text">
                                        <div
                                            className="topic-description">{this.state.lessonFeedback.feedbackName}</div>
                                    </div>
                                </div>
                            </div>
                            {this.renderLaunchPanel()}
                        </li>
                    </ul>);
                }
                feedbackRow = <div className={"topic-container"}>
                    <div className={"topic-delivery-container non-flex"}>
                        <div className={"topic-view"}>
                            <div className={"table-wrapper"}>
                                {scrollablePart}
                                <ul className={"topic-view-items  {0} {1}".format(absoluteCls, singleBatchCls)}>
                                    <li className={"topic-delivery-table online-live-class " + teacherViewClass}>
                                        <div className={"topic-element survey-element"} onClick={editMethod}
                                             data-placement="auto-right"
                                             title={""}>
                                            <div className="topic-element-details position-relative">
                                                <AppIcon iconCls={"icon-survey"} ctrCls="topic-element-home-icon"/>
                                                <div className="topic-text">
                                                    <div
                                                        className="topic-description">{this.state.lessonFeedback.feedbackName}</div>
                                                </div>
                                            </div>
                                        </div>
                                    </li>
                                </ul>
                            </div>
                        </div>
                    </div>
                </div>;
            }
        }
        return feedbackRow;
    },
    showDeleteSurveyConfirmation: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay>
                <div className={"confirmation-alert"}>
                    <div className="module-buttons-container feedback-delete-container">
                        <div className="heading-text">
                            {S.getLocaleText("lessonPlanningView.lessonDetails.feedback.delete").format(this.props.lessonObject.lessonName)}
                        </div>
                        <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.deleteSurvey}/>
                        <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={function () {
                                       Skilltron.app.AppHelper.hideUserAlert();
                                   }}/>
                    </div>
                </div>

            </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    deleteSurvey: function (e) {
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: "Deleting feedback..."
        });
        var me = this;
        var deleteSurveyRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/deleteFeedback"),
            parameterString: JSON.stringify({
                feedbackId: this.state.lessonFeedback.feedbackId,
                surveyId: this.state.lessonFeedback.surveyId
            }),
            callback: function (response) {
                var result = JSON.parse(response);
                if (result) {
                    me.setState({
                        lessonFeedback: null
                    })
                }
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        deleteSurveyRequest.submitRequest();
    },

    onBatchScroll: function (e) {
        this.updateOtherBatches(e.currentTarget.scrollLeft, 0);
    },
    showLockFeedbackConfirmation: function (e, batchData) {
        e.stopPropagation();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"lock-overlay"}>
                <div className={"confirmation-alert"}>
                    <div className="module-buttons-container feedback-delete-container">
                        <div className="heading-text">
                            {S.getLocaleText("lessonPlanningView.lessonDetails.feedback.lockMessage").format(this.props.lessonObject.lessonName, batchData.batchName)}
                        </div>
                        <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                                   buttonIconCls="icon-okay"
                                   buttonData={batchData}
                                   clickHandler={this.lockFeedback}/>
                        <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={function () {
                                       Skilltron.app.AppHelper.hideUserAlert();
                                   }}/>
                    </div>
                </div>

            </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    showLaunchConfirmation: function (e, batchData) {
        e.stopPropagation();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"lock-overlay"}>
                <div className={"confirmation-alert"}>
                    <div className="module-buttons-container feedback-delete-container">
                        <div className="heading-text">
                            {S.getLocaleText("lessonPlanningView.lessonDetails.feedback.launch").format(this.props.lessonObject.lessonName, batchData.batchName)}
                        </div>
                        <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                                   buttonIconCls="icon-okay"
                                   buttonData={batchData}
                                   clickHandler={this.launchFeedback}/>
                        <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={function () {
                                       Skilltron.app.AppHelper.hideUserAlert();
                                   }}/>
                    </div>
                </div>

            </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    launchFeedback: function (e, batchData) {
        e.stopPropagation();
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: "Launching Feedback..."
        });
        var me = this;
        var launchRequest = {
            batchId: batchData.batchId,
            feedBackId: this.state.lessonFeedback.feedbackId
        };
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/launchFeedBacktoBatch"),
            parameterString: JSON.stringify(launchRequest),
            callback: function (response) {
                response = JSON.parse(response);
                Skilltron.app.AppHelper.hideLoadingMask();
                var lessonFeedback = me.state.lessonFeedback;
                if (lessonFeedback.feedbackShared !== null) {
                    lessonFeedback.feedbackShared.push(response);
                } else {
                    lessonFeedback.feedbackShared = [response];
                }
                Skilltron.app.LiveSessionsHelper.launchFeedbackToBatch({
                    feedbackId: launchRequest.feedBackId,
                    batchId: batchData.batchId
                })
                me.setState({
                    lessonFeedback: lessonFeedback
                });
            }
        });
        saveOperation.submitRequest();
    },
    lockFeedback: function (e, batchData) {
        e.stopPropagation();
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: "Locking this feedback.."
        });
        var me = this;
        var unlaunchRequest = {
            batchId: batchData.batchId,
            feedBackId: this.state.lessonFeedback.feedbackId
        };
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/lockFeedBacktoBatch"),
            parameterString: JSON.stringify(unlaunchRequest),
            callback: function (response) {
                response = JSON.parse(response);
                Skilltron.app.AppHelper.hideLoadingMask();
                var lessonFeedback = me.state.lessonFeedback;
                lessonFeedback.feedbackShared.forEach(function (feedback) {
                    if (feedback.shareEntityId == batchData.batchId) {
                        feedback.isSurveyLocked = true;
                    }
                }, this)
                me.setState({
                    lessonFeedback: lessonFeedback
                });
            }
        });
        saveOperation.submitRequest();
    },
    setCurrentBatch: function (selectedBatch) {
        var currentBatch = null;
        if (selectedBatch.value != 0) {
            currentBatch = {
                batchId: selectedBatch.value,
                batchName: selectedBatch.label
            }
        }
        this.setState({
            currentBatch: currentBatch,
            showBatchSelector: true
        });
    },
    renderSurveyAnalytics: function () {
        var batchName = "", batchId = "", selectBatchDropDown = "", dropDownOptions = [];
        if (this.state.currentBatch && Object.keys(this.state.currentBatch).length > 0) {
            batchName = Skilltron.app.TerminologyHelper.curateTerms("{term_batch_1}  \"{0}\"".format(this.state.currentBatch.batchName));
            batchId = this.state.currentBatch.batchId;
        }
        else {
            batchName = Skilltron.app.TerminologyHelper.curateTerms("{term_lesson_1} \"{0}\"".format(this.props.lessonObject.lessonName));
            batchId = 0;
        }
        if (this.state.showBatchSelector) {
            dropDownOptions.push({
                label: Skilltron.app.TerminologyHelper.curateTerms("All {term_batch_n}"),
                value: 0
            })
            this.state.batchCollection.forEach(function (batch, index) {
                dropDownOptions.push({
                    label: batch.batchName,
                    value: batch.batchId
                })
            }, this);

            selectBatchDropDown = (<div className={"col-xs-4  batch-selector-container"}>
                <div className={"batch-title"}>{Skilltron.app.TerminologyHelper.curateTerms("{term_batch_1}")}</div>
                <SelectControl onChange={this.setCurrentBatch}
                               clearable={false}
                               searchable={false}
                               value={this.state.currentBatch ? this.state.currentBatch.batchId : 0}
                               className="user-status dropdown "
                               options={dropDownOptions}/>
            </div>);
        }
        var batchHeading = "Responses Summary for {0}".format(batchName);
        var requestUrl = "api/lessonplanning/getSurveyResponses/{0}/{1}/{2}".format(this.state.lessonFeedback.surveyId, batchId, this.props.lessonObject.lessonId);
        return <div className={"col-md-8 feedback-analytics-container"}>
            <div className={"lesson-feedback-analytics-heading text-center"}>
                <div className={"heading-panel {0}".format(!this.state.showBatchSelector ? "full-width" : "")}>
                    <div className={"title"}> {batchHeading}</div>
                    {selectBatchDropDown}
                    <AppButton buttonCls="close-alert-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.backToListing}/>
                </div>
            </div>
            <SkilltronUI.view.survey.SurveyQuestionsAnalytics
                ctrCls={" lesson-feedback-analytics-container"}
                user={this.props.user}
                requestUrl={requestUrl}
                surveyId={this.state.lessonFeedback.surveyId}/>
        </div>;
    },

    showBatchesHeader: function () {
        var toRenderBatchesHeader = this.props.user.canDeliverLessons() || this.props.user.canUploadStudentAttendance();
        if (!toRenderBatchesHeader || Heuristix.support.isMobilePhone() ||
            (this.state.analyticsViewState === 0 && !this.state.isDeliveryDataPresent)) {
            return;
        }

        var batches = [], batchCollection = this.state.batchCollection;
        if (this.state.analyticsViewState !== 0) { // changing datasource to display analytics
            batchCollection = this.state.analyticsData;
        }

        if (this.state.selectedBatchIds.length > 0 && this.state.analyticsViewState === 0) {
            var selectedBatchIds = this.state.selectedBatchIds.map(function (batch) {
                return batch.value;
            });
            batchCollection = batchCollection.filter(function (batch) {
                return selectedBatchIds.contains(batch.batchId);
            }, this);
        }

        batchCollection.forEach(function (batchItem) {
            if (this.state.analyticsViewState !== 0 && !batchItem.isBatchShown()) {
                return;
            }
            batches.push(
                <div className="group-details" key={batchItem.batchId}>
                    <div className="batch-text">
                        <div className="summary-text text-uppercase">{batchItem.batchName}</div>
                        <div className="summary-text">
                            {"{0} {1}".format(batchItem.size, S.getLocaleText("common.students"))}
                        </div>
                    </div>
                </div>);
        }, this);

        var batchSizeCls = "";
        if (this.state.analyticsViewState !== 0 && this.state.analyticsData.length === 1) {
            batchSizeCls = "single-batch"
        } else if (this.state.analyticsViewState === 0 && batchCollection.length === 1) {
            batchSizeCls = "single-batch"
        }
        var batchHeaderContainerCls = "delivery-element {0}".format(batchSizeCls);

        return (
            <div className={batchHeaderContainerCls} ref="batch-header" onScroll={this.updateOtherBatchesLocally}
                 onMouseOver={this.updateScrollingParams} onTouchMove={this.updateScrollingParams}
                 onTouchStart={this.updateScrollingParams}>
                {batches}
            </div>
        );
    },

    udpateLaunchedActivityInfo: function (dueDateForActivityLaunch, availableFromDate, launchedActivityCollection) {
        if (this.state.isDeliveryDataPresent) {
            launchedActivityCollection.forEach(function (activity) {
                var topicRef = this.state.topicCollection.find(function (topic) {
                    return topic.topicId === activity.topicId;
                });
                var executionInfo = topicRef.getTopicItemExecutionInfo(activity.batchId, activity.planItemId);
                //jira-741 fix
                if (executionInfo) {
                    executionInfo.isLaunched = true;
                    executionInfo.dueDate = dueDateForActivityLaunch.isValid() ? dueDateForActivityLaunch : null;
                    executionInfo.availableFromDate = availableFromDate.isValid() ? availableFromDate : null;
                }
            }, this);

            this.setState({topicCollection: this.state.topicCollection}, this.props.onHideLessonLevelDatePicker);
        } else {
            this.props.onHideLessonLevelDatePicker();
        }
    },

    updateOtherBatchesLocally: function (e) {
        if (this.isUserScrolling) {
            var scrollValue = e.currentTarget.scrollLeft;
            this.state.topicCollection.forEach(function (topicItem) {
                this.refs["topic-" + topicItem.topicId].updateBatchScrollValue(scrollValue);
            }, this);
        }
    },

    updateFeedbackScroll: function (scrollValue) {
        this.isUserScrolling = false;
        this.refs["feedback-row"].scrollLeft = scrollValue;
    },

    updateScrollingParams: function () {
        this.isUserScrolling = true;
    },
    displayTeacherFilter: function () {
        if (this.state.analyticsViewState === 1) {
            // student analytics
            return;
        }

        var teacherOption = [], selectedTeacherIds = [];
        this.state.analyticsData.forEach(function (batch) {
            batch.batchTeachers.forEach(function (teacherUser) {
                // teacherUser.label = "{0} {1}".format(teacherUser.firstName,teacherUser.lastName);
                teacherUser.value = teacherUser.userId;
                var allOptionsIndex = teacherOption.findIndex(function (item) {
                    return (item.userId === teacherUser.userId);
                });
                if (allOptionsIndex === -1) {
                    teacherOption.push(teacherUser);
                }

                if (teacherUser.isSelected) {
                    var selectedOptionIndex = selectedTeacherIds.findIndex(function (item) {
                        return (item.userId === teacherUser.userId);
                    });
                    if (selectedOptionIndex === -1) {
                        selectedTeacherIds.push(teacherUser);
                    }
                }
            });
        });

        return (
            <SelectControl className="teacher-selector"
                           placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.analytics.filterByTeacherPlaceholder")}
                           multi={true}
                           backspaceToRemoveMessage=""
                           value={selectedTeacherIds}
                           options={teacherOption}
                           onChange={this.handleTeacherSelection}/>);
    },

    handleTeacherSelection: function (value) {
        var selectedTeacherIds = value.map(function (item) {
            return item.userId;
        });
        var updatedBatches = this.state.analyticsData.map(function (batch) {
            batch.checkAndIncludeBatch(selectedTeacherIds);
            return batch;
        });
        this.setState({
            analyticsData: updatedBatches
        });
    },

    renderCompactTopicListing: function () {
        var toRender = [];
        var collarIconCls = this.props.isLeftPaneCollapsed ? "right-pointing" : "left-pointing";
        var isTeacher = this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER;
        var me = this;
        // removing course data from compact listing
        // toRender.push(
        //     <div className="course-info" key="course-info">
        //         <SkilltronUI.view.CourseMetaDataView key={"course-details-" + this.props.courseData.courseId}
        //                                              courseData={this.props.courseData}/>
        //     </div>
        // );
        this.state.topicCollection.forEach(function (topic, i) {
            var topicId = topic.topicId, topicName = topic.topicName;
            if (topic.isTopicPersonalized() && isTeacher) {
                topicName = topicName + S.getLocaleText("lessonPlanningView.lessonDetails.topicCollectionPersonalised");
            }
            toRender.push(
                <div className="compact-topic-text" key={"topic-name-" + topic.topicId}>
                    <div className="summary-text">
                        <span className="double-digit-sequence">
                            {"{0}.{1}".format(this.props.lessonNumberPrefix, i + 1)}
                        </span>
                    </div>
                    {topicName}
                </div>
            );
            topic.topicItems.forEach(function (topicItem, i) {
                var shouldDisplay = true;
                if (this.props.filterFunction) {
                    shouldDisplay = this.props.filterFunction(topicItem);
                }
                if (shouldDisplay) {
                    var ctrCls = (topicItem.planItemId === this.props.planItemIdToSelect) ? "active" : "";
                    var key = "topic-{0}-activity-no-{1}".format(topicId, i);
                    var topicItemToRender;
                    if (topicItem.isTopicItemClass()) {
                        if (topicItem.isTopicItemClassContainerHeader()) {
                            if (!me.props.isSelectionMode) { // removing class header
                                topicItemToRender = (
                                    <div className={"special-class-header"}
                                         key={key}>
                                        <div>{topicItem.getTopicItemClassTitle()}</div>
                                    </div>
                                );
                            }
                        } else if (!topicItem.isTopicItemClassContainerButton()) {
                            if (isTeacher) {
                                if (me.props.isSelectionMode && topicItem.isLiveClass()) {
                                    //Ignore this item for render in selection mode
                                } else {
                                    if (me.props.isSelectionMode) {
                                        var isActivitySelectedForImporting = (me.props.selectedActivityId === topicItem.topicItemId);
                                        if (isActivitySelectedForImporting) {
                                            ctrCls += " selected-for-importing";
                                        }
                                    }
                                    topicItemToRender = (
                                        <div className={"special-class"} key={key}>
                                            <SkilltronUI.view.TopicPlanItem topicItem={topicItem}
                                                                            topicId={topicId}
                                                                            clickable={true}
                                                                            user={this.props.user}
                                                                            onTopicItemSelection={function () {
                                                                                me.props.onActivitySelection(topicId, topicItem.topicItemObject);
                                                                            }}
                                                                            ctrCls={ctrCls}/>
                                        </div>);
                                }
                            } else {
                                var clickHandler;
                                if (!topicItem.isLiveClass()) {
                                    clickHandler = function () {
                                        me.props.onActivitySelection(topicId, topicItem.topicItemObject);
                                    };
                                } else {
                                    clickHandler = function () {
                                        me.openClassWindow(topicItem.getLiveClassConfig());
                                    };
                                }
                                topicItemToRender = (
                                    <div className={"special-class"} key={key}>
                                        <SkilltronUI.view.LearnerTopicPlanItem topicItem={topicItem}
                                                                               topicId={topicId}
                                                                               clickable={true}
                                                                               user={this.props.user}
                                                                               onTopicItemSelection={clickHandler}
                                                                               ctrCls={ctrCls}/>
                                    </div>);
                            }
                        }
                    } else {
                        if (isTeacher) {
                            if (me.props.isSelectionMode) {
                                var isActivitySelectedForImporting = (me.props.selectedActivityId === topicItem.topicItemId);
                                if (isActivitySelectedForImporting) {
                                    ctrCls += " selected-for-importing";
                                }
                            }
                            if (me.props.isSelectionMode && topicItem.isLiveClass()) {
                                //Ignore this item for render in selection mode
                            } else {
                                topicItemToRender = (
                                    <SkilltronUI.view.TopicPlanItem topicItem={topicItem}
                                                                    topicId={topicId}
                                                                    key={key}
                                                                    clickable={true}
                                                                    user={this.props.user}
                                                                    onTopicItemSelection={function () {
                                                                        me.props.onActivitySelection(topicId, topicItem.topicItemObject);
                                                                    }}
                                                                    ctrCls={ctrCls}/>);
                            }

                        } else {
                            if (!topicItem.isTopicItemAvailableToStudent()) {
                                return;
                            }
                            var clickHandler;
                            if (!topicItem.isLiveClass()) {
                                clickHandler = function () {
                                    me.props.onActivitySelection(topicId, topicItem.topicItemObject);
                                };
                            } else {
                                clickHandler = function () {
                                    me.openClassWindow(topicItem.getLiveClassConfig());
                                };
                            }
                            topicItemToRender = (
                                <SkilltronUI.view.LearnerTopicPlanItem topicItem={topicItem}
                                                                       topicId={topicId}
                                                                       key={key}
                                                                       clickable={true}
                                                                       user={this.props.user}
                                                                       onTopicItemSelection={clickHandler}
                                                                       ctrCls={ctrCls}/>);
                        }
                    }
                    toRender.push(topicItemToRender);
                }

            }, this);
        }, this);

        return (
            // full screen mode for inclass activity
            <div className={"col-md-4 col-sm-4 lesson-listing " + this.props.ctrCls}>
                <AppButton buttonCls={"collapsable-collar hidden-xs " + collarIconCls} buttonIconCls="icon-next"
                           clickHandler={this.props.onCollapsibleClick}/>
                <div className="compact-topic-container">
                    {toRender}
                </div>
            </div>);
    },

    renderTopics: function () {
        var toRender = [];
        // Manually resetting the _isUIReady flag, since this component will be ready after completing renderTopics() only
        this.resetUIStateFlag();
        var isTeacher = this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER;
        var batches = this.state.batchCollection;
        if (this.state.selectedBatchIds.length > 0) {
            var selectedBatchIds = this.state.selectedBatchIds.map(function (batch) {
                return batch.value;
            });
            batches = batches.filter(function (batch) {
                return selectedBatchIds.contains(batch.batchId);
            }, this);
        }
        this.state.topicCollection.forEach(function (topic, i) {
            toRender.push(
                <SkilltronUI.view.TopicDetailedView key={topic.topicId}
                                                    ref={"topic-" + topic.topicId}
                                                    courseId={this.props.courseData.courseId}
                                                    lesson={this.props.lessonObject}
                                                    topicNumberPrefix={"{0}.{1}".format(this.props.lessonNumberPrefix, i + 1)}
                                                    topic={topic}
                                                    topicItems={topic.topicItems} // model representation required for sortable mixin
                                                    isTeacher={isTeacher}
                                                    batchCollection={batches}
                                                    user={this.props.user}
                                                    inAddActivityMode={this.state.topicIdForActivityAddition === topic.topicId}
                                                    activityTypeToAdd={this.state.activityTypeForActivityAddition}
                                                    onAddClassForCurrentTopic={this.addClassForCurrentTopic}
                                                    onAddActivityForCurrentTopic={this.addActivityForCurrentTopic}
                                                    onClassAdded={this.updateTopicInLocalCollection}
                                                    onActivityAdded={this.updateTopicInLocalCollection}
                                                    onTopicItemReorder={this.updateTopicInLocalCollection}
                                                    onTopicItemRemove={this.updateTopicInLocalCollection}
                                                    onTopicPersonalized={this.updateTopicInLocalCollection}
                                                    onDeleteCurrentTopic={this.deleteCurrentTopic}
                                                    onUpdateTopicName={this.updateTopicInLocalCollection}
                                                    onActivitySelection={this.props.onActivitySelection}
                                                    onSaveObjective={this.updateTopicInLocalCollection}
                                                    onSaveResource={this.updateTopicInLocalCollection}
                                                    onDeleteObjective={this.updateTopicInLocalCollection}
                                                    onDeleteResource={this.updateTopicInLocalCollection}
                                                    onClassSelection={this.openClassWindow}
                                                    analyticsViewState={this.state.analyticsViewState}
                                                    topicAnalyticsData={this.state.analyticsData}
                                                    updateTopicExecutionSummary={this.setTopicExecutionSummary}
                                                    onClassLaunch={this.executeLiveClass}
                                                    deliveryModel={this.props.deliveryModel}
                                                    onAddAbstractClassContainerCurrentTopic={this.addAbstractClassContainerForCurrentTopic}
                                                    onActivityLevelAnalytics={this.displayActivityLevelAnalytics}
                                                    currentLiveSessionId={this.state.currentLiveSessionId}
                                                    onViewAnalytics={this.displayClassLevelAnalytics}
                                                    isDeliveryDataPresent={this.state.isDeliveryDataPresent}
                                                    onBatchScroll={this.updateOtherBatches}
                                                    onClickToDeliverAction={this.fetchAndDisplayLessonExecutionSummary}
                                                    onActivityLaunch={this.displayActivityLauncher}
                                                    onActivityReset={this.displayActivityLauncherWithExistingValues}
                                                    onLiveClassSchedule={this.displaySchedulePickerForLiveClass}
                                                    onUnLaunchActivity={this.updateTopicInLocalCollection}
                />);
        }, this);

        return (
            <div className="topics-scroll-container position-relative" ref="topicsScrollContainer">
                <div className="topic-wrapper" ref="topiclisting">
                    {toRender}
                    {this.addTopicAdditionView()}
                    {this.renderFeedbackRow()}
                </div>
            </div>);
    },

    displayActivityLauncher: function (launchIdentifierObject) {
        this.setState({
            isDatePickerShown: true,
            launchIdentifierObject: launchIdentifierObject
        });
    },

    displayActivityLauncherWithExistingValues: function (launchIdentifierObject, currentDueDate, currentAvailableFromDate) {
        this.setState({
            isDatePickerShown: true,
            launchIdentifierObject: launchIdentifierObject,
            dueDateForActivityLaunch: currentDueDate,
            availableFromDate: currentAvailableFromDate,
            isActivityDatesResetOperation: true
        });
    },

    displaySchedulePickerForLiveClass: function (launchIdentifierObject, currentScheduleInfo) {
        if (currentScheduleInfo) {
            this.setState({
                schedulingClassStartTime: currentScheduleInfo.schedulingClassStartTime,
                schedulingClassEndTime: currentScheduleInfo.schedulingClassEndTime,
                scheduleDateForLiveClass: currentScheduleInfo.scheduleDateForLiveClass,
                isSchedulingVisible: true,
                launchIdentifierObject: launchIdentifierObject
            }, function () {
                var pickerInstance = this.refs.liveClassScheduler.refs.datepickerForSchedulingLiveClass.getPickerInstance();
                pickerInstance.show();
            });
        } else {
            this.setState({
                isSchedulingVisible: true,
                launchIdentifierObject: launchIdentifierObject
            }, function () {
                var pickerInstance = this.refs.liveClassScheduler.refs.datepickerForSchedulingLiveClass.getPickerInstance();
                pickerInstance.show();
            });
        }
    },

    hideDatePickerForActivityLaunch: function () {
        this.setState({
            dueDateForActivityLaunch: null,
            availableFromDate: null,
            launchIdentifierObject: null,
            isDatePickerShown: false,
            isActivityDatesResetOperation: false
        });
    },

    hideSchedulingDetails: function (e, callback) {
        this.setState({
            isSchedulingVisible: false,
            schedulingClassStartTime: 0,
            schedulingClassEndTime: 0,
            scheduleDateForLiveClass: this.getDefaultScheduleDateValue()
        }, function () {
            if (callback) {
                callback();
            }
        });
    },
    getDefaultScheduleDateValue: function () {
        return moment().startOf("day").add(1, "days");
    },
    triggerSchedulingClassStartTime: function (selectedOption) {
        if (selectedOption) {
            this.setState({
                schedulingClassStartTime: selectedOption.value,
                schedulingClassEndTime: selectedOption.value + 60 // For better UX,set End-time to 60 mins later
            });
        }
    },
    triggerSchedulingClassEndTime: function (selectedOption) {
        if (selectedOption) {
            this.setState({schedulingClassEndTime: selectedOption.value});
        }
    },

    setDateForSchedulingLiveClass: function (inputDate) {
        this.setState({
            scheduleDateForLiveClass: moment(inputDate)
        });
    },

    saveLiveClassSchedule: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.liveClassScheduleInProgress")
        });

        var classStartDateWithTime = moment(this.state.scheduleDateForLiveClass).startOf("day")
            .minutes(this.state.schedulingClassStartTime);
        var scheduleLiveClassDuration = this.state.schedulingClassEndTime - this.state.schedulingClassStartTime;
        var scheduleInfo = {
            planItemId: this.state.launchIdentifierObject.topicItem.planItemId,
            batchId: this.state.launchIdentifierObject.batchId,
            sessionStartDate: new Date(classStartDateWithTime),
            sessionDuration: scheduleLiveClassDuration // In minutes
        };

        var me = this;
        var topicId = this.state.launchIdentifierObject.topicId;
        var scheduleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/saveScheduleForLiveClass"),
            parameterString: JSON.stringify(scheduleInfo),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var selectedTopic = me.state.topicCollection.find(function (topic) {
                    return topic.topicId === topicId;
                });

                var topicExecutionSummary = selectedTopic.topicExecutionSummary;
                var executionInfo = selectedTopic.getTopicItemExecutionInfo(scheduleInfo.batchId, scheduleInfo.planItemId);
                executionInfo.setScheduleForLiveClass(scheduleInfo.sessionStartDate, scheduleLiveClassDuration);
                me.hideSchedulingDetails(null, Utils.emptyFn);
            }
        });
        scheduleOperation.submitRequest();
    },

    updateExecutionInfoLocally: function (dueDateForActivityLaunch, availableFromDate) {

        var batchId = this.state.launchIdentifierObject.batchId,
            planItemId = this.state.launchIdentifierObject.topicItem.planItemId,
            topicId = this.state.launchIdentifierObject.topicId;


        var selectedTopic = this.state.topicCollection.find(function (topic) {
            return topic.topicId === topicId;
        });

        var topicExecutionSummary = selectedTopic.topicExecutionSummary;
        var executionInfo = selectedTopic.getTopicItemExecutionInfo(batchId, planItemId);
        executionInfo.isLaunched = true; // Mark this as launched
        executionInfo.dueDate = dueDateForActivityLaunch; // update duedate
        executionInfo.availableFromDate = availableFromDate;

        selectedTopic.setTopicExecutionSummary(topicExecutionSummary);
        this.setState({
            dueDateForActivityLaunch: null,
            availableFromDate: null,
            launchIdentifierObject: null,
            isDatePickerShown: false,
            isActivityDatesResetOperation: false
        });

    },


    updateOtherBatches: function (scrollValue, topicToExcludeId) {
        if (typeof this.refs["batch-header"] !== "undefined") {
            this.state.topicCollection.forEach(function (topicItem) {
                if (topicItem.topicId !== topicToExcludeId) {
                    this.refs["topic-" + topicItem.topicId].updateBatchScrollValue(scrollValue);
                }
            }, this);
            this.isUserScrolling = false;
            this.refs["batch-header"].scrollLeft = scrollValue;
        }
    },
    displayActivityLevelAnalytics: function (topicDetail) {
        this.props.onAnalyticsDisplayed(1);
        this.getScrollState(); // Scrollstate should be updated on viewState change
        this.setState({
            viewState: 3,
            activityLevelAnalytics: topicDetail.activityInfo,
            batchName: topicDetail.batchName,
            activityTitle: topicDetail.activityTitle,
            activityId: topicDetail.activityId,
            activityType: topicDetail.activityType
        });
    },
    removeActivityLevelAnalytics: function () {
        this.props.onAnalyticsRemoved();
        this.setState({viewState: 1, activityLevelAnalytics: null, activityTitle: null});

    },
    displayClassLevelAnalytics: function (batchId, planItemId, batchName, liveClassName) {
        this.props.onAnalyticsDisplayed(1);
        this.getScrollState(); // Scrollstate should be updated on viewState change
        this.setState({
            viewState: 4,
            sessionAnalyticsRequest: {
                batchId: batchId,
                planItemId: planItemId,
                batchName: batchName,
                className: liveClassName
            }
        });
    },
    removeClassLevelAnalytics: function () {
        this.props.onAnalyticsRemoved();
        this.setState({viewState: 1, sessionAnalyticsRequest: null});
    },
    setTopicExecutionSummary: function (topicId, executionData) {
        this.getScrollState();
        var selectedTopic = this.state.topicCollection.find(function (topic) {
            return topic.topicId === topicId;
        });
        selectedTopic.setTopicExecutionSummary(executionData);
        this.setState({});
    },

    backToListing: function () {
        this.setState({
            viewState: 1,
            isLessonSharingDialogShown: false,
            topicIdForActivityAddition: 0,
            activityTypeForActivityAddition: null,
        });
    },

    checkAndGetDataForLessonSharing: function () {
        // to-do remaining
        // network call will be required if some other course designer also changes lesson sharing information
        // if (!this.state.batchesForSharing) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.lessonSharing.fetchInProgress")
        });
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getLessonPlanSharedBatches/{0}"
                .format(this.props.lessonObject.lessonId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var batchesForSharing = JSON.parse(response);
                me.setState({
                    batchesForSharing: batchesForSharing,
                    isLessonSharingDialogShown: true
                });
            }
        });
        saveOperation.submitRequest();
        // } else {
        //     this.setState({
        //         viewState: 3,
        //     });
        // }
    },

    updateLessonPlanSharedBatches: function (e, updatedBatchesForSharing) {
        this.backToListing();

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.lessonSharing.saveInProgress")
        });

        var lessonBatchShareRequest = {
            lessonId: this.props.lessonObject.lessonId,
            allBatches: updatedBatchesForSharing
        };
        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/updateLessonPlanSharedBatches"),
            parameterString: JSON.stringify(lessonBatchShareRequest),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({batchesForSharing: updatedBatchesForSharing});
            }
        });
        saveOperation.submitRequest();
    },

    executeLiveClass: function (classLaunchInfo, topicId) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.liveClassLaunchInProgress")
        });

        var classWindow = null;
        var loadingMessage = S.getLocaleText("loadingMask.defaultLoadingMessage");
        var deliveryModelLabel = (this.props.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU) ?
            S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.liveClassLabel") : (this.props.deliveryModel === Skilltron.model.Program.DeliveryModels.TEACHER_LED) ?
                S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.whiteboardLabel") : S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.collaborativeWhiteboardLabel");
        if (!classLaunchInfo.isStartMode) {
            if (!classLaunchInfo.topicItem.isLaunched) {
                //preparing
                loadingMessage = S.getLocaleText("lessonPlanningView.lessonDetails.prepareDeliveryInProgress").format(deliveryModelLabel, classLaunchInfo.batchName);
            } else {
                //viewing
                loadingMessage = S.getLocaleText("lessonPlanningView.lessonDetails.viewDeliveryInProgress").format(deliveryModelLabel, classLaunchInfo.batchName);
            }
        } else {
            // if (!classLaunchInfo.topicItem.isLaunched) {
            // launching
            loadingMessage = S.getLocaleText("lessonPlanningView.lessonDetails.launchDeliveryInProgress").format(deliveryModelLabel, classLaunchInfo.batchName);
            // }
        }
        if (!Skilltron.app.NativeAppHelper.isNativeApp()) {
            classWindow = window.open("about:blank", "_blank");
            classWindow.document.write("<div style='display:flex;width:100%;height:100%;align-items: center;justify-content: center;font-size: 20px;font-weight: bold;font-family: monospace;'>{0}</div>".format(loadingMessage));
        }

        var classInfo = classLaunchInfo.topicItem.getLiveClassConfig(), me = this;
        var executeLiveClass = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getPresenterUrl/{0}/{1}/{2}/{3}"
                .format(classLaunchInfo.batchId, classLaunchInfo.topicItem.planItemId, classInfo.liveSessionId, classLaunchInfo.isStartMode)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var liveClassObject = JSON.parse(responseText);
                var contentVaultConfig = {
                    dbPointer: me.props.user.dbPointer,
                    userId: me.props.user.userId,
                    subjectId: me.props.courseData.courseId
                };

                var extraInfo = "&msg={0}&lang={1}&cvconfig={2}&logoIdentifier={3}".format(
                    window.btoa(Skilltron.app.AppHelper.encodeParameterForURL(loadingMessage)),
                    Skilltron.app.AppHelper.getUserLocale(),
                    window.btoa(Skilltron.app.AppHelper.encodeParameterForURL(JSON.stringify(contentVaultConfig))),
                    LogoLoader.getLogoIdentifier()
                );
                me.saveExecutionDataLocally(topicId, classLaunchInfo, liveClassObject);
                if (!classLaunchInfo.isStartMode) {
                    if (liveClassObject.prepareUrl) {
                        Skilltron.app.AppHelper.openClassUrl(liveClassObject.prepareUrl + extraInfo, classWindow, me.props.user.isK12Segment());
                    } else {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: "Sorry... we are unable to service this Whiteboarding operation."
                        });
                    }
                } else {
                    Skilltron.app.AppHelper.openClassUrl(liveClassObject.presentUrl + extraInfo, classWindow, me.props.user.isK12Segment());
                }
            }
        });
        executeLiveClass.submitRequest();
    },
    saveExecutionDataLocally: function (topicId, classIdentifier, toSaveData) {
        var selectedTopic = this.state.topicCollection.find(function (topicObject) {
            return topicObject.topicId === topicId;
        });
        var topicItem = selectedTopic.getTopicItemExecutionInfo(classIdentifier.batchId, classIdentifier.topicItem.planItemId);
        topicItem.setPrepareData(toSaveData);
    },

    addActivityForCurrentTopic: function (topicId, isInClassActivity, topicItemClassTitle) {
        this.getScrollState(); // Scrollstate should be updated on viewState change
        this.setState({
            viewState: 2,
            topicIdForActivityAddition: topicId,
            isInClassActivity: isInClassActivity,
            topicItemClassTitle: topicItemClassTitle || ""
        });
    },

    addAbstractClassContainerForCurrentTopic: function (topicId, classCount) {
        var topics = this.state.topicCollection;
        var topic = topics.find(function (topicItem) {
            return topicItem.topicId == topicId;
        }, this);
        var specialClass = topic.addEmptyAbstractClassContainerTopicItem(classCount);

        this.setState({
            viewState: 1,
            topics: topics
        });
    },

    addClassForCurrentTopic: function (topicId, topicItemClassTitle) {
        var topics = this.state.topicCollection;
        var topic = topics.find(function (topicItem) {
            return topicItem.topicId == topicId;
        }, this);


        var newClass = topic.addEmptyTopicItem(
            Skilltron.model.TopicItem.TopicItemTypes.CLASS,
            new Skilltron.model.TopicLiveClass(), topicItemClassTitle
        );
        newClass.setEditMode(true);

        this.setState({
            viewState: 1,
            topics: topics
        });
    },

    calculateSucceedingTopicPlanItemIds: function (topicItem) {
        var topicForActivityAddition = this.state.topicCollection.find(function (topicItem) {
            return topicItem.topicId === this.state.topicIdForActivityAddition;
        }, this);
        var indexOfTopicItem = topicForActivityAddition.topicItems.indexOf(topicItem);
        var succeedingTopicItems = topicForActivityAddition.topicItems.slice(indexOfTopicItem + 1);
        succeedingTopicItems = succeedingTopicItems.filter(function (item) {
            return item.topicItemObject !== null;
        });
        var succeedingTopicPlanItemIds = succeedingTopicItems.map(function (item) {
            return item.planItemId;
        });
        return succeedingTopicPlanItemIds;
    },

    linkActivityToLessonPlan: function (activityId, activityItem) {
        var topicForActivityAddition = this.state.topicCollection.find(function (topicItem) {
            return topicItem.topicId === this.state.topicIdForActivityAddition;
        }, this);
        var classGroupName = this.state.topicItemClassTitle;
        Skilltron.app.AppHelper.showLoadingMask({
            text: "Linking your Activity"
        });

        var clonedActivity = new Skilltron.model.Activity(activityItem);
        var activityType = Skilltron.model.TopicItem.TopicItemTypes.ACTIVITY;
        if (classGroupName.length > 0) {
            activityType = Skilltron.model.TopicItem.TopicItemTypes.INCLASSACTIVITY;
        }
        var newlyAddedTopicItem = topicForActivityAddition.addEmptyTopicItem(activityType, clonedActivity, classGroupName);

        var activityObject = {
            topicId: topicForActivityAddition.topicId,
            courseId: this.props.courseData.courseId,
            lessonId: this.props.lessonObject.lessonId,
            activityType: activityItem.activityType,
            itemType: activityType,
            metaData: "",
            groupName: classGroupName,
            itemId: activityId,
            succeedingTopicItemIds: this.calculateSucceedingTopicPlanItemIds(newlyAddedTopicItem)
        };
        var me = this;
        var linkActivityToLessonPlanOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/linkActivityToLessonPlan/{0}".format(topicForActivityAddition.isTopicPersonalized())),
            parameterString: JSON.stringify(activityObject),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var activityInfo = JSON.parse(responseText);
                var topicItemAnalyticsObject = {
                    topicId: topicForActivityAddition.topicId,
                    planItemId: activityInfo.planItemId,
                    topicItemId: activityInfo.activityId,
                    topicItemType: activityObject.itemType,
                    isLaunched: false
                };

                newlyAddedTopicItem.setPlanItemId(activityInfo.planItemId);
                newlyAddedTopicItem.setTopicItemId(activityInfo.activityId);

                topicForActivityAddition.addLaunchButtonsForNewlyAddedEntity(topicItemAnalyticsObject);
                me.updateTopicInLocalCollection(topicForActivityAddition);

                me.setState({
                    viewState: 1,
                    activityTypeForActivityAddition: null,
                    topicItemClassTitle: "",
                    topicIdForActivityAddition: 0
                });
            }
        });
        linkActivityToLessonPlanOperation.submitRequest();
    },

    onSelectNewActivity: function (activityType) {
        var topics = this.state.topicCollection;
        var topic = topics.find(function (topicItem) {
            return topicItem.topicId == this.state.topicIdForActivityAddition;
        }, this);

        // Pushing new topic item into the topic (where activity is being added)
        var topicItemType = this.state.isInClassActivity ? Skilltron.model.TopicItem.TopicItemTypes.INCLASSACTIVITY :
            Skilltron.model.TopicItem.TopicItemTypes.ACTIVITY;

        var newActivity;
        if (this.state.topicItemClassTitle.length > 0) { // add activity to given item_group_name
            newActivity = topic.addEmptyTopicItem(topicItemType, new Skilltron.model.Activity({
                activityType: activityType
            }), this.state.topicItemClassTitle);
        } else {
            newActivity = topic.addEmptyTopicItem(topicItemType, new Skilltron.model.Activity({
                activityType: activityType
            }));
        }
        newActivity.setEditMode(true);

        this.setState({
            viewState: 1,
            topics: topics,
            activityTypeForActivityAddition: activityType,
            topicItemClassTitle: ""
        });
    },

    textChange: function (textInput) {
        this.setState({topicTitle: textInput});
    },

    displayAddTopicView: function () {
        this.setState({isTopicAdditionShown: true, isAddButtonVisible: false});
    },

    removeAddTopicView: function () {
        this.setState({isTopicAdditionShown: false, isAddButtonVisible: false});
    },

    addTopic: function () {

        if (this.state.topicTitle.length === 0) {
            return;
        }
        var currentLessonId = this.props.lessonObject.lessonId;
        var topicObject = {
            topicName: this.state.topicTitle,
            lessonId: currentLessonId
        };
        var me = this;

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.addTopicInProgress")
        });
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/addTopic"),
            parameterString: JSON.stringify(topicObject),
            callback: function (responseId) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var topicId = parseInt(responseId);
                var topicObject = {topicId: topicId, topicName: me.state.topicTitle};
                var newTopic = new Skilltron.model.Topic(topicObject);
                // if batch level indicators are visible
                if (me.state.isDeliveryDataPresent && me.state.topicCollection.length > 0) {
                    var otherTopicExecutionData = me.state.topicCollection[0].getBatchesForExecution();
                    newTopic.setEmptyTopicExecutionSummary(otherTopicExecutionData);
                }
                me.state.topicCollection.push(newTopic);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    isTopicAdditionShown: false,
                    topicTitle: ""
                });
            }
        });
        saveOperation.submitRequest();
    },

    addTopicAdditionView: function () {
        if (!this.state.isTopicAdditionShown) {
            return null;
        }

        return (
            <div className="add-topic-view">
                <div className="summary-text">
                    <span className="double-digit-sequence">
                        {"{0}.{1}".format(this.props.lessonNumberPrefix, this.state.topicCollection.length + 1)}
                    </span>
                </div>
                <SkilltronUI.util.ExpandingTextArea
                    placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.topicCreation.topicNamePlaceHolder")}
                    onChange={this.textChange}
                    focused={true}/>
                <AppButton buttonCls="" buttonIconCls="icon-correct"
                           clickHandler={this.addTopic}/>
                <AppButton buttonCls="" buttonIconCls="icon-wrong"
                           clickHandler={this.removeAddTopicView}/>
            </div>);
    },

    deleteCurrentTopic: function (topicToDelete) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.topicCreation.deletionInProgress").format(topicToDelete.topicName)
        });

        var me = this;
        var deleteTopicOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/deleteTopic/{0}"
                .format(topicToDelete.topicId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();

                var topics = me.state.topicCollection;
                var deletedTopic = topics.findAndRemove(function (topicItem) {
                    return topicItem.topicId == topicToDelete.topicId;
                });
                if (deletedTopic) {
                    me.setState({
                        loadingState: topics.length > 0 ?
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        topicCollection: topics
                    });
                }
            }
        });
        deleteTopicOperation.submitRequest();
    },

    openClassWindow: function (classInfo) {
        var contentVaultConfig = {
            dbPointer: this.props.user.dbPointer,
            userId: this.props.user.userId,
            subjectId: this.props.courseData.courseId
        };
        var extraInfo = "&lang={0}&cvconfig={1}&logoIdentifier={2}".format(
            Skilltron.app.AppHelper.getUserLocale(),
            window.btoa(Skilltron.app.AppHelper.encodeParameterForURL(JSON.stringify(contentVaultConfig))),
            LogoLoader.getLogoIdentifier()
        );

        var isTeacher = this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER;
        var classWindow = null;
        if (isTeacher && !Skilltron.app.NativeAppHelper.isNativeApp()) {
            classWindow = window.open("about:blank", "_blank");
        }

        Skilltron.app.AppHelper.openClassUrl(classInfo.prepareUrl + extraInfo, classWindow, this.props.user.isK12Segment());
    },

    getTopicsForLesson: function (lessonId) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.fetchInProgress")
        });

        var serviceMethod = "getLessonDetailsForTeacher", topicModelClass = Skilltron.model.Topic;
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            serviceMethod = "getLessonDetailsForStudent";
            topicModelClass = Skilltron.model.LearnerTopic;
        }

        var me = this;
        var serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/{0}/{1}"
            .format(serviceMethod, lessonId));
        var getLessonPlanningDetails = new Heuristix.AjaxCaller({
            serviceUrl: serviceUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var lessonTopicsDetails = JSON.parse(responseText);
                var topicsData = lessonTopicsDetails.topics, topics = [];
                topicsData.forEach(function (topicData) {
                    topics.push(new topicModelClass(topicData));
                });
                me.props.onBatchCountReady(lessonTopicsDetails.batches.length);

                // sorting batches
                lessonTopicsDetails.batches.sort(function (a, b) {
                    if (moment(a.createdOn).isBefore(b.createdOn)) { // b is greater
                        return 1;
                    } else if (moment(a.createdOn).isAfter(b.createdOn)) { // a is greater
                        return -1;
                    }
                    return 0;
                });
                me.setState({
                    loadingState: topics.length > 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    topicCollection: topics,
                    lessonFeedback: lessonTopicsDetails.lessonFeedback,
                    batchCollection: lessonTopicsDetails.batches
                }, function () {
                    if (me.props.activityIdForLaunchingActivity) {
                        // firing lesson loaded event to render activity
                        var activityData = me.searchActivityDatabyActivityId(me.props.activityIdForLaunchingActivity);
                        Skilltron.app.AppHelper.fire("eduflow:lessonloaded", activityData);
                    }

                    // if (Heuristix.support.os.desktop) {
                    //     var listingEl = me.refs.topicsScrollContainer;
                    //     if (!me.state.desktopScroller) {
                    //         var desktopScroller = new Skilltron.util.Scroller(listingEl);
                    //         me.setState({
                    //             desktopScroller: desktopScroller
                    //         }, function () {
                    //             desktopScroller.render();
                    //         });
                    //     }
                    // }
                });
            }
        });
        getLessonPlanningDetails.submitRequest({
            beforeOfflinePersistence: function (responseText) {
                var lessonTopicsDetails = JSON.parse(responseText);
                var topicsData = lessonTopicsDetails.topics, topics = [];
                topicsData.forEach(function (topicData) {
                    topics.push(new Skilltron.model.LearnerTopic(topicData));
                });
                me.compareWithExisting(topics, serviceUrl);
            }
        });
    },

    compareWithExisting: function (latestTopics, storageKey) {
        var topicsToPersist;
        var persistKey = "{0}-lesson-{1}".format(this.props.user.userId, this.props.lessonObject.lessonId);
        if (Skilltron.app.NativeAppHelper.isNativeApp() && !Skilltron.app.NativeAppHelper.isiOSApp()) {
            var existingData = Skilltron.app.NativeAppHelper.getOfflineData(this.props.user.userName, storageKey);
            if (existingData !== "") {
                var lessonTopicsDetails = JSON.parse(existingData);
                var existingTopicsData = lessonTopicsDetails.topics, existingTopics = [], existingIds = [],
                    newTopicItems = [];
                existingTopicsData.forEach(function (existingTopic) {
                    existingTopic.topicItems.forEach(function (topicItem) {
                        existingIds.push(topicItem.topicItemId);
                    });
                });

                latestTopics.forEach(function (latestTopic) {
                    latestTopic.topicItems.forEach(function (topicItem) {
                        if (topicItem.topicItemObject && !existingIds.contains(topicItem.topicItemId)) {
                            newTopicItems.push(topicItem);
                        }
                    });
                }, this);
                var pendingTopicItems = Skilltron.app.AppHelper.retrieveTopicItemsForSync(persistKey);
                var pendingTopicItemsObject = [];
                pendingTopicItems.forEach(function (topicItem) {
                    pendingTopicItemsObject.push(new Skilltron.model.LearnerTopicItem(topicItem));
                });
                topicsToPersist = pendingTopicItemsObject.concat(newTopicItems);
                if (topicsToPersist && topicsToPersist.length > 0) {
                    Skilltron.app.AppHelper.persistTopicItemsToSync(persistKey, topicsToPersist); //persisted to maintain incremental items across lesson access.
                    Skilltron.app.AppHelper.fire("eduflow:newLessonContentAvailable", topicsToPersist);
                }
            }
        }
    },

    updateTopicInLocalCollection: function (updatedTopic) {
        var topics = this.state.topicCollection;
        var topicIndex = topics.findIndex(function (topicItem) {
            return topicItem.topicId == updatedTopic.topicId;
        });
        if (topicIndex === -1) {
            return;
        }
        topics[topicIndex] = updatedTopic;

        this.setState({
            topicCollection: topics
        });
    },

    updateActivityInfoOnTopic: function (topicId, activityToUpdate, activityInfo, onComplete) {
        var topics = this.state.topicCollection;
        if (activityInfo) {
            activityToUpdate.setVolume(activityInfo.activityVolume);
            if (activityInfo.metaInformation) {
                activityToUpdate.setMetaInformation(activityInfo.metaInformation);
            }
            // } else {
            //     activityToUpdate.setVolume(activityVolume);
        }

        this.setState({
            topicCollection: topics
        }, function () {
            onComplete();
        });
    },
    setActivityCompletedForLearner: function (activityToUpdate, callBack) {
        if (activityToUpdate) {
            activityToUpdate.setCompleted();
        }
        if (callBack) {
            callBack();
        }
    },

    getAnalyticsForBatch: function (e, analyticsViewState) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.analytics.fetchInProgress")
        });

        var me = this, isStudentAnalytics = (analyticsViewState === 1);
        var getAnalyticsForBatch = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getBatchAnalytics/{0}/{1}"
                .format(me.props.courseData.courseId, me.props.lessonObject.lessonId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var analyticsData = JSON.parse(responseText);
                var batchInfo = [];
                if (isStudentAnalytics && !me.props.user.canCreateLessonsAndPlans()) {
                    var sharedBatchIdCollection = me.state.batchCollection.map(function (batch) {
                        return batch.batchId
                    });
                    analyticsData = analyticsData.filter(function (batch) {
                        return (sharedBatchIdCollection.contains(batch.batchId));
                    });
                }
                analyticsData.forEach(function (batch) {
                    batchInfo.push(new Skilltron.model.BatchAnalytics(batch));
                });
                if (analyticsData.length === 0) {
                    //to-do ramesh need to handle this use-case
                    console.log("No batches shared with this user");
                }
                me.setState({
                    analyticsData: batchInfo,
                    analyticsViewState: analyticsViewState
                });
                me.props.onAnalyticsDisplayed(analyticsViewState);
            }
        });
        getAnalyticsForBatch.submitRequest();
    },

    removeAnalyticsView: function () {
        this.setState({
            analyticsData: null,
            analyticsViewState: 0
        });
        this.props.onAnalyticsRemoved();
    },

    showPrintSystemDialog: function () {
        window.print();
    },

    searchActivityDatabyActivityId: function (activityId) {
        var activityData, topicId;
        this.state.topicCollection.every(function (topicItem) {
            activityData = topicItem.topicItems.find(function (activityObject) {
                return activityObject.topicItemId === activityId;
            });
            if (activityData) {// for breaking loop
                topicId = topicItem.topicId;
                return false;
            }
            return true;
        });
        // creating new copy so that manipulating original topicItem is avoided
        var activityAndTopicDetails = Utils.extend({}, activityData);
        activityAndTopicDetails.topicId = topicId;
        return activityAndTopicDetails;
    },

    checkAndUpdateCurrentLiveClassId: function (liveSessions) {
        if (!liveSessions || liveSessions.length === 0) {
            return;
        }

        var liveSessionObject = liveSessions[0]; // Showing only 1 session for now
        if (liveSessionObject && liveSessionObject.liveSessionId) {
            this.setState({
                currentLiveSessionId: liveSessionObject.liveSessionId
            });
        }
    },

    checkAndRemoveCurrentLiveClassId: function (endedSessions) {
        if (!endedSessions || endedSessions.length === 0) {
            return;
        }

        var endedSessionObject = endedSessions[0]; // Showing only 1 session for now
        if (endedSessionObject && endedSessionObject.liveSessionId === this.state.currentLiveSessionId) {
            this.setState({
                currentLiveSessionId: 0
            });
        }
    },

    fetchAndDisplayLessonExecutionSummary: function (e) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.fetchInProgress")
        });
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getLessonExecutionForTeacher/{0}/{1}".format(this.props.courseData.courseId, this.props.lessonObject.lessonId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var lessonExecutionSummary = JSON.parse(response);

                lessonExecutionSummary.forEach(function (topic) {
                    var topicExecutionSummaryModel = [];
                    topic.topicExecutionData.forEach(function (batch) {
                        topicExecutionSummaryModel.push(new Skilltron.model.BatchAnalytics(batch));
                    });
                    var currentTopicId = topic.topicId;
                    var selectedTopic = me.state.topicCollection.find(function (topicItem) {
                        return topicItem.topicId === currentTopicId;
                    });
                    selectedTopic.setTopicExecutionSummary(topicExecutionSummaryModel);
                });
                if (!Heuristix.support.isMobilePhone()) {
                    me.setState({isDeliveryDataPresent: true});
                }
            }
        });
        saveOperation.submitRequest();
    },

    getLessonPlanReport: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.getLessonPlanReportInProgress")});

        var topicCollection = this.state.topicCollection.map(function (topicItem) {
            var activityCollection = [], topic = Utils.extend({}, topicItem);
            topic.topicItems.forEach(function (topicPlanItem, i) {
                var item = Utils.extend({}, topicPlanItem);
                if (item.topicItemObject) {
                    item.topicItem = item.topicItemObject;
                    if (item.isTopicItemClass()) {
                        item.topicItem.classDescription = item.topicItem.className;
                    }
                    activityCollection.push(item);
                }
            });
            topic.topicItems = activityCollection;
            return topic;
        });

        var lessonPlanMetaData = {
            lessonName: this.props.lessonObject.lessonName,
            courseName: this.props.courseData.name,
            programName: this.props.program.name,
            topicCollection: topicCollection
        }
        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/generateLessonPlanReport"),
            parameterString: JSON.stringify(lessonPlanMetaData),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();

                var fileData = [data];
                var fileName = "{0} - {1} - LessonPlan.docx".format(lessonPlanMetaData.courseName, lessonPlanMetaData.lessonName);
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.wordprocessingml.document");
            }
        });
        saveOperation.submitRequest({responseType: "arraybuffer"});
    },

    updateActivityCompletionData: function (topicItemId, batchId) {
        // since topic id was not present in assignment activity context
        // updating activity level analytics for all topics
        this.state.topicCollection.forEach(function (topicItem) {
            topicItem.updateActivityCompletionDataLocally(batchId, topicItemId);
        });
        this.setState({});
    }
});
