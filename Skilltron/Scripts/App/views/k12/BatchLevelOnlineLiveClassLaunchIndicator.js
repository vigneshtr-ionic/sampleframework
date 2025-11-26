Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.BatchLevelOnlineLiveClassLaunchIndicator = React.createClass({

    propTypes: {
        launchIdentifierObject: React.PropTypes.object,
        onLaunch: React.PropTypes.func,
        onSchedule: React.PropTypes.func,
        user: React.PropTypes.object.isRequired,
        topicItemAnalyticsData: React.PropTypes.object,
        isAnalyticsViewEnabled: React.PropTypes.bool,
        analyticsViewState: React.PropTypes.number,
        onViewAnalytics: React.PropTypes.func,
        onUnSchedule: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onLaunch: Utils.emptyFn,
            onSchedule: Utils.emptyFn,
            isAnalyticsViewEnabled: false,
            analyticsViewState: 1,
            onViewAnalytics: Utils.emptyFn,
            onUnSchedule: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            displayPrepareClassError: false,
            guestUrlOverlayShown: false,
            startClassConfirmationVisible: false,
            localFileSelector: null
        };
    },

    render: function () {
        var toRender = "";
        if (!this.props.isAnalyticsViewEnabled) {
            toRender = this.renderDeliverButtons();
        } else {
            toRender = this.renderAnalyticsButton();
        }

        return toRender;
    },

    renderAnalyticsButton: function () {
        var toRender = [];
        if (this.props.topicItemAnalyticsData.isLaunched) {
            toRender = (
                <div className="progress-bar-container">
                    <AppIcon ctrCls="progress-icon" iconCls="icon-correct"/>
                    {S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.deliveredText")}
                </div>
            );
        } else {
            toRender = (
                <div className="progress-bar-container">
                    <AppIcon ctrCls="progress-icon" iconCls="icon-wrong"/>
                    {S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.notPublishedText")}
                </div>);
        }
        return toRender;
    },

    renderDeliverButtons: function () {
        var toRender = [], isMobileView = Heuristix.support.isMobilePhone(), shareText;
        if (this.props.topicItemAnalyticsData.isLaunched) {
            if (isMobileView) {
                shareText = S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.continueWith").format(this.props.launchIdentifierObject.batchName);
                toRender = <div className="summary-text">{shareText}</div>;
            } else {
                var launchedDate = moment(this.props.topicItemAnalyticsData.getLaunchDate()).format("Do MMM");
                var extraCls = this.state.displayTransientCopiedMessage ? " position-relative" : "";
                toRender = (
                    <div className={"progress-bar-container whiteboard-container " + extraCls}>
                        <div className="whiteboard-schedule-status">
                            {S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.deliveredOn").format(launchedDate)}
                        </div>
                        <div className="more-options-container">
                            <AppButton buttonCls="launch-button" buttonIconCls="icon-replay"
                                       buttonLabel={S.getLocaleText("common.replay")}
                                       clickHandler={this.replayWhiteboardActivity}/>
                            {this.displayMoreOptions()}
                        </div>
                        {this.checkAndRenderCopiedTransientMessage()}
                    </div>);
            }
        } else {
            if (isMobileView) {
                shareText = S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.startWithText").format(this.props.launchIdentifierObject.batchName);
                toRender = <AppButton buttonLabel={shareText} clickHandler={this.onLaunch}/>;
            } else {
                var startLiveClasstoolTipTitleValue =
                        S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.startClassTooltip"),
                    prepareLiveClasstoolTipTitleValue = S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.prepareLiveClassToolTip");

                var startWhiteboardIdentifier = Utils.extend({}, this.props.launchIdentifierObject);
                startWhiteboardIdentifier.isStartMode = true;
                if (this.props.topicItemAnalyticsData.isLiveClassScheduled()) {
                    var scheduledDate = moment(this.props.topicItemAnalyticsData.getScheduledDateForLiveClass()).format("Do MMM, H:mm");
                    var extraCls = this.state.displayTransientCopiedMessage ? " position-relative" : "";
                    toRender = (
                        <div className={"progress-bar-container whiteboard-container " + extraCls}>
                            <div className="whiteboard-schedule-status">
                                {S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.plannedFor").format(scheduledDate)}
                            </div>
                            {!this.props.user.canDeliverLessons() ? "" :
                                <div className="more-options-container">
                                    <div data-toggle="tooltip" data-placement="auto-right"
                                         title={startLiveClasstoolTipTitleValue}>
                                        <AppButton buttonCls="launch-button" buttonIconCls="icon-launched"
                                                   buttonLabel="common.start"
                                                   buttonData={startWhiteboardIdentifier}
                                                   clickHandler={this.startLiveClass}/>
                                    </div>
                                    {this.displayMoreOptions()}
                                    {this.displayGuestUrlErrorMessage()}
                                    {this.renderGuestUrlCopyOverlay()}
                                </div>
                            }
                            {this.checkAndRenderCopiedTransientMessage()}
                            {this.displayStartClassConfirmation()}
                            {
                                /*
                                <div data-toggle="tooltip" data-placement="auto-right" title={prepareLiveClasstoolTipTitleValue}>
                                    <AppButton buttonCls="launch-button" buttonIconCls="icon-launched"
                                               buttonLabel="Prepare"
                                               buttonData={prepareWhiteboardIdentifier}
                                               clickHandler={this.props.onLaunch}/>
                                </div>
                                */
                            }
                        </div>
                    );
                } else {
                    var toolTipTitleValue = S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.scheduleClassToolTip");
                    toRender = (
                        <div className="progress-bar-container whiteboard-container"
                             data-toggle="tooltip" data-placement="auto-right" title={toolTipTitleValue}>
                            <AppButton buttonCls="launch-button" buttonIconCls="icon-schedule"
                                       disabled={!this.props.user.canDeliverLessons()}
                                       buttonLabel={"common.scheduleButtonLabel"}
                                       buttonData={startWhiteboardIdentifier}
                                       clickHandler={this.props.onSchedule}/>
                        </div>);
                }
            }
        }
        return toRender;
    },

    removeGuestUrlOverlayMessage: function () {
        this.setState({displayPrepareClassError: false});
    },

    displayGuestUrlErrorMessage: function () {
        if (!this.state.displayPrepareClassError) {
            return;
        }
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="online-class-overlay-message">
                <SkilltronUI.util.EmptyDataView iconCls="icon-editmodules"
                                                displayAddBtn={true}
                                                onAdd={this.removeGuestUrlOverlayMessage}
                                                btnLabel={"common.dismissButton"}
                                                btnIconCls={"icon-close-delete"}
                                                displayMsg={"Please prepare this class, in order to get its URL."}/>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    onLaunch: function (e) {
        this.props.onLaunch(e, this.props.launchIdentifierObject);
    },

    startLiveClass: function (e, classIdentifier) {
        var scheduledDate = moment(this.props.topicItemAnalyticsData.getScheduledDateForLiveClass());
        var now = moment();
        var minuteDifference = scheduledDate.diff(now, 'minutes');
        if (minuteDifference > 30) {
            this.setState({startClassConfirmationVisible: true});
        } else {
            this.props.onLaunch(e, classIdentifier);
        }
    },

    displayStartClassConfirmation: function () {
        var toRender = "";
        if (this.state.startClassConfirmationVisible) {
            var startWhiteboardIdentifier = Utils.extend({}, this.props.launchIdentifierObject);
            startWhiteboardIdentifier.isStartMode = true;
            var scheduledDate = moment(this.props.topicItemAnalyticsData.getScheduledDateForLiveClass());

            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="start-session-confirmation">
                    <div className="module-buttons-container">
                        <AppIcon iconCls="icon-whiteboard" ctrCls="confirmation-icon"/>
                        <div
                            className="heading-text">{"This class is scheduled for {0}. Are you sure you want to start it now?".format(scheduledDate.format("Do MMM, YYYY [at] H:mm"))}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   buttonData={startWhiteboardIdentifier}
                                   clickHandler={this.props.onLaunch}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.removeConfirmation}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    removeConfirmation: function () {
        this.setState({startClassConfirmationVisible: false});
    },

    displayMoreOptions: function () {
        var optionsItems = [];
        if (this.props.topicItemAnalyticsData.isLaunched) {
            if (this.props.user.canDeliverLessons()) {
                optionsItems.push({
                    value: "viewNotes",
                    display: S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.viewNotes"),
                    iconCls: "icon-view2"
                });
                optionsItems.push({
                    value: "continue",
                    display: S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.continue"),
                    iconCls: "icon-continue"
                });
            }
            optionsItems.push({
                value: "sessionAnalytics",
                display: S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.analytics"),
                iconCls: "icon-analytics"
            });
            if (this.props.user.canUploadStudentAttendance()) {
                optionsItems.push({
                    value: "uploadAttendance",
                    display: "Upload Attendance",
                    iconCls: "icon-assessment"
                });
            }
        } else {
            optionsItems.push({
                value: "prepare",
                display: S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.prepare"),
                iconCls: "icon-editmodules"
            });
            optionsItems.push({
                value: "reSchedule",
                display: S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.reschedule"),
                iconCls: "icon-schedule"
            });
            optionsItems.push({
                value: "unSchedule",
                display: S.getLocaleText("lessonPlanningView.batchLevelOnlineLiveClassLaunch.unschedule"),
                iconCls: "icon-schedule"
            });
        }

        if (this.props.user.canDeliverLessons()) {
            var getGuestUrlLabel = "";
            if (this.props.topicItemAnalyticsData.liveSessionId === 0) {
                getGuestUrlLabel = "get guest url";
            } else {
                getGuestUrlLabel = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.getGuestURL").format(this.props.topicItemAnalyticsData.liveSessionId);
            }
            optionsItems.push({value: "getGuestUrl", display: getGuestUrlLabel, iconCls: "icon-weblink"});
        }

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text text-uppercase">{dropdownItem.display}</div>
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
            <div onClick={catchClickEvent} className="dropdown-container">
                <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="lesson-planning-options-dropdown"
                                           valueRenderFunction={optionRenderer}
                                           displayTriggerRenderer={displayRenderer}
                                           onSelect={this.triggerLessonManipulationOption}
                                           items={optionsItems}/>
            </div>);
    },

    onOptionSelection: function (objectIdentifier, isAnalytics) {
        this.setState({}, function () {
            if (!isAnalytics) {
                this.props.onLaunch(null, objectIdentifier);
            } else {
                this.props.onViewAnalytics(objectIdentifier);
            }
        });
    },

    triggerLessonManipulationOption: function (selectedOption) {
        switch (selectedOption.value) {
            case "continue":
                var continueWhiteboardIdentifier = Utils.extend({}, this.props.launchIdentifierObject);
                continueWhiteboardIdentifier.isStartMode = true;
                this.onOptionSelection(continueWhiteboardIdentifier);
                break;
            case "viewNotes":
                var viewWhiteBoardIdentifier = Utils.extend({}, this.props.launchIdentifierObject);
                viewWhiteBoardIdentifier.isStartMode = false;
                this.onOptionSelection(viewWhiteBoardIdentifier);
                break;
            case "prepare":
                var prepareWhiteboardIdentifier = Utils.extend({}, this.props.launchIdentifierObject);
                prepareWhiteboardIdentifier.isStartMode = false;
                this.onOptionSelection(prepareWhiteboardIdentifier);
                break;
            case "sessionAnalytics":
                var analyticsForWhiteboardIdentifier = Utils.extend({}, this.props.launchIdentifierObject);
                var isAnalytics = true;
                this.onOptionSelection(analyticsForWhiteboardIdentifier, isAnalytics);
                break;
            case "reSchedule":
                var scheduledDateTime = moment(this.props.topicItemAnalyticsData.getScheduledDateForLiveClass());
                var minutesSinceStartOfDay = scheduledDateTime.diff(scheduledDateTime.clone().startOf("day"), "minutes");
                var scheduledInfo = {
                    schedulingClassStartTime: minutesSinceStartOfDay,
                    schedulingClassEndTime: minutesSinceStartOfDay + this.props.topicItemAnalyticsData.getLiveClassScheduledDurationInMinutes(),
                    scheduleDateForLiveClass: scheduledDateTime
                };
                this.props.onSchedule(null, this.props.launchIdentifierObject, scheduledInfo);
                break;
            case "unSchedule":
                this.props.onUnSchedule(null, this.props.launchIdentifierObject);
                break;
            case "getGuestUrl":
                this.getGuestUrl();
                break;
            case "uploadAttendance":
                this.invokeAttendanceExcelFileSelection();
                break;
            default:

        }
    },

    replayWhiteboardActivity: function () {
        var replayUrl = this.props.topicItemAnalyticsData.getReplayUrl();
        if (replayUrl !== null) {
            Skilltron.app.AppHelper.openClassUrl(replayUrl);
        }
    },

    getGuestUrl: function () {
        // check whether class is prepared or not
        if (!this.props.topicItemAnalyticsData.isLiveClassPreparedOrStarted()) {
            this.setState({displayPrepareClassError: true});
            return;
        }

        if (this.props.topicItemAnalyticsData.getGuestUrl()) {
            copyToClipboard(this.props.topicItemAnalyticsData.getGuestUrl());
            this.setState({
                displayTransientCopiedMessage: true
            }, function () {
                var me = this;
                setTimeout(function () {
                    me.setState({
                        displayTransientCopiedMessage: false
                    });
                }, 4000);
            });
            return;
        }

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.fetchURLForGuestAccessInProgress")});
        var me = this;
        var getGuestUrlForLiveClassOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getGuestUrlForLiveClass/{0}"
                .format(this.props.topicItemAnalyticsData.liveSessionId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();

                var guestUrl = JSON.parse(response);
                me.props.topicItemAnalyticsData.setGuestUrl(guestUrl);
                me.displayGuestUrlOverlay();
            }
        });
        getGuestUrlForLiveClassOperation.submitRequest();
    },

    invokeAttendanceExcelFileSelection: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },

    onLocalFileSelected: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: "Uploading attendance..."});
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/uploadAttendance"),
            headers: [{name: "liveSessionId", value: this.props.topicItemAnalyticsData.liveSessionId}],
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(response);
                me.setState({
                    localFileSelector: null
                }, function () {
                    if (typeof parsedResult.exceptionMessage !== "undefined") {
                        Skilltron.app.AppHelper.showUserAlert({messageText: parsedResult.exceptionMessage});
                    } else {
                        Skilltron.app.AppHelper.showUserAlert({messageText: "Attendance imported successfully...!"});
                    }
                });
            }
        });
        parseUserListOperation.submitRequest();
    },

    displayGuestUrlOverlay: function () {
        this.setState({
            guestUrlOverlayShown: true
        });
    },

    renderGuestUrlCopyOverlay: function () {
        var toRender = "";
        if (this.state.guestUrlOverlayShown) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="online-class-overlay-message">
                    <SkilltronUI.util.EmptyDataView iconCls="icon-weblink"
                                                    displayAddBtn={true}
                                                    onAdd={this.copyToClipboard}
                                                    btnLabel={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.copyURLClose")}
                                                    btnIconCls="icon-run-in-bg"
                                                    displayMsg={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.copyURLDisplayMessage")}/>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
        return toRender;
    },

    checkAndRenderCopiedTransientMessage: function () {
        var toRender = "";
        if (this.state.displayTransientCopiedMessage) {
            toRender = <div
                className="copied-transient-message">{S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.copyURLSuccess")}</div>
        }
        return toRender;
    },

    copyToClipboard: function (event) {
        //Vasanth check this
        copyToClipboard(this.props.topicItemAnalyticsData.getGuestUrl());
        this.setState({
            guestUrlOverlayShown: false
        });
    }

});
