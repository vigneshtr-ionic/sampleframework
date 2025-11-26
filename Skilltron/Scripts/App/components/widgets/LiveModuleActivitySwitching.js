Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.LiveModuleActivitySwitching = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.LiveModuleActiveMixin, SkilltronUI.mixin.LiveModuleValidationMixin, SkilltronUI.mixin.ActivityViewControlsMixin],
    propTypes: {
        moduleId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        liveClassMode: React.PropTypes.number,
        onAdd: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onAdd: Utils.emptyFn,
            onExit: Utils.emptyFn
        };
    },
    getInitialState: function () {
        this.isExternalProvider = false;
        return {
            iframeUrl: null,
            showPopup: false,
            viewState: 1, // 1 - iframe mode(whiteboarding part), 2 - activity view helper, 3 - activitiy creation view
            showAddActivityScreen: false,
            selectedActivity: null,
            defaultToAnalyticsMode: false,
            moduleData: {},
            activities: [],
            launchedActivity: false
        }
    },
    componentDidMount: function () {
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LIVE_SESSION_ID);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS);
        Skilltron.app.AppHelper.bind("corporateflow:onActivityDelete", this.removeActivity);
        var me = this;
        var getActivitiesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getModuleWithActivities/{0}/{1}"
                .format(this.props.moduleId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var activities = [], responseData = JSON.parse(data);
                var skillPermissionIds = responseData.userSkillRoleInfo.permissions.map(function (p) {
                    return p.permissionId;
                });
                me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                responseData.activities.forEach(function (activity) {
                    activities.push(new Skilltron.model.Activity(activity));
                });
                var liveModule = new Skilltron.model.skill.SkillModule(responseData);
                me.isExternalProvider = liveModule.isExternalProvider();
                me.setState({
                    activities: activities,
                    moduleData: liveModule,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                }, function () {
                    var startFunction = Utils.emptyFn, me = this;
                    if (me.props.liveClassMode === 2) {
                        if (this.state.moduleData.state === Skilltron.model.skill.SkillModule.States.DRAFT) {
                            if (me.isStartingPastSession(liveModule.getScheduledDate())) {
                                Skilltron.app.AppHelper.showUserAlert({
                                    messageText: S.getLocaleText("liveModuleCreation.alertMessage").format(S.getLocaleText("skillDetailedView.moduletypes.live")),
                                    okButtonClickHandler: this.exitClass
                                });

                            }
                            else if (me.isStartingFutureSession(liveModule.getScheduledDate())) {
                                Skilltron.app.AppHelper.showUserAlert({
                                    messageText: S.getLocaleText("liveModuleCreation.alertMessageFuture").format(S.getLocaleText("skillDetailedView.moduletypes.live")),
                                    okButtonClickHandler: this.exitClass
                                });
                            }
                            else {
                                Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.liveModuleItem.startingActivityMsg").format(this.state.moduleData.name)})
                                startFunction = Skilltron.ui.skilldetail.LiveModuleOperationsHelper.startLiveClass;
                                var startLiveModuleOperation = new Heuristix.AjaxCaller({
                                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/startLiveModule/{0}"
                                        .format(me.props.moduleId)),
                                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                                    callback: function (data) {
                                        var result = JSON.parse(data);
                                        if (me.isExternalProvider) {
                                            me.checkAndOpenExternalCourse(responseData.name);
                                        }
                                    }
                                });
                                if (!me.isExternalProvider) {
                                    startFunction(
                                        me.state.moduleData.moduleId, me.setIframeUrlStartMode);
                                }
                                startLiveModuleOperation.submitRequest();
                            }
                        }
                        else {
                            if (me.isSessionContinueWithinAllowedDelay(liveModule.getScheduledDate(), liveModule.getSessionDuration(), liveModule.getLiveSessionEndTime())) {
                                if (me.isExternalProvider) {
                                    me.checkAndOpenExternalCourse(responseData.name);
                                }
                                else {
                                    startFunction = Skilltron.ui.skilldetail.LiveModuleOperationsHelper.continueLiveClass;
                                    startFunction(
                                        me.state.moduleData.moduleId, me.setIframeUrlStartMode);
                                }
                            }
                            else {
                                Skilltron.app.AppHelper.showUserAlert({
                                    messageText: S.getLocaleText("liveModuleCreation.alertMessage").format(S.getLocaleText("skillDetailedView.moduletypes.live")),
                                    okButtonClickHandler: this.exitClass
                                });
                            }

                        }
                    }
                    else if (me.props.liveClassMode === 1 && !me.isExternalProvider) {
                        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.liveModuleItem.preparingActivityMsg").format(me.state.moduleData.name)});
                        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.prepareForLiveClass(
                            me.state.moduleData.moduleId, me.setIframeUrlPrepareMode);
                    }
                    else if (me.props.liveClassMode === 3) {
                        if (me.isExternalProvider) {
                            if(liveModule.isZoomModule()){
                                Skilltron.app.AppHelper.navigateToUrl("/module/live/replay/{0}/{1}".format(me.state.moduleData.skillId, me.state.moduleData.moduleId));
                                return;
                            }
                            else{
                                me.exitClass();
                            }
                        }
                        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.liveModuleItem.loadingActivityMsg").format(me.state.moduleData.name)});
                        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.viewCompletedClass(
                            me.state.moduleData.moduleId, me.setIframeUrlReplayMode, me.isExternalProvider);
                    }
                    sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LIVE_SESSION_ID, me.state.moduleData.moduleId); //we have changed urls to moduleid for learners, so updating here too moduleid
                });
            }
        });
        getActivitiesOperation.submitRequest();
        if (!me.isExternalProvider) {
            this.messageEvent = Utils.bindFunction(this.checkAndInvokeCallback, this);
            window.addEventListener("message", this.messageEvent, false);
            this.initializeTimer();
        }


    },
    checkAndOpenExternalCourse: function (moduleName) {
        var isOpeningCourseFromEmail = Skilltron.app.AppHelper.getLastPrevHistoryURL() === "";
        if (isOpeningCourseFromEmail) {
            Skilltron.ui.skilldetail.LiveModuleOperationsHelper.showExternalCourseOpenAlert(false, moduleName, this.props.moduleId, this.props.user, true, this.isExternalProvider);
        }
        else {
            this.exitClass();
            Skilltron.ui.skilldetail.LiveModuleOperationsHelper.openExternalCourse(true, this.props.moduleId, this.props.user, true, this.isExternalProvider);
        }
    },
    componentWillUnmount: function () {
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LIVE_SESSION_ID);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS);
        window.removeEventListener("message", this.messageEvent, false);
        Skilltron.app.AppHelper.unbind("corporateflow:onActivityDelete", this.removeActivity);

        if (this.updateAnalyticsTimer) {
            this.updateAnalyticsTimer.kill();
        }
    },
    showEmptyData: function () {
        return false;
    },
    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar module-activities-view  activity-list-container",
            S.getLocaleText("skillDetailedView.liveModuleItem.fetchingInProgress"), true);
    },
    showData: function () {
        // provide displayType or displayMsg
        var toRender = "";

        var msg = this.props.displayMsg || S.getLocaleText("widgets.emptyDataView.defaultDisplayMessage").format(this.props.displayType);
        var moduleMetaInfo = JSON.parse(this.state.moduleData.metaInformation);
        var expandHandleCls = this.state.showPopup ? "up" : "down";
        var showPopupCls = this.state.showPopup ? "showpopup" : "hidepopup";
        var iframeHideCls = this.state.viewState != 1 ? this.props.liveClassMode == 1 ? "hide-iframe" : "activity-open" : "";
        var activitiesDisplay = [], activityDetailView = "", totalActivitiesDuration = 0, whiteboardActivity = "";
        this.state.activities.forEach(function (item) {
            var activityDisplayMeta = item.getActivityTypeDisplayMeta();
            var duration = activityDisplayMeta.estimatedTime > 0 ? activityDisplayMeta.estimatedTime : 0;
            totalActivitiesDuration += duration;
        });
        var dropdownDisplayName = (this.state.selectedActivity) ? this.state.selectedActivity.name : "Whiteboard";
        var whiteboardDuration = moduleMetaInfo.sessionDuration - totalActivitiesDuration;
        var numberOfPages = this.state.moduleData.numberOfLivePages ? S.getLocaleText("skillDetailedView.liveModuleItem.numberOfLivePagesLabel").format(this.state.moduleData.numberOfLivePages) : S.getLocaleText("skillDetailedView.liveModuleItem.notPreparedLabel");
        whiteboardActivity = (<div className={"activities-display"} onClick={this.switchToWhiteboard}>
            <div className={"circle-view"}><AppIcon ctrCls="activity-type-icon" iconCls="icon-live-interaction"/></div>
            <div className={"activity-display-view"}>
                <div className={"activity-type"}>{this.state.moduleData.name}</div>
                <div className={"timing-wrapper"}>
                    <span className={""}>{numberOfPages}</span> |
                    <span> {whiteboardDuration < 0 ? "(-)" : whiteboardDuration} min</span>
                </div>
            </div>
        </div>);

        var activitiesToRender = [];
        this.state.activities.forEach(function (activity) {
            var validActivityInGroup = this.state.activities.find(function (activityEntry) {
                return activityEntry.groupId === activity.groupId && activityEntry.isValid;
            });
            if (validActivityInGroup) {
                activity = validActivityInGroup;
            }
            var groupIndex = activitiesToRender.findIndex(function (activityToRender) {
                return activityToRender.groupId === activity.groupId;
            });
            if (groupIndex === -1 || activity.groupId === 0) {
                activitiesToRender.push(activity);
            }
        }, this);

        activitiesToRender.forEach(function (item, index) {
            var activityDisplayMeta = item.getActivityTypeDisplayMeta();
            var selectedClass = (this.state.selectedActivity && item.activityId === this.state.selectedActivity.activityId) ? "selected " : "";
            var reOrderClass = this.state.activities.length > 1 ? " move-button " : "";
            var duration = activityDisplayMeta.estimatedTime > 0 ? activityDisplayMeta.estimatedTime : 0;
            var availableLanguages = [];
            if (item.groupId !== 0) {
                availableLanguages = this.state.activities.filter(function (activityRecord) {
                    return item.groupId === activityRecord.groupId && activityRecord.isValid;
                });
            }
            var availableLanguagesText = availableLanguages.length > 1 ? <div
                className={"available-lang-txt"}>{S.getLocaleText("skillDetailedView.activitiesListingView.activityLangCount").format(availableLanguages.length)}</div> : "";
            activitiesDisplay.push(
                <li className={"activities-display " + selectedClass + reOrderClass}
                    onClick={this.navigateToActivity.bind(this, item)}>

                    <div className={"activity-index"}>{index + 1}</div>
                    <div className={"circle-view"}>
                        <AppIcon ctrCls="activity-type-icon" iconCls={activityDisplayMeta.iconCls}/>
                    </div>
                    <div className={"activity-display-view"}>
                        <div className={"activity-type"}>{item.name}</div>
                        <div className={"timing-wrapper"}>
                            <span className={""}>{item.volume} {activityDisplayMeta.unit}</span> |
                            <span> {duration} min</span>
                        </div>
                        {availableLanguagesText}
                    </div>
                    {this.state.viewState != 2 && (this.state.selectedActivity == null || item.activityId != this.state.selectedActivity.activityId) && this.displayMoreOptions(item)}
                    {this.state.activities.length > 1 && <AppButton buttonCls="move-icon" buttonIconCls="icon-drag"/>}
                </li>
            )
        }, this);
        var launchBtn = "";
        if (this.state.viewState == 2 && this.state.selectedActivity) {
            activityDetailView = (
                <SkilltronUI.view.ActivityViewHelper ctrCls="full-height"
                                                     ref={"activityView"}
                                                     onDone={this.proceedToCloseActivity}
                                                     user={this.props.user}
                                                     defaultToAnalyticsMode={this.state.defaultToAnalyticsMode}
                                                     onCancel={this.switchToWhiteboard}
                                                     subjectId={this.state.moduleData.skillId}
                                                     activityData={this.state.selectedActivity}
                                                     moduleId={this.props.moduleId}
                                                     moduleType={this.state.launchedActivity ? null : Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED}
                                                     userContext={this.props.userContext}/>);
            if (this.props.liveClassMode == 2 && !this.state.selectedActivity.isNew()) {
                launchBtn = (<AppButton buttonCls="action hidden-xs text-uppercase"
                                        buttonLabel={"skillDetailedView.liveModuleItem.launchButtonLabel"}
                                        buttonIconCls="icon-share2" clickHandler={this.showLaunchConfirmation}
                />)
            }
        }
        var launchSurveyButton = "";
        if (this.state.viewState == 1) {
            var exitButtonLabel = S.getLocaleText("common.doneButton");
            if (this.props.liveClassMode == 2) {
                exitButtonLabel = S.getLocaleText("skillDetailedView.liveModuleItem.endSessionLabel");
                if (moduleMetaInfo.surveyId) {
                    launchSurveyButton = (<AppButton buttonCls="action hidden-xs text-uppercase"
                                                     buttonLabel={S.getLocaleText("skillDetailedView.creation.launchSurvey")}
                                                     clickHandler={this.launchSurvey}
                    />)
                }
            }
            launchBtn = (<AppButton buttonCls="action hidden-xs text-uppercase"
                                    buttonLabel={exitButtonLabel}
                                    clickHandler={this.exitClass}
            />)
        }

        var activityViewControls = "", closeBtnAction = this.exitClass, closeIcon = "icon-exit", isNewIcon = false,
            backBtnCls = "", buttonContainerCls = "";
        if (this.state.viewState === 2 && this.state.selectedActivity !== null) {
            activityViewControls = this.renderActivityViewControls();
            closeBtnAction = this.switchToWhiteboard;
            closeIcon = "icon-next-resp";
            isNewIcon = true;
            backBtnCls = " back-button";
            buttonContainerCls = " action-buttons view-state-buttons";
        }


        toRender = (<div ref={"moduleActivityView"}
                         className={"module-activities-view selfpaced-module-view  activity-list-container"}>
            <div className={"module-header current-activity"}>
                <div className={"close-button"} onClick={closeBtnAction}>
                    <AppIcon ctrCls={"close-icon " + backBtnCls} iconCls={closeIcon} isNewIcon={isNewIcon}/>
                </div>
                <div className={"dropdown-display"} onClick={this.showPopup}>
                    <div className={"title"}>
                        <span className={"name"}> {this.state.moduleData.name}</span>
                        <span className={"description"}> {dropdownDisplayName}</span>
                    </div>
                    <AppIcon ctrCls={"item-handle " + expandHandleCls} iconCls="icon-down-arrow"/>
                </div>
                <div className={"add-activity"} onClick={this.addActivity}>
                    <AppButton buttonCls="add-activity-button" key={"activities-display-add-button"}
                               buttonIconCls="icon-add2"
                    />
                    <span
                        className={"text"}>{S.getLocaleText("skillDetailedView.liveModuleItem.addActivityButtonText")}</span>
                </div>
                <div className={"button-container " + buttonContainerCls}>
                    {launchSurveyButton}
                    {launchBtn}
                    {activityViewControls}
                </div>

            </div>
            <div className={"activities-container dropdowndisplay popup-display  " + showPopupCls}>
                <div className={"whiteboard-container"}>
                    {whiteboardActivity}
                </div>
                <div className={"other-activities"}>
                    <SkilltronUI.view.module.ActivityListing ctrCls="activities-list"
                                                             activities={this.state.activities}
                                                             onQuestionMoveDown={this.moveQuestionDown}
                                                             onQuestionMoveUp={this.moveQuestionUp}
                                                             allowReordering={true}>
                        {activitiesDisplay}
                    </SkilltronUI.view.module.ActivityListing>
                    <AppButton buttonCls="add-button" key={"activities-display-add-button"} buttonIconCls="icon-add2"
                               clickHandler={this.addActivity}/>
                </div>

            </div>
            {this.state.iframeUrl && <div className={"live-class-view " + iframeHideCls}>
                <iframe className={"live-class-view"} ref={"liveClassIframe"}
                        src={this.state.iframeUrl}
                        onLoad={this.onIframeLoad} allow="microphone; camera; display-capture"></iframe>
                {activityDetailView}
                {this.showActivitySelectionScreen()}
            </div>}
        </div>);
        return (
            toRender
        );
    },

    onActivitiesFetchCompleted: function (activities) {
        var moduleData = this.state.moduleData;
        moduleData.activities = activities;
        this.setState({
            activities: activities,
            moduleData: moduleData
        });
    },

    removeActivity: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.activityItemDisplay.removeActivityInProgress").format(me.state.selectedActivity.name)});
        var deleteActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/delete/{0}".format(me.state.selectedActivity.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var activities = me.state.activities;
                var removedActivity = activities.findAndRemove(function (a) {
                    return a.activityId === me.state.selectedActivity.activityId;
                });
                me.switchToWhiteboard();
            }
        });
        deleteActivityOperation.submitRequest();
    },

    canEdit: function () {
        return this.state.moduleData.canUserEditThisModule(this.props.user.userId) && this.props.user.canScheduleLiveModules();
    },

    setIframeUrlStartMode: function (url) {
        Skilltron.app.AppHelper.hideLoadingMask();
        this.setState({
            iframeUrl: url
        });
    },
    setIframeUrlPrepareMode: function (url) {
        Skilltron.app.AppHelper.hideLoadingMask();
        this.setState({
            iframeUrl: url
        });
    },
    setIframeUrlReplayMode: function (url) {
        Skilltron.app.AppHelper.hideLoadingMask();
        this.setState({
            iframeUrl: url
        });
    },
    moveQuestionUp: function (fromPosition, toPosition) {
        var activities = this.state.activities.map(function (activity) {
            return activity;
        });

        var removedElements = activities.splice(toPosition - 1, fromPosition - toPosition);
        activities.insertArrayAt(toPosition, removedElements);
        this.updateActivityOrder(activities);
    },
    moveQuestionDown: function (fromPosition, toPosition) {
        var activities = this.state.activities.map(function (activity) {
            return activity;
        });

        var removedElements = activities.splice(fromPosition, toPosition - fromPosition);
        activities.insertArrayAt(fromPosition - 1, removedElements);
        this.updateActivityOrder(activities);
    },
    updateActivityOrder: function (activities) {
        var dataToSave = [],
            me = this;

        activities.forEach(function (activity, index) {
            var orderIndex = index + 1;
            dataToSave.push({
                activityId: activity.activityId,
                activityOrder: orderIndex
            });
            activity.activityOrder = orderIndex;
        });

        this.setState({
            activities: activities
        });

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.saveActivityOrderInProgress")});

        var saveActivityOrder = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivityOrdering/{1}".format(this.props.moduleId)),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        saveActivityOrder.submitRequest();
    },
    checkAndInvokeCallback: function (e, options) {
        if (this.state.iframeUrl.indexOf(e.origin) != -1) {
            if (e.data.logout) {
                this.props.onExit();
                Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.state.moduleData.skillId, this.state.moduleData.moduleId));
            }
            else if (e.data.login) {
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS, true);
            }
            else if (e.data.type == "online_pariticipants") {
                Skilltron.app.LiveSessionsHelper.updateOnlineParticpants(e.data.participants);
            }
            else if (e.data.type == "viewing_replay") {
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY, true);
                this.refs.moduleActivityView.classList.add("replay-view");
            }
            else if (e.data.type == "viewing_class_notes") {
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY, true);
            }
            else if (e.data.concurrentSession) {
                Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.state.moduleData.skillId), true);
            }
        }

    },

    displayMoreOptions: function (activityData) {
        var optionsItems = [];
        optionsItems.push({value: "empty", displayValue: S.getLocaleText("common.empty"), iconCls: "icon-more"});
        optionsItems.push({value: "delete", displayValue: S.getLocaleText("common.delete"), iconCls: "icon-trash"});

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text">{dropdownItem.displayValue}</div>
                </div>);
        };

        var catchClickEvent = function (e) {
            e.stopPropagation();
        };

        return (
            <div onClick={catchClickEvent}>
                <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="activity-options-dropdown"
                                           valueRenderFunction={optionRenderer}
                                           onSelect={this.triggerActivityManipulation}
                                           data={activityData}
                                           items={optionsItems}/>
            </div>);
    },
    triggerActivityManipulation: function (selectedOption, activityData) {
        if (selectedOption.value === "delete") {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (<SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}><SkilltronUI.util.CorporateUserConfirmationAlert
                    ctrCls={"add-team-alert"}
                    onSubmit={this.deleteActivity.bind(this, activityData)}
                    onCancel={function () {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }}
                    messageText={"Are you sure want to delete {0} activity?".format(activityData.name)}/>
                </SkilltronUI.util.LocalizedOverlay>)
            });
        }
    },
    deleteActivity: function (activityData, e) {
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.activityItemDisplay.removeActivityInProgress").format(activityData.name)});

        var me = this, activityId = activityData.activityId;
        var deleteActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/delete/{0}".format(activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                console.log("Activity has been deleted.");
                var activities = me.state.activities;
                var removedActivity = activities.findAndRemove(function (a) {
                    return a.activityId === activityId;
                });
                if (removedActivity) {
                    me.setState({
                        activities: activities
                    });
                }
            }
        });
        deleteActivityOperation.submitRequest();
    },
    addActivity: function () {
        this.setState({
            showPopup: false,
            viewState: 2,
            showAddActivityScreen: true
        }, function () {
            this.refs.liveClassIframe.contentWindow.postMessage({type: "activity_launched", value: true}, "*");
        });
    },
    launchSurvey: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay"}><SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                                                                                             onSubmit={this.launchSurveyToParticipants}
                                                                                             onCancel={function () {
                                                                                                 Skilltron.app.AppHelper.hideUserAlert()
                                                                                             }}
                                                                                             messageText={S.getLocaleText("skillDetailedView.liveModuleItem.launchSurvey").format(this.state.moduleData.name)}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    launchSurveyToParticipants: function () {
        Skilltron.app.AppHelper.hideUserAlert()
    },

    showActivitySelectionScreen: function () {
        var toRender = "";
        if (this.state.showAddActivityScreen) {
            toRender = (<SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.view.skilldetail.corp.SelfPacedActivityComboSelection
                    user={this.props.user}
                    onSelection={this.showActivityCreationScreen}
                    activitiesForLiveClass={true}
                    activities={Skilltron.model.Activity.ActivityTypeDefinitions}
                    isDraggable={false}
                    onClose={this.switchToWhiteboard}/>
            </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    showActivityCreationScreen: function (activities, toImportedActivities) {
        var moduleData = this.state.moduleData;
        var moduleActivities = this.state.activities;
        var me = this, loadingMessage;
        if (toImportedActivities === true) {
            loadingMessage = (activities.length > 1) ? S.getLocaleText("skillDetailedView.creation.importingActivitiesMsg") : S.getLocaleText("skillDetailedView.creation.importingActivityMsg");
        }
        else {
            loadingMessage = (activities.length > 1) ? S.getLocaleText("moduleDetailedView.activityCreationHelper.creatingActivities") : S.getLocaleText("moduleDetailedView.activityCreationHelper.createActivityInProgress");
        }
        Skilltron.app.AppHelper.showLoadingMask({text: loadingMessage});
        var activitiesToCreate = activities.map(function (activity, index) {
            if (moduleActivities.length > 0) {
                activity.activityOrder = moduleActivities.length + 1;
            } else {
                activity.activityOrder = index + 1;
            }

            if (toImportedActivities === true) {
                delete activity.moduleId;
            }
            activity.mappingType = this.state.engagementType;
            return Utils.extend({
                moduleId: moduleData.moduleId
            }, activity);
        }, this);

        var createActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/createActivities"),
            parameterString: JSON.stringify(activitiesToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var createdActivities = JSON.parse(data);
                createdActivities = createdActivities.map(function (activity) {
                    activity.mappingType = me.state.engagementType;
                    return new Skilltron.model.Activity(activity);
                });
                var selectedActivity = createdActivities[0];
                createdActivities = moduleActivities.concat(createdActivities);
                createdActivities.sort(function (activity1, activity2) {
                    return activity1.activityOrder - activity2.activityOrder;
                });
                me.setState({
                    viewState: 2,
                    activities: createdActivities,
                    showAddActivityScreen: false,
                    selectedActivity: selectedActivity
                });
            }
        });
        createActivityOperation.submitRequest();
    },

    addActivityToListAndOpen: function (activityData) {
        this.addActivityToList(activityData, function () {
            this.openActivityDetail(activityData);
        });
    },
    addActivityToList: function (activityData, onUpdate) {
        onUpdate = onUpdate || this.switchToWhiteboard;

        var activities = this.state.activities;
        activities.push(activityData);
        this.setState({
            activities: activities
        }, function () {
            onUpdate.call(this);
        });
    },
    openActivityDetail: function (selectedActivity, defaultAnalyticsMode) {
        this.setState({
            viewState: 2,
            selectedActivity: selectedActivity,
            defaultToAnalyticsMode: defaultAnalyticsMode
        }, function () {
            this.refs.liveClassIframe.contentWindow.postMessage({type: "activity_launched", value: true}, "*");
        });
    },

    showLaunchConfirmation: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay"}><SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                                                                                             onSubmit={this.launchActivityToParticipants}
                                                                                             onCancel={function () {
                                                                                                 Skilltron.app.AppHelper.hideUserAlert()
                                                                                             }}
                                                                                             messageText={S.getLocaleText("skillDetailedView.liveModuleItem.launchActivity").format(this.state.selectedActivity.name)}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    onIframeLoad: function () {
        this.refs.liveClassIframe.setAttribute("allow", "microphone;camera;display-capture");
        this.refs.liveClassIframe.contentWindow.postMessage({type: "disprz_live_init"}, "*");
    },
    exitClass: function () {
        if (!Skilltron.app.AppHelper.learnerInsideLiveClass() && !Skilltron.app.AppHelper.learnerViewingNotesOrReplay()) {
            this.props.onExit();
            Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.state.moduleData.skillId, this.state.moduleData.moduleId));
        }
        else {
            this.switchToWhiteboard(true);
        }
    },
    launchActivityToParticipants: function (activityData) {
        Skilltron.app.AppHelper.hideUserAlert();
        if (this.props.liveClassMode == SkilltronUI.util.LiveModuleActivitySwitching.LiveClassMode.LIVE &&
            (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ ||
                this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT)) {
            var me = this;
            var launchActivityRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/launchActivity/{0}".format(this.state.selectedActivity.activityId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                }
            });
            launchActivityRequest.submitRequest();
        }
        var message = {
            skillId: this.state.moduleData.skillId,
            moduleId: this.props.moduleId,
            activityData: this.state.selectedActivity
        };
        if (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT) {
            localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW, true);
        }

        Skilltron.app.LiveSessionsHelper.sendActivityLaunchMessageToParticipants(this.state.moduleData.lessonId, message);
        this.setState({
            defaultToAnalyticsMode: true,
            launchedActivity: true
        }, function () {
            this.state.moduleData.setState(Skilltron.model.skill.SkillModule.States.PUBLISHED);
        });
    },

    launchSurveyToParticipants: function (activityData) {
        Skilltron.app.AppHelper.hideUserAlert();
        var metaInfo = JSON.parse(this.state.moduleData.metaInformation);
        var message = {
            skillId: this.state.moduleData.skillId,
            surveyId: metaInfo.surveyId,
            moduleId: this.props.moduleId
        };

        Skilltron.app.LiveSessionsHelper.sendLaunchSurveyMessageToParticipants(this.state.moduleData.lessonId, message);
        this.setState({
            defaultToAnalyticsMode: true
        });

    },
    showPopup: function () {
        this.setState({
            showPopup: !this.state.showPopup
        })
    },
    proceedToCloseActivity: function (activityInfo) {
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            throw "Need to Implement Learner part";
        } else { // SkillMaster
            var activities = this.state.activities;
            var activityToUpdate = activities.find(function (a) {
                return a.activityId === this.state.selectedActivity.activityId;
            }, this);
            if (activityInfo) {
                if (activityInfo.activityVolume)
                    activityToUpdate.setVolume(activityInfo.activityVolume);
                if (activityInfo.metaInformation) {
                    activityToUpdate.setMetaInformation(activityInfo.metaInformation);
                }
                if (activityInfo.estimatedDuration) {
                    activityToUpdate.setEstimatedDuration(activityInfo.estimatedDuration);
                }
            }

            this.setState({
                activities: activities
            }, function () {
                Skilltron.app.AppHelper.hideLoadingMask();
                // this.switchToWhiteboard();
            });
        }
    },
    navigateToActivity: function (activityData) {
        if (this.state.launchedActivity) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (<SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}><SkilltronUI.util.CorporateUserConfirmationAlert
                    ctrCls={"add-team-alert"}
                    onSubmit={this.setSelectedActivity.bind(this, activityData)}
                    onCancel={function () {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }}
                    messageText={S.getLocaleText("skillDetailedView.liveModuleItem.switchActivityConfirmation").format(this.state.selectedActivity.name)}/>
                </SkilltronUI.util.LocalizedOverlay>)
            });
        }
        else {
            this.setSelectedActivity(activityData);
        }
        this.refs.liveClassIframe.contentWindow.postMessage({type: "activity_launched", value: true}, "*");
    },
    setSelectedActivity: function (activityData) {
        Skilltron.app.AppHelper.hideUserAlert();
        if (this.state.launchedActivity) {
            var message = {
                activityId: this.state.selectedActivity.activityId
            }
            Skilltron.app.LiveSessionsHelper.sendActivityCloseMessageToParticipants(this.state.moduleData.lessonId, message);
        }
        this.setState({
            selectedActivity: activityData,
            launchedActivity: false,
            viewState: 2,
            defaultToAnalyticsMode: false,
            showPopup: false
        });
    },
    switchToWhiteboard: function (sendExitClassMessage) {
        if (this.state.selectedActivity && this.state.launchedActivity) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (<SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}><SkilltronUI.util.CorporateUserConfirmationAlert
                    ctrCls={"add-team-alert"}
                    onSubmit={this.proceedToWhiteboard.bind(this, sendExitClassMessage)}
                    onCancel={function () {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }}
                    messageText={S.getLocaleText("skillDetailedView.liveModuleItem.switchActivityConfirmation").format(this.state.selectedActivity.name)}/>
                </SkilltronUI.util.LocalizedOverlay>)
            });
        }
        else {
            this.proceedToWhiteboard(sendExitClassMessage);
        }
    },
    proceedToWhiteboard: function (sendExitClassMessage) {
        if (sendExitClassMessage === true) {
            this.refs.liveClassIframe.contentWindow.postMessage({type: "disprz_exit_class"}, "*");
        }
        this.refs.liveClassIframe.contentWindow.postMessage({type: "activity_launched", value: false}, "*");
        if (this.state.launchedActivity) {
            Skilltron.app.AppHelper.hideUserAlert();
            var message = {
                activityId: this.state.selectedActivity.activityId
            }
            Skilltron.app.LiveSessionsHelper.sendActivityCloseMessageToParticipants(this.state.moduleData.lessonId, message);
        }
        this.setState({
            selectedActivity: null,
            viewState: 1,
            launchedActivity: false,
            showAddActivityScreen: false,
            defaultToAnalyticsMode: false,
            showPopup: false
        });
    }

});
SkilltronUI.util.LiveModuleActivitySwitching.LiveClassMode = {
    PREPARE: 1,
    LIVE: 2,
    REPLAYORNOTES: 3
}
