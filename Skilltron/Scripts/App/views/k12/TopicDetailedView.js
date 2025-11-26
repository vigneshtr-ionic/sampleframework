Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.TopicDetailedView = React.createClass({
    mixins: [SortableMixin],

    isUserScrolling: false,// used for trigerring scroll events from this topic to all other topics
    sortableOptions: {
        handle: ".move-icon",
        disabled: false,
        model: "topicItems",
        ghostClass: 'reorder-ghost', // TODO: Not correctly done as of now
        ref: "topic-listing",
        forceFallback: Heuristix.BrowserDetect.isFirefox()
    },

    propsType: {
        topicItems: React.PropTypes.array, // maintained for sortable mixin
        courseId: React.PropTypes.number,
        lesson: React.PropTypes.number,
        topic: React.PropTypes.object.isRequired,
        inAddActivityMode: React.PropTypes.bool,
        activityTypeToAdd: React.PropTypes.number,
        onAddActivityForCurrentTopic: React.PropTypes.func,
        onAddClassForCurrentTopic: React.PropTypes.func,
        onTopicItemReorder: React.PropTypes.func,
        onDeleteCurrentTopic: React.PropTypes.func,
        onUpdateTopicName: React.PropTypes.func,
        onSaveObjective: React.PropTypes.func,
        onSaveResource: React.PropTypes.func,
        onClassLaunch: React.PropTypes.func,
        batchCollection: React.PropTypes.array,
        onActivitySelection: React.PropTypes.func,
        onClassSelection: React.PropTypes.func,
        onActivityAdded: React.PropTypes.func,
        onClassAdded: React.PropTypes.func,
        onTopicItemRemove: React.PropTypes.func,
        updateTopicExecutionSummary: React.PropTypes.func,
        analyticsViewState: React.PropTypes.number,
        topicAnalyticsData: React.PropTypes.array,
        topicNumberPrefix: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        isTeacher: React.PropTypes.bool,
        deliveryModel: React.PropTypes.number,
        currentLiveSessionId: React.PropTypes.number,
        onViewAnalytics: React.PropTypes.func,
        onDeleteObjective: React.PropTypes.func,
        onDeleteResource: React.PropTypes.func,
        isDeliveryDataPresent: React.PropTypes.bool,
        onBatchScroll: React.PropTypes.func,
        onClickToDeliverAction: React.PropTypes.func,
        onActivityLaunch:React.PropTypes.func,
        onActivityReset:React.PropTypes.func,
        onLiveClassSchedule:React.PropTypes.func,
        onUnLaunchActivity: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            batchCollection: [],
            inAddActivityMode: false,
            activityTypeToAdd: null,
            onAddActivityForCurrentTopic: Utils.emptyFn,
            onAddClassForCurrentTopic: Utils.emptyFn,
            onTopicItemReorder: Utils.emptyFn,
            onDeleteCurrentTopic: Utils.emptyFn,
            onUpdateTopicName: Utils.emptyFn,
            onSaveObjective: Utils.emptyFn,
            onSaveResource: Utils.emptyFn,
            onClassLaunch: Utils.emptyFn,
            onActivitySelection: Utils.emptyFn,
            onClassSelection: Utils.emptyFn,
            onActivityAdded: Utils.emptyFn,
            onClassAdded: Utils.emptyFn,
            onTopicItemRemove: Utils.emptyFn,
            updateTopicExecutionSummary: Utils.emptyFn,
            analyticsViewState: 0, // 0 - Normal mode, 1/2 - Analytics mode
            topicAnalyticsData: [],
            topicNumberPrefix: "1",
            viewState: 1, // 1 - display deliver overlay 2 - display launchButtons 3 - display analytics for batches, 4- display session analytics
            deleteConfirmationVisible: false,
            isTeacher: false,
            topicItems: [],
            currentLiveSessionId: 0,
            onViewAnalytics: Utils.emptyFn,
            onDeleteObjective: Utils.emptyFn,
            onDeleteResource: Utils.emptyFn,
            isDeliveryDataPresent: false,
            onBatchScroll: Utils.emptyFn,
            onClickToDeliverAction: Utils.emptyFn,
            onActivityLaunch:Utils.emptyFn,
            onActivityReset:Utils.emptyFn,
            onLiveClassSchedule:Utils.emptyFn,
            onUnLaunchActivity: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var classCount = 0;
        // if user can personalize topic then set class count appropriately
        if (this.props.user.canCreateLessonsAndPlans() || this.props.user.canPersonalizeLessonPlans()) {
            classCount = this.props.topic.getTopicItemClassContainerNumber();
        }
        return {
            textInput: "",
            resourceTextInput: "",
            editModeForClass: false,
            editModeForTopic: false,
            deleteMode: false,
            reorderMode: false,
            editItemsMode: false,
            displayObjectiveAddition: false,
            displayResourceAddition: false,
            objectiveVisible: false,
            topicExecutionSummary: null,
            launchIdentifierObject: null,
            canViewAdditionOverlay: true,
            deliverIndicatorsForItem: [],
            activitySelectionClickHandler: null,
            classCount: classCount,
            tempTopicItemListing: [],
            showUnScheduleConfirmation: false
        };
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.state.reorderMode) {
            this.setState({tempTopicItemListing: [].concat(nextProps.topicItems)});
        }
    },


    handleEnd: function (e) {
        var initialPosition = e.oldIndex + 1,
            newPosition = e.newIndex + 1;

        if (initialPosition === newPosition) {
            return;
        } else if (initialPosition < newPosition) {
            this.moveActivityDown(initialPosition, newPosition, this.props.topic.topicId);
        } else {
            this.moveActivityUp(initialPosition, newPosition, this.props.topic.topicId);
        }
    },

    render: function () {
        var dueDateSelectionForLaunch = "", scheduleDivContainer = "";
        var iAmDoneButtons = "";
        if (this.state.reorderMode || this.state.deleteMode || this.state.editItemsMode) {
            var reorderButton = "", deleteButton = "", editItemButton = "";
            if (this.state.reorderMode) {
                reorderButton = (
                    <AppButton buttonCls="summary-text text-uppercase action"
                               buttonIconCls="icon-correct"
                               buttonLabel={S.getLocaleText("lessonPlanningView.completeReorder")}
                               clickHandler={this.removeReorderMode}/>
                );
            }
            if (this.state.deleteMode) {
                deleteButton = (
                    <AppButton buttonCls="summary-text text-uppercase action"
                               buttonIconCls="icon-correct"
                               buttonLabel={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.deleteCompletion")}
                               clickHandler={this.removeDeleteMode}/>
                );
            }
            if (this.state.editItemsMode) {
                editItemButton = (
                    <AppButton buttonCls="summary-text text-uppercase action"
                               buttonIconCls="icon-correct"
                               buttonLabel={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.editCompletion")}
                               clickHandler={this.removeEditModeForItems}/>
                );
            }
            iAmDoneButtons = (
                <div className="done-reordering">
                    {reorderButton}
                    {deleteButton}
                    {editItemButton}
                </div>
            );
        }
        var stickyHolderCls = (Heuristix.support.isMobilePhone()) ? "" : "holderCls";
        var topicDeliveryCls = "topic-delivery-container";
        var deliveryOverlay = "";
        if (this.shouldDisplayDeliverOverlay()) {
            deliveryOverlay = this.displayDeliverOverlay();
        } else {
            topicDeliveryCls += " non-flex";
        }
        return (
            <div className={"topic-container"}>
                <Sticky stickyClassName={"sticky-topic"} boundaryElement=".topic-container"
                        scrollElement=".topic-wrapper" topOffset={2} bottomOffset={0} hideOnBoundaryHit={false}
                        className={stickyHolderCls}>
                    {this.displayTopicHeader()}
                    {this.displayObjectivesContainer()}
                    {iAmDoneButtons}
                </Sticky>
                <div className={topicDeliveryCls}>
                    {this.displayTopicDetails()}
                    {deliveryOverlay}
                </div>
                {this.displayDeleteConfirmation()}
            </div>
        );
    },

    displayTopicHeader: function () {
        var topicName = this.props.topic.topicName;
        if (this.props.topic.isTopicPersonalized() && this.props.isTeacher) {
            topicName = topicName + S.getLocaleText("lessonPlanningView.lessonDetails.topicCollectionPersonalised");
        }
        return (
            <div className="topic-header">
                <div className="topic-details">
                    {(this.state.editModeForTopic) ?
                        <div className="add-topic-view">
                            <div className="summary-text">
                                <span className="double-digit-sequence">
                                    {this.props.topicNumberPrefix}
                                </span>
                            </div>
                            <SkilltronUI.util.ExpandingTextArea
                                placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.topicCreation.topicNamePlaceHolder")}
                                onChange={this.textChange}
                                focused={true}
                                value={this.props.topic.topicName}/>
                            <AppButton buttonIconCls="icon-correct"
                                       clickHandler={this.saveTopicTitle}/>
                            <AppButton buttonIconCls="icon-wrong"
                                       clickHandler={this.removeEditModeForTopic}/>
                        </div>
                        :
                        <div className="summary-text">
                            <div className="double-digit-sequence">
                                {this.props.topicNumberPrefix}
                            </div>
                            {topicName}
                        </div>
                    }
                </div>
                {this.displaySetOrViewObjectiveTitle()}
                {this.displayMoreOptions()}
            </div>
        );
    },
    displayDeliverOverlay: function () {
        return (
            <div className="deliver-overlay">
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="full-height" onClick={this.props.onClickToDeliverAction}>
                        <SkilltronUI.util.EmptyDataView
                            displayMsg={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.deliverTheTopic")}
                            iconCls="icon-deliver"/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            </div>
        );
    },

    shouldDisplayDeliverOverlay: function () {
        var toAllowUser = this.props.user.canDeliverLessons() || this.props.user.canUploadStudentAttendance();
        return (!this.props.isDeliveryDataPresent && toAllowUser && this.props.batchCollection.length > 0 &&
            this.props.analyticsViewState === 0 && !Heuristix.support.isMobilePhone() && this.props.topic.topicItems.length > 0);
    },

    displaySetOrViewObjectiveTitle: function () {
        var canAddEdit = this.props.lesson.isMasterLesson ?
            this.props.user.canCreateMasterLessonsAndPlans() : this.props.user.canCreateLessonsAndPlans();
        if (this.props.analyticsViewState !== 0 || (!canAddEdit && (this.props.topic.objectives.length === 0 && this.props.topic.teacherResources.length === 0))) {
            return;
        }
        var objectiveTitle = (canAddEdit) ? S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.objectiveTitleSet") : S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.objectiveTitleView");
        if (!this.props.isTeacher) {
            objectiveTitle = "View objectives";
        }
        return (
            <AppButton buttonCls="objectives-button hidden-xs" buttonLabel={objectiveTitle}
                       buttonIconCls="icon-objectives" clickHandler={this.toggleObjectiveContainer}>
                <AppIcon ctrCls="small-dropdown-icon" iconCls="icon-dropdown"/>
            </AppButton>);
    },

    toggleObjectiveContainer: function () {
        this.setState({objectiveVisible: !this.state.objectiveVisible})
    },


    displayObjectivesContainer: function () {
        if (this.props.analyticsViewState !== 0 || !this.state.objectiveVisible) {
            return;
        }
        var canManageObjectiveResource = this.props.lesson.isMasterLesson ?
            this.props.user.canCreateMasterLessonsAndPlans() : this.props.user.canCreateLessonsAndPlans();
        return (
            <SkilltronUI.view.ObjectiveResourcesView topic={this.props.topic}
                                                     onDeleteResource={this.props.onDeleteResource}
                                                     onDeleteObjective={this.props.onDeleteObjective}
                                                     onSaveResource={this.props.onSaveResource}
                                                     onSaveObjective={this.props.onSaveObjective}
                                                     canManageObjectiveResource={canManageObjectiveResource}/>
        );
    },


    calculateDeliverElements: function (topicItem) {
        var toAllowUser = this.props.user.canDeliverLessons() || this.props.user.canUploadStudentAttendance();
        if (!toAllowUser && this.props.analyticsViewState === 0 || Heuristix.support.isMobilePhone()) {
            return "";
        }

        var buttons = [];
        if (this.props.analyticsViewState !== 0) { // displaying analytics
            buttons = this.displayAnalyticsForBatch(topicItem);
        } else { // dispalying launch Buttons
            buttons = this.displayDeliverSectionForBatch(topicItem);
        }
        if (buttons.length === 0) {
            if (!this.isOnlineEducationUsecase() && topicItem.isTopicItemClass() && topicItem.isTopicItemClassContainerHeader()) {
                return (
                    <div className={"delivery-element special-class-header"}>
                        <div className="summary-text">{topicItem.getTopicItemClassTitle()}</div>
                    </div>
                )
            } else {
                return "";
            }
        }

        var specialClassCss = "";
        if (!this.isOnlineEducationUsecase() && topicItem.isTopicItemClass()) {
            specialClassCss = "special-class";
        }

        return (
            <div className={"delivery-element " + specialClassCss}>
                {buttons}
            </div>
        );
    },

    getTopicItemAnalyticsInfo: function (batchId, planItemId) {
        var analyticsSummaryForBatch = this.props.topicAnalyticsData.find(function (item) {
            return item.batchId === batchId;
        });

        var topicItemAnalyticsDetails = analyticsSummaryForBatch.topicItems;
        var itemAnalyticsInfo = topicItemAnalyticsDetails.find(function (topicItemAnalyticsInfo) {
            return topicItemAnalyticsInfo.planItemId === planItemId;
        });
        return itemAnalyticsInfo;
    },

    displayAnalyticsForBatch: function (topicItem) {
        var analyticsButton = [];
        this.props.topicAnalyticsData.map(function (batchItem, i) {
            if (!batchItem.isBatchShown()) {
                return;
            }
            var item = this.getTopicItemAnalyticsInfo(batchItem.batchId, topicItem.planItemId),
                launchIdentifierObject = {
                    batchId: batchItem.batchId,
                    topicItem: topicItem
                };
            if (!item) {
                //to-do need to check this
                return;
            }
            var itemKey = "{0}-{1}".format(item.planItemId, i), tickCrossIconCls = "icon-wrong",
                backgroundColor = "red-background";
            if (item.isLaunched) {
                tickCrossIconCls = "icon-correct";
                backgroundColor = "green-background";
            }
            if (topicItem.topicItemType !== Skilltron.model.TopicItem.TopicItemTypes.INCLASSACTIVITY) {
                if (topicItem.isLiveClass()) {
                    var isLiveClassPrepared = (item.itemMetaData.preparedDates && item.itemMetaData.preparedDates.length > 0);
                    if (item.isLaunched) {
                        backgroundColor = (isLiveClassPrepared) ? "green-background" : "orange-background";
                        tickCrossIconCls = (isLiveClassPrepared) ? tickCrossIconCls : "icon-amber";
                    } else if (isLiveClassPrepared) {
                        tickCrossIconCls = "icon-amber";
                        backgroundColor = "orange-background";
                    }
                    analyticsButton.push(
                        <div className={"batch-level-indicator " + backgroundColor} key={itemKey}>
                            <span className={"rounded-icon"}><AppIcon iconCls={tickCrossIconCls}/></span>
                            <SkilltronUI.view.BatchLevelWhiteboardActivityLaunchIndicator
                                launchIdentifierObject={launchIdentifierObject}
                                topicItemAnalyticsData={item}
                                isAnalyticsViewEnabled={true}
                                analyticsViewState={this.props.analyticsViewState}
                                onLaunch={this.displayDatePickerForActivityLaunch}/>
                        </div>);

                } else {
                    analyticsButton.push(
                        <div className={"batch-level-indicator " + backgroundColor} key={itemKey}>
                            <span className={"rounded-icon"}><AppIcon iconCls={tickCrossIconCls}/></span>
                            <SkilltronUI.view.BatchLevelActivityLaunchIndicator
                                launchIdentifierObject={launchIdentifierObject}
                                totalCount={batchItem.size}
                                topicItemAnalyticsData={item}
                                identifier={itemKey}
                                isAnalyticsViewEnabled={true}
                                analyticsViewState={this.props.analyticsViewState}
                                onUnLaunchActivity={this.proceedToUnlaunch}
                                onLaunch={this.displayDatePickerForActivityLaunch}/>
                        </div>);
                }


            } else {
                if (item.isLaunched && !item.isCompleted && this.props.analyticsViewState === 2) {
                    tickCrossIconCls = "icon-amber";
                    backgroundColor = "orange-background";
                }
                analyticsButton.push(
                    <div className={"batch-level-indicator " + backgroundColor} key={itemKey}>
                        <span className={"rounded-icon"}><AppIcon iconCls={tickCrossIconCls}/></span>
                        <SkilltronUI.view.BatchLevelInclassActivityLaunchIndicator
                            launchIdentifierObject={launchIdentifierObject}
                            topicItemAnalyticsData={item}
                            isAnalyticsViewEnabled={true}
                            totalCount={batchItem.size}
                            onLaunch={this.launchActivityInclass}
                            identifier={itemKey}
                            analyticsViewState={this.props.analyticsViewState}/>
                    </div>
                )
            }

        }, this);

        return analyticsButton;
    },
    proceedToUnlaunch:function (batchId,planItemId,activityId) {
        Skilltron.app.AppHelper.showLoadingMask({text: "Unlaunching Activity..."});
        var me = this;
        var unLaunchingActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/unLaunchActivity/{0}/{1}/{2}"
                .format(activityId, planItemId, batchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var topicExecutionSummary = me.props.topic.topicExecutionSummary;
                var executionInfo = me.props.topic.getTopicItemExecutionInfo(batchId, planItemId);
                executionInfo.isLaunched = false; // Mark this as unLaunchActivity
                me.props.topic.setTopicExecutionSummary(topicExecutionSummary);
                me.props.onUnLaunchActivity(me.props.topic);
            }
        });
        unLaunchingActivityOperation.submitRequest();
    },

    calculateActivityAnalytics: function (launchIdentifierObject) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.activityLevelAnalyticsInProgress")});
        var me = this;
        var getActivityLevelAnalytics = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getActivityBatchLevelAnalytics/{0}/{1}/{2}"
                .format(launchIdentifierObject.topicItem.topicItemObject.activityId, launchIdentifierObject.topicItem.planItemId, launchIdentifierObject.batchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var activityAnalyticsObject = JSON.parse(response);
                Skilltron.app.AppHelper.hideLoadingMask();
                var activityInfo = {
                    activityInfo: activityAnalyticsObject,
                    activityTitle: launchIdentifierObject.topicItem.topicItemObject.name,
                    activityId: launchIdentifierObject.topicItem.topicItemId,
                    batchName: launchIdentifierObject.batchName,
                    activityType: launchIdentifierObject.topicItem.topicItemObject.activityType
                };
                me.props.onActivityLevelAnalytics(activityInfo);
            }
        });
        getActivityLevelAnalytics.submitRequest();
    },

    displayDeliverSectionForBatch: function (topicItem) {
        var launchButtons = [];
        this.props.batchCollection.map(function (batchItem, i) {
            var item = this.props.topic.getTopicItemExecutionInfo(batchItem.batchId, topicItem.planItemId),
                launchIdentifierObject = {
                    batchId: batchItem.batchId,
                    batchName: batchItem.batchName,
                    topicItem: topicItem
                };
            if (!item) {
                return;
            }
            var itemKey = "{0}-{1}".format(item.planItemId, i);

            if (topicItem.topicItemType !== Skilltron.model.TopicItem.TopicItemTypes.INCLASSACTIVITY) {
                if (topicItem.isLiveClass()) {
                    if (this.isOnlineEducationUsecase()) {

                        launchButtons.push(
                            <SkilltronUI.view.BatchLevelOnlineLiveClassLaunchIndicator
                                launchIdentifierObject={launchIdentifierObject}
                                key={itemKey} user={this.props.user}
                                analyticsViewState={this.props.analyticsViewState}
                                topicItemAnalyticsData={item}
                                onSchedule={this.displaySchedulePickerForLiveClass}
                                onLaunch={this.displayDatePickerForActivityLaunch}
                                onUnSchedule={this.displayUnscheduleConfirmation}
                                onViewAnalytics={this.displaySessionAnalytics}/>);
                    } else {
                        launchButtons.push(
                            <SkilltronUI.view.BatchLevelWhiteboardActivityLaunchIndicator
                                launchIdentifierObject={launchIdentifierObject}
                                key={itemKey}
                                analyticsViewState={this.props.analyticsViewState}
                                topicItemAnalyticsData={item}
                                onLaunch={this.displayDatePickerForActivityLaunch}/>);
                    }
                } else {
                    launchButtons.push(
                        <SkilltronUI.view.BatchLevelActivityLaunchIndicator
                            launchIdentifierObject={launchIdentifierObject}
                            key={itemKey}
                            totalCount={batchItem.size}
                            analyticsViewState={this.props.analyticsViewState}
                            identifier={itemKey}
                            topicItemAnalyticsData={item}
                            onProgressbarClick={this.calculateActivityAnalytics}
                            onLaunch={this.displayDatePickerForActivityLaunch}
                            onUnLaunchActivity={this.proceedToUnlaunch}
                            onDueDateReset={this.displayDatePickerForResettingActivityDates}/>);
                }
            } else {
                launchButtons.push(
                    <SkilltronUI.view.BatchLevelInclassActivityLaunchIndicator
                        launchIdentifierObject={launchIdentifierObject}
                        key={itemKey}
                        identifier={itemKey}
                        topicItemAnalyticsData={item}
                        analyticsViewState={this.props.analyticsViewState}
                        onLaunch={this.launchActivityInclass}/>);
            }
        }, this);
        return launchButtons;
    },

    launchClass: function (e, launchIdentifierObject) {
        //TODO need to rewrite below flow
        if (launchIdentifierObject.isStartMode) {
            var topicExecutionSummary = this.props.topic.topicExecutionSummary;
            var executionInfo = this.props.topic.getTopicItemExecutionInfo(launchIdentifierObject.batchId, launchIdentifierObject.topicItem.planItemId);
            executionInfo.isLaunched = true; // Mark this as launched
            executionInfo.launchedOn = moment(); // setting today as launch date
            this.props.updateTopicExecutionSummary(this.props.topic.topicId, topicExecutionSummary);
        }

        this.props.onClassLaunch(launchIdentifierObject, this.props.topic.topicId);
    },

    displayTopicDetails: function () {
        /*var toRender = [], displayAddActivity = this.props.displayAddActivity;
         toRender = this.renderTopicItems();*/
        var toAllowUser = this.props.user.canDeliverLessons() || this.props.user.canUploadStudentAttendance();
        var batchCount = 0;
        if (toAllowUser) {
            batchCount = this.props.batchCollection.length;
        }

        var deliverContainer = (this.props.isTeacher && toAllowUser) ? (
            <div className={"deliver-header hidden-xs column-{0}".format(batchCount)}>
                <AppIcon iconCls="icon-deliver"/>
                <div
                    className="summary-text text-uppercase">{S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.deliverText")}</div>
            </div>
        ) : "";
        var planContainer = (this.props.isTeacher && this.props.analyticsViewState === 0) ? (
            <div className="topic-heading-plan-container hidden-xs">
                <div className={"plan-container column-{0}".format(batchCount)}>
                    <AppIcon iconCls="icon-plan"/>
                    <div
                        className="summary-text text-uppercase">{S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.planText")}</div>
                </div>
                {deliverContainer}
            </div>
        ) : "";

        var isNeedOuterScroll = (this.props.topicItems.length === 1 && this.isOnlineEducationUsecase());
        var batchScrollMethod = (isNeedOuterScroll) ? this.onBatchScroll : Utils.emptyFn;
        var singleTopicCls = (isNeedOuterScroll) ? " single-topic" : "";
        var activityListCss = "topic-view-items scroll {0} {1}".format((this.props.isDeliveryDataPresent) ? "hide-activity-details" : "", (this.props.analyticsViewState === 0 && this.props.batchCollection.length === 1) ? "single-batch" : " ");
        var activityOverlayListCss = "topic-view-items absolute-position {0}".format((this.props.analyticsViewState === 0) ? (this.props.batchCollection.length === 1) ? "single-batch" : "" : (this.props.topicAnalyticsData.length === 1) ? "analytics single-batch" : "analytics");
        return (
            <div className={"topic-view " + singleTopicCls}  ref="topic-listing-container" onScroll={batchScrollMethod}
                 onMouseOver={this.updateScrollingParams} onClick={this.updateScrollingParams}
                 onTouchMove={this.updateScrollingParams} onTouchStart={this.updateScrollingParams}>

                <div className="table-wrapper ">
                    <ul className={activityListCss + singleTopicCls} ref="topic-listing" onScroll={this.onBatchScroll}
                        onMouseOver={this.updateScrollingParams} onClick={this.updateScrollingParams}
                        onTouchMove={this.updateScrollingParams} onTouchStart={this.updateScrollingParams}>
                        {this.renderTopicItems(true)}
                    </ul>
                    {
                        (this.props.isDeliveryDataPresent || this.props.analyticsViewState !== 0) &&
                        <ul className={activityOverlayListCss}>
                            {this.renderTopicItems(false)}
                        </ul>
                    }
                </div>
                <ul className="topic-view-items addition-overlay hidden-xs">
                    {this.additionOverlayView()}
                </ul>
            </div>
        );
    },
    onBatchScroll: function (e) {
        if (this.isUserScrolling) {
            this.props.onBatchScroll(e.currentTarget.scrollLeft, this.props.topic.topicId);
        }
    },
    updateBatchScrollValue: function (scrollValue) {
        this.isUserScrolling = false;
        this.refs["topic-listing"].scrollLeft = scrollValue;
        this.refs["topic-listing-container"].scrollLeft = scrollValue;
    },
    updateScrollingParams: function () {
        this.isUserScrolling = true;
    },
    enablePersonalizeModeForTopic: function () {
        var classCount = this.props.topic.getTopicItemClassContainerNumber();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.allowPersonaliseInProgress")});
        var me = this;
        var personlizeTopicOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/personlizeTopic/{0}/{1}"
                .format(this.props.lesson.lessonId, this.props.topic.topicId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.topic.setTopicAsPersonalized();
                me.props.onTopicPersonalized(me.props.topic);
                me.setState({classCount: classCount});
            }
        });
        personlizeTopicOperation.submitRequest();
    },

    renderTopicItems: function (displayBatchLevelIndicators) {
        var toRender = [];
        var analyticsCls = (this.props.analyticsViewState !== 0) ? (this.props.topicAnalyticsData.length === 1) ? "analytics-row single-batch" : "analytics-row" : "";
        if (this.props.topic.topicItems.length === 0) {
            this.state.canViewAdditionOverlay = true;
        }
        this.props.topicItems.forEach(function (topicItem, i) {
            var key = "{0}-{1}-{2}".format(this.props.topic.topicId, topicItem.topicItemId, i);

            if (this.isOnlineEducationUsecase()) {
                if (topicItem.isTopicItemClassContainerHeader() || topicItem.isTopicItemClassContainerButton()) {
                    return;
                }
            }

            if (topicItem.isTopicItemClass()) {
                if (topicItem.isTopicItemClassContainerHeader()) {
                    toRender.push(
                        <li className={"special-class-header " + analyticsCls} key={i}>
                            <div className="summary-text">{topicItem.getTopicItemClassTitle()}</div>
                        </li>);
                    return toRender;
                } else if (topicItem.isTopicItemClassContainerButton()) {
                    var canAddItemsToTopic = this.props.lesson.isMasterLesson ?
                        this.props.user.canCreateMasterLessonsAndPlans() : this.props.user.canCreateLessonsAndPlans();
                    if (this.props.analyticsViewState === 0 && (canAddItemsToTopic || this.props.topic.isTopicPersonalized())) {
                        var liveClassButtonLabel = this.calculateInClassButtonLabelBasedOnDeliveryModel();
                        var inClassActivityButton = "";
                        if (!this.isOnlineEducationUsecase()) {
                            inClassActivityButton = (
                                <AppButton buttonIconCls="icon-activities"
                                           buttonLabel={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addInClassActivity")}
                                           buttonData={topicItem.getTopicItemClassTitle()}
                                           clickHandler={this.addInClassActivityForCurrentTopic}/>
                            )
                        }
                        toRender.push(
                            <li className={"topic-view-items special-class-header special-class-footer hidden-xs " + analyticsCls}
                                key={i}>
                                <div className="topic-addition-container">
                                    <div className="topic-addition-overlay">
                                        {inClassActivityButton}
                                        <AppButton buttonIconCls="icon-whiteboard" buttonLabel={liveClassButtonLabel}
                                                   buttonData={topicItem.getTopicItemClassTitle()}
                                                   clickHandler={this.addClassForCurrentTopic}/>
                                    </div>
                                </div>
                            </li>
                        );
                        return toRender;
                    } else {
                        return;
                    }

                }

            }

            // to-do is this right approach?
            this.state.canViewAdditionOverlay = !topicItem.isEditMode();

            if (this.props.isTeacher) {
                var onClickHandler = (this.props.analyticsViewState === 0 && !topicItem.isEditMode()) ? this.onTopicItemSelection : Utils.emptyFn;
                var specialClassCls = !this.isOnlineEducationUsecase() ? topicItem.isTopicItemClass() ? "special-class " : "" : (topicItem.isLiveClass()) ? "online-live-class " : "";
                var batchLevelIndicators = "";
                if (displayBatchLevelIndicators) {
                    batchLevelIndicators = this.calculateDeliverElements(topicItem);
                }
                var bottomSeperator = "";
                if (specialClassCls === "special-class ") {
                    bottomSeperator = (<div className="class-bottom-seperator"/>);
                }


                var showUnScheduleConfirmation = false, unScheduleBatchName = "";
                // displaying unscheduling overlay only for topicItems which are fixed in position
                if (!displayBatchLevelIndicators && this.state.launchIdentifierObject !== null && this.props.analyticsViewState === 0 && this.state.showUnScheduleConfirmation && topicItem.topicItemId === this.state.launchIdentifierObject.topicItem.topicItemId) {
                    showUnScheduleConfirmation = true;
                    unScheduleBatchName = this.state.launchIdentifierObject.batchName;
                }

                toRender.push(
                    <li className={"topic-delivery-table " + specialClassCls + analyticsCls} key={key}>
                        <SkilltronUI.view.TopicPlanItem topicItem={topicItem}
                                                        topicId={this.props.topic.topicId}
                                                        key={key}
                                                        displayReorderIcon={this.state.reorderMode}
                                                        displayDeleteIcon={this.state.deleteMode}
                                                        displayEditIcon={this.state.editItemsMode}
                                                        onSaveActivity={this.saveActivity}
                                                        onSaveClass={this.saveClass}
                                                        user={this.props.user}
                                                        showUnScheduleConfirmation={showUnScheduleConfirmation}
                                                        unscheduleBatchName={unScheduleBatchName}
                                                        onUnScheduleLiveClass={this.unScheduleLiveClass}
                                                        onCancelUnSchdule={this.cancelUnSchedule}
                                                        onTopicItemRemove={this.removeTopicItemFromTopic}
                                                        onTopicItemSelection={onClickHandler}
                                                        deliverIndicatorsListing={this.state.deliverIndicatorsForItem}
                                                        isTopicPersonalized={this.props.topic.isTopicPersonalized()}
                                                        deliveryModel={this.props.deliveryModel}
                                                        clickable={this.props.analyticsViewState === 0}/>
                        {bottomSeperator}
                        {batchLevelIndicators}
                    </li>);
            } else {
                if(!topicItem.isTopicItemAvailableToStudent()){
                    return ;
                }
                var specialClassCss = !this.isOnlineEducationUsecase() ? topicItem.isTopicItemClass() ? "special-class " : "" : (topicItem.isLiveClass()) ? "online-live-class " : "";
                var topicItemClickHandler = this.onTopicItemSelection, onLineTopicItemScheduledLiveClassCss = "";
                if (!this.isOnlineEducationUsecase() && !topicItem.isLiveClassLaunched()) {
                    // if live class not launched and delivery model is not online then ignore live class
                    return;
                }
                if (this.isOnlineEducationUsecase() && !topicItem.isLiveClassLaunched()) {
                    //check if live class is unscheduled
                    if(!topicItem.topicItemObject.isSchedulingDataPresent()){
                        return ;
                    }
                    topicItemClickHandler = Utils.emptyFn;
                    onLineTopicItemScheduledLiveClassCss = "disable-hover";
                }

                var isCurrentClassLive = (this.props.currentLiveSessionId !== 0 && topicItem.isLiveClass() &&
                    topicItem.topicItemObject.getLiveSessionId() === this.props.currentLiveSessionId);
                if (isCurrentClassLive && !this.props.user.canAttendLiveClasses()) {
                    topicItemClickHandler = Skilltron.view.LiveClassOperations.showLackOfPermissionForLiveClass;
                }

                var bottomSeperator = "";
                if (specialClassCss === "special-class ") {
                    bottomSeperator = (<div className="class-bottom-seperator"/>);
                }

                toRender.push(
                    <li className={"topic-delivery-table " + specialClassCss + onLineTopicItemScheduledLiveClassCss}
                        key={i}>
                        <SkilltronUI.view.LearnerTopicPlanItem topicItem={topicItem}
                                                               topicId={this.props.topic.topicId}
                                                               isLiveNow={isCurrentClassLive}
                                                               key={key}
                                                               user={this.props.user}
                                                               deliveryModel={this.props.deliveryModel}
                                                               onTopicItemSelection={topicItemClickHandler}/>
                        {bottomSeperator}
                    </li>);
            }
        }, this);
        return toRender;
    },

    displayMoreOptions: function () {
        var canManipulateTopics = this.props.lesson.isMasterLesson ?
            this.props.user.canCreateMasterLessonsAndPlans() : this.props.user.canCreateLessonsAndPlans();
        if (!(canManipulateTopics || this.props.topic.isTopicPersonalized()) || this.props.analyticsViewState !== 0 || !this.props.isTeacher) { // If not teacher or in analytics mode
            return;
        }

        var liveClassButtonLabel = this.calculateInClassButtonLabelBasedOnDeliveryModel();
        var optionsItems = [];
        if (!this.props.topic.isTopicPersonalized()) {
            optionsItems.push({
                value: "editTopic",
                displayValue: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.editTopicOption"),
                iconCls: "icon-edit"
            });
            optionsItems.push({
                value: "deleteTopic",
                displayValue: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.deleteTopicOption"),
                iconCls: "icon-trash"
            });
        }

        optionsItems.push({
            value: "addActivity",
            displayValue: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addHomeActivity"),
            iconCls: "icon-home"
        });
        optionsItems.push({
            value: "addClass",
            displayValue: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addClassLiveInteraction"),
            iconCls: "icon-whiteboard"
        });
        if (!this.props.isDeliveryDataPresent) {
            //Reordering enabled only if batch level indicators are not present
            optionsItems.push({
                value: "reorderItem",
                displayValue: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.reorderItems"),
                iconCls: "icon-drag"
            });
        }
        optionsItems.push({
            value: "deleteItem",
            displayValue: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.deleteItems"),
            iconCls: "icon-trash"
        });
        optionsItems.push({
            value: "editItems",
            displayValue: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.editItems"),
            iconCls: "icon-edit"
        });

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item hidden-xs">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text text-uppercase">{dropdownItem.displayValue}</div>
                </div>);
        };
        var displayRenderer = function () {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls="icon-more"/>
                </div>
            );
        };

        var catchClickEvent = function (e) {
            e.stopPropagation();
        };

        return (
            <div onClick={catchClickEvent} className="hidden-xs">
                <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="lesson-planning-options-dropdown"
                                           valueRenderFunction={optionRenderer}
                                           displayTriggerRenderer={displayRenderer}
                                           onSelect={this.triggerModuleManipulationOption}
                                           items={optionsItems}/>
            </div>);
    },

    triggerModuleManipulationOption: function (selectedOption) {
        switch (selectedOption.value) {
            case "deleteTopic":
                this.setState({deleteConfirmationVisible: true});
                break;
            case "addActivity":
                this.addActivityForCurrentTopic();
                break;
            case "addClass":
                this.addClassForCurrentTopic();
                break;
            case "addInClassActivity":
                this.addInClassActivityForCurrentTopic();
                break;
            case "editTopic":
                this.editModeForTopic();
                break;
            case "reorderItem":
                this.setState({reorderMode: true, tempTopicItemListing: [].concat(this.props.topicItems)});
                break;
            case "deleteItem":
                this.setState({deleteMode: true});
                break;
            case "editItems":
                this.setState({editItemsMode: true});
                break;
            default:

        }
    },

    textChange: function (textInput) {
        this.setState({textInput: textInput});
    },

    additionOverlayView: function () {
        //state.canViewAdditionOverlay is used to hide additionOverlay temporarily when user adds new activity or class
        if (!(this.props.user.canCreateLessonsAndPlans() || this.props.user.canPersonalizeLessonPlans()) || !this.state.canViewAdditionOverlay || this.props.analyticsViewState !== 0) {
            return;
        }

        var liveClassButtonLabel = this.calculateInClassButtonLabelBasedOnDeliveryModel();
        var inClassActivityButton = "";
        if (!this.isOnlineEducationUsecase()) {
            inClassActivityButton = (
                <AppButton buttonIconCls="icon-activities"
                           buttonLabel={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addInClassActivity")}
                           clickHandler={this.addInClassActivityForCurrentTopic}/>
            )
        }

        var buttonsDisplay = "";
        var canAddItemsToTopic = this.props.lesson.isMasterLesson ?
            this.props.user.canCreateMasterLessonsAndPlans() : this.props.user.canCreateLessonsAndPlans();
        if (canAddItemsToTopic || this.props.topic.isTopicPersonalized()) {
            var addClassClickHandler = this.addAbstractClassContainer, addOnlineClassCls = "";
            if (this.isOnlineEducationUsecase()) {
                addClassClickHandler = this.addClassForCurrentTopic;
                addOnlineClassCls = "online-live-class"
            }
            buttonsDisplay = (
                <div className="topic-addition-overlay">
                    <AppButton buttonIconCls="icon-home"
                               buttonLabel={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addHomeActivity")}
                               clickHandler={this.addActivityForCurrentTopic}/>
                    <AppButton buttonIconCls="icon-whiteboard"
                               buttonLabel={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addClassLiveInteraction")}
                               buttonCls={addOnlineClassCls}
                               clickHandler={addClassClickHandler}/>
                </div>);
        } else if (this.props.user.canPersonalizeLessonPlans() && this.props.lesson.isMasterLesson &&
            !this.props.topic.isTopicPersonalized()) {
            buttonsDisplay = (
                <div className="topic-addition-overlay">
                    <AppButton buttonIconCls="icon-home"
                               buttonLabel={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.personaliseCurrentTopic")}
                               clickHandler={this.enablePersonalizeModeForTopic}/>
                </div>);
        }

        return (
            <div className="topic-addition-container">
                {buttonsDisplay}
            </div>
        );
    },

    calculateInClassButtonLabelBasedOnDeliveryModel: function () {
        switch (this.props.deliveryModel) {
            case Skilltron.model.Program.DeliveryModels.TEACHER_LED:
                return S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addWhiteboardLabel");
                break;
            case Skilltron.model.Program.DeliveryModels.ONE_IS_TO_ONE:
                return S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addCollaborativeWhiteboardLabel");
                break;
            case Skilltron.model.Program.DeliveryModels.ONLINE_EDU:
                return S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addLiveClass");
                break;
            default:
        }
    },

    addActivityForCurrentTopic: function () {
        this.props.onAddActivityForCurrentTopic(this.props.topic.topicId, false);
    },

    addInClassActivityForCurrentTopic: function (e, specialClassTitle) {
        this.props.onAddActivityForCurrentTopic(this.props.topic.topicId, true, specialClassTitle);
    },

    addClassForCurrentTopic: function (e, specialClassTitle) {
        //in online delivery model, add class with "" group name
        if (this.isOnlineEducationUsecase()) {
            specialClassTitle = "";
        }
        this.props.onAddClassForCurrentTopic(this.props.topic.topicId, specialClassTitle);
    },

    addAbstractClassContainer: function () {
        this.props.onAddAbstractClassContainerCurrentTopic(this.props.topic.topicId, this.state.classCount + 1);
        this.setState({classCount: this.state.classCount + 1});
    },

    editModeForTopic: function () {
        this.setState({editModeForTopic: true, textInput: this.props.topic.topicName});
    },

    removeEditModeForTopic: function () {
        this.setState({editModeForTopic: false, textInput: ""});
    },

    saveTopicTitle: function () {
        if (this.state.textInput.length === 0) {
            return;
        }
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.saveTopicInProgress")
        });

        var updatedTopicName = this.state.textInput, me = this;

        var dataToUpdate = {
            topicId: this.props.topic.topicId,
            topicName: updatedTopicName
        };
        var editTopic = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/updateTopic"),
            parameterString: JSON.stringify(dataToUpdate),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.removeEditModeForTopic();
                me.props.topic.setName(updatedTopicName);
                me.props.onUpdateTopicName(me.props.topic);
            }
        });
        editTopic.submitRequest();
    },

    removeReorderMode: function () {
        this.setState({reorderMode: false, tempTopicItemListing: []});
    },

    removeDeleteMode: function () {
        this.setState({deleteMode: false});
    },

    removeEditModeForItems: function () {
        this.setState({editItemsMode: false});
    },

    calculateSucceedingTopicPlanItemIds: function (topicItem) {
        var indexOfTopicItem = this.props.topic.topicItems.indexOf(topicItem);
        var succeedingTopicItems = this.props.topic.topicItems.slice(indexOfTopicItem + 1);
        succeedingTopicItems = succeedingTopicItems.filter(function (item) {
            return item.topicItemObject !== null;
        });
        var succeedingTopicPlanItemIds = succeedingTopicItems.map(function (item) {
            return item.planItemId;
        });
        return succeedingTopicPlanItemIds;
    },

    saveActivity: function (topicItem, activityName) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addActivityInProgress")});

        var belowActivityPlanIds = this.calculateSucceedingTopicPlanItemIds(topicItem);
        var activityObject = {
            topicId: this.props.topic.topicId,
            courseId: this.props.courseId,
            lessonId: this.props.lesson.lessonId,
            activityType: topicItem.getActivityType(), // Make this more readable
            activityName: activityName,
            itemType: topicItem.topicItemType,
            metaData: "",
            groupName: topicItem.getTopicItemClassTitle(),
            succeedingTopicItemIds: belowActivityPlanIds
        };

        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/addActivity/{0}"
                .format(this.props.topic.isTopicPersonalized())),
            parameterString: JSON.stringify(activityObject),
            callback: function (responseId) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var activityInfo = JSON.parse(responseId);

                topicItem.setPlanItemId(activityInfo.planItemId);
                topicItem.setTopicItemId(activityInfo.activityId);
                topicItem.setTopicItemName(activityName);
                me.addDeliverInfoForNewlyAddedClassActivity(activityInfo.planItemId, activityInfo.activityId, Skilltron.model.TopicItem.TopicItemTypes.ACTIVITY);

                me.props.onActivityAdded(me.props.topic);
            }
        });
        saveOperation.submitRequest();
    },

    saveClass: function (topicItem, className) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addClassInProgress")});
        var belowActivityPlanIds = this.calculateSucceedingTopicPlanItemIds(topicItem);
        var classObject = {
            className: className,
            lessonId: this.props.lesson.lessonId,
            topicId: this.props.topic.topicId,
            itemType: Skilltron.model.TopicItem.TopicItemTypes.CLASS,
            groupName: topicItem.getTopicItemClassTitle(),
            succeedingTopicItemIds: belowActivityPlanIds
        };

        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/addClass/{0}"
                .format(this.props.topic.isTopicPersonalized())),
            parameterString: JSON.stringify(classObject),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var classInfo = JSON.parse(response);

                topicItem.setPlanItemId(classInfo.planItemId);
                topicItem.setTopicItemId(classInfo.classId);
                topicItem.setTopicItemName(className);
                topicItem.setLiveClassConfig({
                    liveSessionId: classInfo.liveSessionId,
                    prepareUrl: classInfo.prepareUrl, // WILL BE SENT FROM SERVER
                    metaInformation: classInfo.metaData // CHECK THIS
                });

                me.addDeliverInfoForNewlyAddedClassActivity(classInfo.planItemId, classInfo.classId, Skilltron.model.TopicItem.TopicItemTypes.CLASS);
                me.props.onClassAdded(me.props.topic);
            }
        });
        saveOperation.submitRequest();
    },

    onTopicItemSelection: function (topicId, topicItem) {
        if (topicItem.isLiveClass()) {
            this.props.onClassSelection(topicItem.getLiveClassConfig());
        } else {
            this.props.onActivitySelection(topicId, topicItem.topicItemObject);
        }
    },

    moveActivityDown: function (fromPosition, toPosition, topicId) {
        var removedElements = this.props.topic.topicItems.splice(fromPosition, toPosition - fromPosition);
        this.props.topic.topicItems.insertArrayAt(fromPosition - 1, removedElements);
        this.updateActivityOrderRemotely();
    },

    moveActivityUp: function (fromPosition, toPosition, topicId) {
        var removedElements = this.props.topic.topicItems.splice(toPosition - 1, fromPosition - toPosition);
        this.props.topic.topicItems.insertArrayAt(toPosition, removedElements);
        this.updateActivityOrderRemotely();
    },

    updateActivityOrderRemotely: function () {
        var activityItems = [], me = this, updatedItemsCollection = [];
        // topicItem.setTopicItemSequence(i + 1); // Update sequence on each item
        var startFound = false, tempClassName = "", isReorderedItemsCorrect = true;
        this.props.topic.topicItems.forEach(function (topicItem, i) {
            if (topicItem.isTopicItemClassContainerHeader()) {
                startFound = true;
                tempClassName = topicItem.getTopicItemClassTitle();
                return;
            }
            if (startFound) {
                if (topicItem.isTopicItemClassContainerButton()) {
                    startFound = false;
                    tempClassName = "";
                } else {
                    topicItem.setTopicItemClassTitle(tempClassName);
                    activityItems.push(topicItem);
                }
                return;
            }
            if (!topicItem.isTopicItemClassContainerHeader() && !topicItem.isTopicItemClassContainerButton()) {
                if (topicItem.isLiveClass() && topicItem.isTopicItemClass()) {
                    isReorderedItemsCorrect = false;
                    //placing Whiteboard outside class is not allowed
                    return;
                }
                topicItem.setTopicItemClassTitle("");
                activityItems.push(topicItem);
            }
        });

        if (!isReorderedItemsCorrect) {
            //remaining disable reorderig for white board
            // revert back to original sequence
            var topicItem = this.props.topic;
            topicItem.topicItems = this.state.tempTopicItemListing;
            this.props.onTopicItemReorder(topicItem);
            return;
        } else {
            activityItems.forEach(function (item, i) {
                item.setTopicItemSequence(i + 1);
                var type = (!item.isLiveClass()) ? item.isTopicItemClass() ? Skilltron.model.TopicItem.TopicItemTypes.INCLASSACTIVITY : Skilltron.model.TopicItem.TopicItemTypes.ACTIVITY : Skilltron.model.TopicItem.TopicItemTypes.CLASS;
                if (type !== item.getTopicItemType()) {
                    item.setTopicItemType(type);
                }
                updatedItemsCollection.push({
                    id: item.getTopicItemId(),
                    seq: (i + 1),
                    groupName: item.getTopicItemClassTitle(),
                    type: type,
                    planItemId: item.getPlanItemId()
                });

            });

            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.saveReorderInProgress")});
            var updateTopicItemsOrder = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/reorderActivity/{0}/{1}"
                    .format(this.props.topic.topicId, this.props.topic.isTopicPersonalized())),
                parameterString: JSON.stringify(updatedItemsCollection),
                callback: function (responseText) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.props.onTopicItemReorder(me.props.topic);
                }
            });
            updateTopicItemsOrder.submitRequest();
        }


    },

    removeTopicItemFromTopic: function (topicItemToDelete) {
        var topicItems = this.props.topic.topicItems;
        var deleteAtIndex = topicItems.indexOf(topicItemToDelete);

        topicItems.splice(deleteAtIndex, 1);
        this.props.onTopicItemRemove(this.props.topic);
    },

    displayDatePickerForActivityLaunch: function (e, launchIdentifierObject) {
        if (!launchIdentifierObject.topicItem.isLiveClass()) {

            this.setState({
                showUnScheduleConfirmation: false
            },function(){
                var launchIdentifierTopicObject = Object.assign({},launchIdentifierObject);
                launchIdentifierTopicObject.topicId = this.props.topic.topicId;
                this.props.onActivityLaunch(launchIdentifierTopicObject);
            })
        } else {
            this.launchClass(e, launchIdentifierObject);
        }
    },

    displayDatePickerForResettingActivityDates: function (e, launchIdentifierObject, currentDueDate,currentAvailableFromDate) {

        var launchIdentifierTopicObject = Object.assign({},launchIdentifierObject);
        launchIdentifierTopicObject.topicId = this.props.topic.topicId;
        this.props.onActivityReset(launchIdentifierTopicObject, currentDueDate,currentAvailableFromDate);
    },

    displaySessionAnalytics: function (launchIdentifierObject) {
        this.props.onViewAnalytics(launchIdentifierObject.batchId, launchIdentifierObject.topicItem.planItemId, launchIdentifierObject.batchName, launchIdentifierObject.topicItem.topicItemObject.className);
    },

    displaySchedulePickerForLiveClass: function (e, launchIdentifierObject, currentScheduleInfo) {
        var launchIdentifierTopicObject = Object.assign({},launchIdentifierObject);
        launchIdentifierTopicObject.topicId = this.props.topic.topicId;
        this.setState({
            showUnScheduleConfirmation: false
        },function(){
            this.props.onLiveClassSchedule(launchIdentifierTopicObject, currentScheduleInfo);
        });
    },

    displayUnscheduleConfirmation: function (e, launchIdentifierObject) {
        this.setState({
            launchIdentifierObject: launchIdentifierObject,
            showUnScheduleConfirmation: true
        });
    },


    setDateForSchedulingLiveClass: function (inputDate) {
        this.setState({
            scheduleDateForLiveClass: moment(inputDate)
        });
    },


    launchActivityInclass: function (e, launchIdentifierObject) {
        var batchId = launchIdentifierObject.batchId,
            planItemId = launchIdentifierObject.topicItem.planItemId;

        var executionInfo = this.props.topic.getTopicItemExecutionInfo(batchId, planItemId);
        if (executionInfo.isLaunched) {
            var topicId = this.props.topic.topicId,
                activityBeingLaunched = launchIdentifierObject.topicItem.topicItemObject;
            this.checkAndSendLaunchMessageToBatch(batchId, launchIdentifierObject);
            this.props.onActivitySelection(topicId, activityBeingLaunched, true);
            return;
        }

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.liveClassLaunchInProgress")
        });

        var me = this;
        var dataToSend = {
            batchId: batchId,
            planItemId: planItemId,
            activityId: launchIdentifierObject.topicItem.topicItemId
        };
        var launchActivity = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/launchActivityInclass"),
            parameterString: JSON.stringify(dataToSend),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.checkAndSendLaunchMessageToBatch(batchId, launchIdentifierObject);
                var topicExecutionSummary = me.props.topic.topicExecutionSummary;
                executionInfo.isLaunched = true; // Mark this as launched
                me.setState({
                    launchIdentifierObject: null
                }, function () {
                    var topicId = me.props.topic.topicId,
                        activityBeingLaunched = launchIdentifierObject.topicItem.topicItemObject;
                    me.props.updateTopicExecutionSummary(topicId, topicExecutionSummary);
                    me.props.onActivitySelection(topicId, activityBeingLaunched, true);
                });
            }
        });
        launchActivity.submitRequest();
    },
    checkAndSendLaunchMessageToBatch:function (batchId,launchIdentifierObject) {
        if(this.props.user.toOpenLiveClassInIframe()){
            Skilltron.app.LiveSessionsHelper.sendMessagetoBatch(batchId, {launchActivity:true,lessonId:this.props.lesson.lessonId,courseData:{courseId : this.props.courseId},launchIdentifier: launchIdentifierObject, metaData:launchIdentifierObject.topicItem.topicItemObject.getActivityTypeDisplayMeta()});
        }
    },
    addDeliverInfoForNewlyAddedClassActivity: function (planItemId, topicItemId, topicItemType) {
        var topicItemAnalyticsObject = {
            topicId: this.props.topic.topicId,
            planItemId: planItemId,
            topicItemId: topicItemId,
            topicItemType: topicItemType,
            isLaunched: false
        };

        this.props.topic.addLaunchButtonsForNewlyAddedEntity(topicItemAnalyticsObject);
    },

    displayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.deleteConfirmationVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="deletion-overlay">
                    <div className="module-buttons-container">
                        <div className="heading-text">
                            {S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.topicDeletionConfirmation")
                                .format(this.props.topic.topicName)}
                        </div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.deleteCurrentTopic}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelDeletion}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    cancelDeletion: function () {
        this.setState({deleteConfirmationVisible: false});
    },

    deleteCurrentTopic: function () {
        this.cancelDeletion();
        this.props.onDeleteCurrentTopic(this.props.topic);
    },

