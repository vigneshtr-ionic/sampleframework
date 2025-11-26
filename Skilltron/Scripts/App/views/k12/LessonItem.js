Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LessonItem = React.createClass({
    propTypes: {
        lessonObject: React.PropTypes.object,
        onLessonSelection: React.PropTypes.func,
        editCurrentLessonTitle: React.PropTypes.func,
        isSelected: React.PropTypes.bool,
        onDeleteCurrentLesson: React.PropTypes.func,
        enableReorderMode: React.PropTypes.func,
        isReorderMode: React.PropTypes.bool,
        seq: React.PropTypes.number,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        isLiveNow: React.PropTypes.bool,
        onLaunchAllActivities:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onLessonSelection: Utils.emptyFn,
            isSelected: false,
            onDeleteCurrentLesson: Utils.emptyFn,
            isLiveNow: false,
            onLaunchAllActivities:Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            deleteConfirmationVisible: false,
            newTopicItemsToSync: [],
            showRedownloadConfirmation:false,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            downloadState: 1, // 1- Not downloaded, 2 - Downloaded, 3 - Downloading, 4 - Sync New Items
        }
    },
    componentDidMount: function () {
        if (Skilltron.app.AppHelper.allowOfflineAccess() && this.props.userContext === Skilltron.app.AppHelper.UserContexts.STUDENT) {
            var alreadyDownloadedLessons = this.getDownloadedLessons();
            if (alreadyDownloadedLessons.contains(this.props.lessonObject.lessonId)) {
                this.setState({
                    downloadState: 2
                });
            }
        }
        Skilltron.app.AppHelper.bind("eduflow:lessonContentDownloaded", this.markLessonAsDownloaded, this);
        Skilltron.app.AppHelper.bind("eduflow:lessonContentDownloadFailed", this.markLessonAsNotDownloaded, this);
        Skilltron.app.AppHelper.bind("eduflow:newLessonContentAvailable", this.markLessonAsPartiallyDownloaded, this);
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("eduflow:lessonContentDownloaded", this.markLessonAsDownloaded, this);
        Skilltron.app.AppHelper.unbind("eduflow:lessonContentDownloadFailed", this.markLessonAsNotDownloaded, this);
        Skilltron.app.AppHelper.unbind("eduflow:newLessonContentAvailable", this.markLessonAsPartiallyDownloaded, this);
    },

    render: function () {
        /*var lessonList = [];
         var lessonItem = "";
         var lessonTitle = "{0}. {1}".format(this.props.seq + 1, this.props.lessonObject.lessonName);*/

        var activeLessonCls = this.props.isSelected ? "active" : "";
        var reloadConfirmationPanel = "";
        if(this.state.showRedownloadConfirmation){
            var contentText = S.getLocaleText("lessonPlanningView.lessonListing.lessonItem.redownloadConfirmation").format(this.props.lessonObject.lessonName);
            var newContentButton  = "", notificationText = "";
            var redownloadButtonText = S.getLocaleText("lessonPlanningView.lessonListing.lessonItem.redownloadButtonText");
            notificationText = S.getLocaleText("lessonPlanningView.lessonListing.lessonItem.notificationText");
            if(this.state.newTopicItemsToSync.length > 0){
                contentText = S.getLocaleText("lessonPlanningView.lessonListing.lessonItem.newContentAvailableText").format(this.props.lessonObject.lessonName);
                newContentButton = <AppButton buttonIconCls="icon-okay" buttonLabel="lessonPlanningView.lessonListing.lessonItem.newContentDownloadButtonText"
                                              buttonCls="action" clickHandler={this.startNewContentDownload}/>;
                redownloadButtonText=  S.getLocaleText("lessonPlanningView.lessonListing.lessonItem.redownloadAllButtonText");
                notificationText = S.getLocaleText("lessonPlanningView.lessonListing.lessonItem.notificationAllText");
            }
            reloadConfirmationPanel= (
                <SkilltronUI.util.LocalizedOverlay ctrCls="download-alert-overlay">
                    <div className="user-alert redownload-alert">
                        <AppIcon iconCls="icon-notifications" ctrCls="alert-notification-icon not-themed"/>
                        <div
                            className="confirmation-text text-center">{contentText}</div>
                        <div
                            className="notification-text text-center">{notificationText}</div>
                        <AppButton buttonIconCls="icon-okay" buttonLabel={redownloadButtonText}
                                   buttonCls="action" clickHandler={this.startRedownload}/>
                        {newContentButton}
                        <AppButton buttonIconCls="icon-close-delete" buttonLabel="lessonPlanningView.lessonListing.lessonItem.cancel"
                                   buttonCls="secondary-button" clickHandler={this.cancelRedownload}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return (
            <div className={"lesson-item " + activeLessonCls} onClick={this.triggerLessonSelection}>
                <div className="summary-text">
                    <span className={this.props.seq < 9 ? "single-digit-sequence" : "double-digit-sequence"}>
                        {(this.props.seq + 1) + "."}
                    </span>
                    <span className="lesson-name">{this.props.lessonObject.lessonName}</span>
                    {/*this.getlessonMetaData()*/}
                </div>
                {this.getOfflineAccessIndicator()}
                {this.displayMoreOptions()}
                {this.displayDeleteConfirmation()}
                {this.checkAndDisplayLiveClassNotification()}
                {reloadConfirmationPanel}
            </div>
        );
    },

    getOfflineAccessIndicator: function () {
        var toRender = [],i=1;
        if (Skilltron.app.AppHelper.allowOfflineAccess() && this.props.userContext === Skilltron.app.AppHelper.UserContexts.STUDENT && this.props.user.toAllowOfflineAccess()) {
            if (this.state.downloadState === 2) {
                toRender = [<AppButton key={i++} buttonCls="offline-btn" buttonIconCls="icon-view-offline"
                                       disabled={true}/>,
                    <AppButton key={i++} buttonCls="offline-btn" buttonIconCls="icon-make-offline"
                               clickHandler={this.makeLessonOffline}/>];
            }
            else if (this.state.downloadState === 3) {
                toRender.push(<div key={i++}
                                   className="item-icon offline-loading-spinner loading-spinner"></div>);
            }
            else {
                toRender.push(<AppButton key={i++} buttonCls="offline-btn" buttonIconCls="icon-make-offline"
                                         clickHandler={this.makeLessonOffline}/>);
            }
        }
        return toRender;
    },
    startRedownload:function () {
        this.setState({
            showRedownloadConfirmation:false
        }, function () {
            this.makeLessonOffline({}, true);
        });
    },
    cancelRedownload:function () {
        this.setState({showRedownloadConfirmation: false});
    },
    startNewContentDownload:function () {
        this.setState({
            showRedownloadConfirmation:false
        }, function () {
            this.triggerNewLessonContentDownload({},this.state.newTopicItemsToSync, this.props.lessonObject.lessonName);
        });

    },
    makeLessonOffline: function (e, isRedownload) {
        e.stopPropagation && e.stopPropagation();
        this.saveOfflineLog();
        var alreadyDownloadedLessons = this.getDownloadedLessons();
        if (typeof(isRedownload) === "object") {
            isRedownload = false;
        }
        if (alreadyDownloadedLessons.contains(this.props.lessonObject.lessonId) && !isRedownload) {
            this.setState({
                showRedownloadConfirmation: true
            });
            return;
        }
        if(!isRedownload){
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("lessonPlanningView.lessonListing.lessonDownloadingMessage").format(this.props.lessonObject.lessonName)
            });
        }
        else{
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("lessonPlanningView.lessonListing.lessonReDownloadingMessage").format(this.props.lessonObject.lessonName)
            });
        }

        var me = this;
        var getLessonPlanningDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getLessonDetailsForStudent/{0}"
                .format(this.props.lessonObject.lessonId)),
            isOfflineEnabled: me.state.isOfflineEnabled,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            userName: me.props.user.userName,
            callback: function (responseText) {
                var lessonTopicsDetails = JSON.parse(responseText);
                var topicsData = lessonTopicsDetails.topics, topics = [], topicItems = [];
                topicsData.forEach(function (topicData) {
                    topics.push(new Skilltron.model.LearnerTopic(topicData));
                });
                topics.forEach(function (topic) {
                    topic.topicItems.forEach(function (topicItem) {
                        topicItems.push(topicItem);
                    });
                });
                me.getTopicDetail(topicItems, me.props.lessonObject.lessonName);
            }
        });
        getLessonPlanningDetails.submitRequest();
    },

    saveOfflineLog:function()
    {
        var offlineLogOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/saveOfflineLog/{0}/{1}"
                .format(this.props.lessonObject.lessonId, 2)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (modulesAndActivities) {

            }
        });
        offlineLogOperation.submitRequest();
    },

    getTopicDetail: function (learnerTopicItems, lessonName) {
        var filesToPersist = [],
            activityAjaxCalls = [],
            totalFilesSize = 0,
            me = this;
        learnerTopicItems.forEach(function (topicItem) {
            if (!topicItem.isLiveClass() && topicItem.topicItemObject) {
                var apiToCall = topicItem.getApiMethodByActivityType(false,Skilltron.model.User.isLearner(this.props.userContext));
                activityAjaxCalls.push(new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    isOfflineEnabled: me.state.isOfflineEnabled,
                    userName: me.props.user.userName,
                    headers: [{name: "For-Offline-Use", value: "true"}],
                    callback: function (activityDetail) {
                        activityDetail = JSON.parse(activityDetail);
                        if (topicItem.topicItemObject.activityType === Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD) {
                            if (activityDetail.convertedPagesInfo !== null && activityDetail.convertedPagesInfo.length > 0) {
                                activityDetail.convertedPagesInfo.forEach(function (pageDetail, pageDetailIndex) {
                                    filesToPersist.push({
                                        urls: [pageDetail.pageUrl],
                                        cumulativeFileSize: activityDetail.cumulativeFileSize,
                                        fileNameToSave: ""
                                    });
                                    if (pageDetail.pageUrl !== pageDetail.previewUrl) {
                                        filesToPersist[pageDetailIndex].urls.push(pageDetail.previewUrl);
                                    }
                                    else {
                                        filesToPersist[pageDetailIndex].cumulativeFileSize = filesToPersist[pageDetailIndex].cumulativeFileSize / 2; //cumulativefilesize contains addition of previewurl also
                                    }
                                });
                            }
                        }
                        else if (topicItem.topicItemObject.activityType === Skilltron.model.Activity.ActivityTypes.VIDEO) {
                            if (activityDetail.convertedPagesInfo !== null && activityDetail.convertedPagesInfo.length > 0) {
                                activityDetail.convertedPagesInfo.forEach(function (pageDetail, pageDetailIndex) {
                                    filesToPersist.push({
                                        urls: [pageDetail.previewUrl],
                                        cumulativeFileSize: activityDetail.cumulativeFileSize,
                                        fileNameToSave: ""
                                    });
                                });
                            }
                        }
                    }
                }));
            } else if (topicItem.isLiveClass()) {
                var classUrl = topicItem.getOfflineHelperUrl();
                if (classUrl) {
                    activityAjaxCalls.push(new Skilltron.util.IFrameLoader({
                        url: classUrl,
                        callback: function (whiteboardInfo) {
                            if (whiteboardInfo.filesToDownload) {
                                filesToPersist.push.apply(filesToPersist, whiteboardInfo.filesToDownload);
                            }
                        }
                    }));
                }
            }
        }, this);
        Utils.executeInSequence(activityAjaxCalls, function (i, iterationCallback) {
            var activityAjaxCallToPerform = activityAjaxCalls[i];
            activityAjaxCallToPerform.submitRequest({
                successHandler: function () { // New callback handler which can passed as options to submitRequest()
                    iterationCallback();
                }
            });
        }, function () {
            Skilltron.app.AppHelper.hideLoadingMask();
            if (filesToPersist.length > 0) {
                this.setState({
                    downloadState: 3
                }, function () {
                    Skilltron.app.NativeAppHelper.persistFilesToDevice(this.props.lessonObject.lessonId, filesToPersist, "Lesson: " + lessonName, -1, "Skilltron.app.NativeAppHelper.signalLessonDownloadCompletion", "Skilltron.app.NativeAppHelper.signalLessonDownloadFailure");
                })
            }
            else {
                this.markLessonAsDownloaded(this.props.lessonObject.lessonId);
            }

        }, {scope: this});
    },

    markLessonAsPartiallyDownloaded: function (remainingTopicItems) {
        if (this.props.isSelected) {
            this.setState({
                newTopicItemsToSync: remainingTopicItems
            });
        }
    },

    triggerNewLessonContentDownload: function (e, newTopicItems, lessonName) {
        e.stopPropagation &&  e.stopPropagation();
        this.saveOfflineLog();
        Skilltron.app.AppHelper.showLoadingMask({
            text: "Preparing for download of new lesson content under {0}…".format(this.props.lessonObject.lessonName)
        });
        this.getTopicDetail(newTopicItems, lessonName);
    },

    markLessonAsNotDownloaded: function (lessonId) {
        if (this.props.lessonObject.lessonId === lessonId) {
            this.setState({
                downloadState: 1
            });
        }
    },
    markLessonAsDownloaded: function (lessonId) {
        if (this.props.lessonObject.lessonId === lessonId) {
            this.setState({
                downloadState: 2,
                newTopicItemsToSync: []
            }, function () {
                var alreadyDownloadedLessons = this.getDownloadedLessons();
                Skilltron.app.AppHelper.removeSyncedTopicItems("{0}-lesson-{1}".format(this.props.user.userId, this.props.lessonObject.lessonId));
                if (!alreadyDownloadedLessons.contains(this.props.lessonObject.lessonId)) {
                    alreadyDownloadedLessons.push(this.props.lessonObject.lessonId);
                    Heuristix.CoreConnector.persistDataForUser(
                        this.props.user.userName, "DOWNLOADED_LESSONS", JSON.stringify(alreadyDownloadedLessons));
                }
            });
        }
    },

    getDownloadedLessons: function () {
        var alreadyDownloadedLessonsStr = Heuristix.CoreConnector.retrievePersistedDataForUser(
            this.props.user.userName, "DOWNLOADED_LESSONS");
        var downloadedLessons = alreadyDownloadedLessonsStr ? JSON.parse(alreadyDownloadedLessonsStr) : [];
        return downloadedLessons;
    },

    triggerLessonSelection: function () {
        this.props.onLessonSelection(this.props.lessonObject.lessonId);
    },

    getlessonMetaData: function () {
        var lessonDetails = "{0} TOPICS | {1} CLASSES | {2} ACTIVITIES"
            .format(this.props.lessonObject.topicCount, this.props.lessonObject.classCount, this.props.lessonObject.activityCount);
        return (
            <div
                className={this.props.seq < 9 ? "lesson-sub-details-single-digit-sequence" : "lesson-sub-details-double-digit-sequence"}>
                {lessonDetails}
            </div>
        );
    },

    displayMoreOptions: function () {
        var canManipulateLesson = this.props.lessonObject.isMasterLesson ?
            this.props.user.canCreateMasterLessonsAndPlans() : this.props.user.canCreateLessonsAndPlans();

        var canDeliverLesson = this.props.user.canDeliverLessons();
        if ((!canManipulateLesson && !canDeliverLesson )|| Heuristix.support.isMobilePhone()) {
            return;
        }
        var optionsItems = [];
        if(canManipulateLesson){
            optionsItems.push({
                value: "editLesson",
                displayValue: S.getLocaleText("lessonPlanningView.lessonListing.editLessonOption"),
                iconCls: "icon-edit"
            });
            optionsItems.push({
                value: "deleteLesson",
                displayValue: S.getLocaleText("lessonPlanningView.lessonListing.deleteLessonOption"),
                iconCls: "icon-trash"
            });
            optionsItems.push({
                value: "reorderLesson",
                displayValue: S.getLocaleText("lessonPlanningView.lessonListing.reorderLessonOption"),
                iconCls: "icon-drag"
            });
        }

        if(canDeliverLesson){
            optionsItems.push({
                value: "launchActivities",
                displayValue: "Launch All Home Activities",
                iconCls: "icon-activities"
            });
        }

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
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

        var displayReorderIcon = (!this.props.isReorderMode) ? "hide" : "";
        return (
            <div onClick={catchClickEvent} className="lesson-details">
                <AppButton buttonIconCls="icon-drag" buttonCls={"move-icon " + displayReorderIcon}/>
                <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="lesson-planning-options-dropdown"
                                           valueRenderFunction={optionRenderer}
                                           displayTriggerRenderer={displayRenderer}
                                           onSelect={this.triggerLessonManipulationOption}
                                           items={optionsItems}/>
            </div>);
    },

    // editCurrentLessonTitle: function(lessonId){
    //   this.setState({isEditMode:true,lessonToEdit:lessonId});
    // },

    triggerLessonManipulationOption: function (selectedOption) {
        switch (selectedOption.value) {
            case "deleteLesson":
                this.setState({deleteConfirmationVisible: true});
                break;
            case "editLesson":
                this.props.editCurrentLessonTitle(this.props.lessonObject.lessonId);
                break;
            case "reorderLesson":
                this.props.enableReorderMode();
                break;
            case "launchActivities":
                if(!this.props.isSelected){
                    this.triggerLessonSelection();
                }
                this.props.onLaunchAllActivities()
            default:

        }
    },

    deleteCurrentLesson: function (e) {
        if (e) {
            e.stopPropagation();
        }
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonCreation.deleteInProgress")});
        this.cancelDeletion();

        var me = this;
        var deleteLesson = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/deleteLesson/{0}"
                .format(this.props.lessonObject.lessonId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.onDeleteCurrentLesson(me.props.lessonObject.lessonId);
            }
        });
        deleteLesson.submitRequest();
    },

    displayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.deleteConfirmationVisible) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("common.areYouSure")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.deleteCurrentLesson}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelDeletion}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },
    cancelDeletion: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({deleteConfirmationVisible: false});
    },

    checkAndDisplayLiveClassNotification: function () {
        if (!this.props.isLiveNow) {
            return;
        }
        return (
            <div className="live-class-inprogress-notification">
                <AppIcon iconCls="icon-class-in-progress"/>
                <div className="inprogress-text text-uppercase">
                    Live Class in Progress
                </div>
            </div>);
    }

});