/*
    // removed delivery of topic-items from mobile devices
    calculateDeliverDetailsForItem: function (topicItem, callback) {
        var me = this;
        if(this.props.topic.isTopicExecutionDataPresent()){
            var deliverIndicatorsForItem = me.displayDeliverSectionForBatch(topicItem);
            if (callback) {
                callback(deliverIndicatorsForItem);
            }
        }else{
            this.props.getExecutionDetails(null,function () {
                var deliverIndicatorsForItem = me.displayDeliverSectionForBatch(topicItem);
                if (callback) {
                    callback(deliverIndicatorsForItem);
                }
            });
        }

    },
    */
    isOnlineEducationUsecase: function () {
        return this.props.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU;
    },

    unScheduleLiveClass: function () {
        this.setState({
            showUnScheduleConfirmation: false
        });
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.liveClassUnScheduleInProgress")
        });
        var scheduleInfo = {
            planItemId: this.state.launchIdentifierObject.topicItem.planItemId,
            batchId: this.state.launchIdentifierObject.batchId
        };

        var me = this;
        var unScheduleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/unScheduleLiveClass"),
            parameterString: JSON.stringify(scheduleInfo),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var topicExecutionSummary = me.props.topic.topicExecutionSummary;
                var executionInfo = me.props.topic.getTopicItemExecutionInfo(scheduleInfo.batchId, scheduleInfo.planItemId);
                executionInfo.setScheduleForLiveClass(null, 0);
                me.props.updateTopicExecutionSummary(me.props.topic.topicId, topicExecutionSummary);
                me.setState({
                    launchIdentifierObject: null,
                    showUnScheduleConfirmation: false
                });
            }
        });
        unScheduleOperation.submitRequest();
    },

    cancelUnSchedule: function () {
        this.setState({
            launchIdentifierObject: null,
            showUnScheduleConfirmation: false
        });
    }
});
