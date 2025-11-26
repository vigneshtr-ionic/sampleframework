Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.LearnerSelfPacedModuleItem = React.createClass({
    propTypes: {
        learnerModuleData: React.PropTypes.object.isRequired,
        selectable: React.PropTypes.bool,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            // progressBar: null,
            showPreRequisitesMessage: false,
            isAvailableOffline: this.getDownloadedModules().contains(this.props.learnerModuleData.moduleId)
        };
    },

    componentDidMount: function () {
        if (Skilltron.app.AppHelper.allowOfflineAccess() && this.props.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER) {
            var alreadyDownloadedModules = this.getDownloadedModules();
            if (alreadyDownloadedModules.contains(this.props.learnerModuleData.moduleId)) {
                this.setState({
                    isAvailableOffline: true
                });
            }
        }
        Skilltron.app.AppHelper.bind("corporateflow:moduleContentDownloaded", this.markModuleAsDownloaded, this);
        Skilltron.app.AppHelper.bind("corporateflow:moduleContentDownloadFailed", this.markModuleAsNotDownloaded, this);
    },
    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:moduleContentDownloadFailed", this.markModuleAsNotDownloaded, this);
        Skilltron.app.AppHelper.unbind("corporateflow:moduleContentDownloadFailed", this.markModuleAsNotDownloaded, this);

    },

    render: function () {
        /*var learnerProgress;
         if (this.props.learnerModuleData.completedActivitiesCount === 0) {
         learnerProgress =
         <div className="module-learner-progress">
         <AppButton buttonLabel="skillDetailedView.listing.startNowButton"
         buttonCls="action start-activity-button text-uppercase" buttonIconCls="icon-start"/>
         </div>;
         } else if (this.props.learnerModuleData.isModuleCompleted()) {
         learnerProgress =
         <div className="module-learner-progress">
         <AppButton buttonLabel="skillDetailedView.listing.viewAgainButton"
         buttonCls="action view-again-button text-uppercase" buttonIconCls="icon-correct"/>
         </div>;
         } else {
         var progressText = S.getLocaleText("skillDetailedView.listing.learnerSelfPacedModuleProgress",
         null, this.props.learnerModuleData.activityCount)
         .format(this.props.learnerModuleData.completedActivitiesCount,
         this.props.learnerModuleData.activityCount);
         learnerProgress =
         <div className="module-learner-progress">
         <div id={"learner-progress-{0}".format(this.props.learnerModuleData.moduleId)}
         className="progress-box"/>
         <div className="progress-text text-center">{progressText}</div>
         </div>;
         }*/

        var moduleStatsItems = [], preReqStatusDisplay = "";
        if (!this.props.selectable || this.props.learnerModuleData.canBegin()) { // Go ahead and display the benchmark widget for the learner
            if (this.props.learnerModuleData.activityCount != this.props.learnerModuleData.completedActivitiesCount) {
                var skillBenchMarkWidget = (
                    <SkilltronUI.util.PeerBenchmarkWidget key={1} ctrCls="module-peers-benchmark"
                                                          peersAheadCount={this.props.learnerModuleData.peersAheadCount}
                                                          peersCount={this.props.learnerModuleData.peersCount}/>);
                moduleStatsItems.push(skillBenchMarkWidget);
            } else {
                var activityCaption = this.props.learnerModuleData.activityCount === 1 ?
                    S.getLocaleText("common.activity") : S.getLocaleText("common.activities");
                moduleStatsItems.push(
                    <SkilltronUI.util.ScalarDisplay caption={activityCaption}
                                                    isLinear={true} ctrCls="invitees-count-info" clsName="icon-chevron"
                                                    displayValue={this.props.learnerModuleData.activityCount}/>);
            }
        } else { // Display information on the pre-requisites
            var preReqsCount = this.props.learnerModuleData.preRequisiteModules.length;
            var preRequisiteModulesDisplay = (
                <SkilltronUI.util.ScalarDisplay
                    caption={S.getLocaleText("skillDetailedView.listing.prereqModulesCaption", null, preReqsCount)}
                    key={2} isLinear={true} ctrCls="module-prereqs-info" clsName="icon-password"
                    displayValue={preReqsCount}/>);
            moduleStatsItems.push(preRequisiteModulesDisplay);
            preReqStatusDisplay = (
                <div className="ribbon-box">
                    <div className="ribbon-text">{S.getLocaleText("common.lockedUpper")}</div>
                </div>);
        }

        var activityCaption = this.props.learnerModuleData.activityCount === 1 ?
            S.getLocaleText("common.activity") : S.getLocaleText("common.activities");
        var completionBenchMark, activitiesDurationText, dueDateStatistic = "";
        if (!this.props.learnerModuleData.isModuleCompleted()) {
            completionBenchMark =
                <SkilltronUI.util.PeerBenchmarkWidget ctrCls="module-stats-item"
                                                      peersAheadCount={this.props.learnerModuleData.peersAheadCount}
                                                      peersCount={this.props.learnerModuleData.peersCount}/>;

            var completedCount = this.props.learnerModuleData.completedActivitiesCount;
            if (completedCount === 0) { // Has user finished any activity yet
                activitiesDurationText = S.getLocaleText("skillDetailedView.creation.activitiesDuration").format(this.props.learnerModuleData.activityCount,
                    activityCaption, this.props.learnerModuleData.getEstimatedDurationForAllActivities());
            } else {
                activitiesDurationText = S.getLocaleText("skillDetailedView.listing.activitiesDurationTextWithCount").format(
                    completedCount, this.props.learnerModuleData.activityCount, activityCaption,
                    this.props.learnerModuleData.getEstimatedDurationForAllActivities());
            }

            var moduleDueDate = this.props.learnerModuleData.completionDueDate;
            if (moduleDueDate) {
                dueDateStatistic = <SkilltronUI.util.DueDateStatusDisplay ctrCls="module-stats-item"
                                                                          dueDate={moduleDueDate}/>;
            }
        } else {
            completionBenchMark = this.showModuleStatistic("icon-correct",
                S.getLocaleText("skillDetailedView.listing.selfPacedModuleCompletedOn")
                    .format(moment(this.props.learnerModuleData.completedOn).format("MMM Do, YYYY")));
            activitiesDurationText = S.getLocaleText("skillDetailedView.creation.activitiesDuration").format(this.props.learnerModuleData.activityCount,
                activityCaption, this.props.learnerModuleData.getEstimatedDurationForAllActivities());
            dueDateStatistic = this.showModuleStatistic("icon-xxx", ""); // Empty place-holder
        }

        var preRequisitesMessage = "", extraCls = "",
            onModuleSelection = this.props.selectable ? this.navigateToModule : Utils.emptyFn;
        if (this.state.showPreRequisitesMessage) {
            var preReqModules = this.props.learnerModuleData.getPreRequisiteModuleNames();
            extraCls = "not-clickable";
            onModuleSelection = Utils.emptyFn;
            preRequisitesMessage = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div>
                        <div className="module-prereqs-message-text">
                            {S.getLocaleText("skillDetailedView.listing.prereqModulesMessage").format(preReqModules.join(", "))}
                        </div>
                        <AppButton buttonIconCls="icon-close-delete" buttonLabel="Dismiss"
                                   clickHandler={this.dismissPreRequisitesMessage}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        extraCls += !this.props.selectable ? "not-clickable" : "";

        return (
            <li className={"list-item module-card-item self-paced " + extraCls} onClick={onModuleSelection}>
                <div className="module-type-info text-center">
                    <AppIcon ctrCls="module-type-icon" iconCls="icon-self-paced"/>
                    <div className="module-type-label text-uppercase">
                        {S.getLocaleText("skillDetailedView.moduletypes.selfpaced")}
                    </div>
                    {preReqStatusDisplay}
                    {this.getOfflineAccessIndicator()}
                </div>
                <div className="module-info">
                    <div className="module-name text-center" title={this.props.learnerModuleData.name}>{this.props.learnerModuleData.name}</div>
                    <div className="module-type-label-inside-info">
                        {S.getLocaleText("skillDetailedView.moduletypes.selfpaced")}
                        <div className="text-capitalize" >
                          {S.getLocaleText("skillDetailedView.listing.skillNameLabel").format(this.props.learnerModuleData.skillName)}
                        </div>
                    </div>
                    <div
                        className="module-author text-uppercase text-center">{this.props.learnerModuleData.authorName}</div>
                    <div className="module-description" title={this.props.learnerModuleData.description}>{this.props.learnerModuleData.description}</div>
                    {dueDateStatistic}
                    {this.showModuleStatistic("icon-info", activitiesDurationText)}
                    {completionBenchMark}
                </div>
                {preRequisitesMessage}
                {this.checkAndDisplayModuleImage()}
            </li>);
    },

    checkAndDisplayModuleImage: function () {
        var moduleImage = "";
        if (this.props.learnerModuleData.moduleImageUrl) {
            moduleImage = <img className="module-image" src={this.props.learnerModuleData.moduleImageUrl}/>;
        }
        return moduleImage;
    },

    getOfflineAccessIndicator: function () {
        var toRender = "";
        if (Skilltron.app.AppHelper.allowOfflineAccess() && this.props.user.toAllowOfflineAccess()) {
            if (this.state.isAvailableOffline) {
                toRender = <AppButton buttonCls="offline-btn " buttonIconCls="icon-view-offline"
                                      disabled={true}/>;
            }
            else if (this.state.isDownloadInProgress) {
                toRender = <div className="item-icon offline-loading-spinner loading-spinner"></div>;
            } else {
                toRender = <AppButton buttonCls="offline-btn" buttonIconCls="icon-make-offline"
                                      clickHandler={this.makeModuleOffline}/>;
            }
        }
        return toRender;
    },

    /*componentDidUpdate: function () {
     if (this.props.learnerModuleData.completedActivitiesCount === 0) {
     return;
     }

     if (!this.props.learnerModuleData.isModuleCompleted() && this.props.learnerModuleData.completedActivitiesCount > 0) {
     var fraction = this.props.learnerModuleData.completedActivitiesCount / this.props.learnerModuleData.activityCount;
     this.state.progressBar.animate(fraction, {
     duration: 500,
     step: function (state, circle) {
     circle.setText("{0}%".format((circle.value() * 100).toFixed(0)));
     }
     });
     }
     },*/

    showModuleStatistic: function (iconCls, content) {
        return (
            <div className="module-stats-item">
                <AppIcon ctrCls="item-icon" iconCls={iconCls}/>
                <div className="item-content">{content}</div>
            </div>
        );
    },

    navigateToModule: function () {
        if (!this.props.learnerModuleData.canBegin()) {
            this.setState({
                showPreRequisitesMessage: true
            });
            return;
        }

        var moduleData = Utils.extend({}, this.props.learnerModuleData);
        Skilltron.app.AppHelper.fire("appflow:modulechosen", new Skilltron.model.skill.SkillModule(moduleData));
        Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(this.props.learnerModuleData.moduleId), true);
    },

    dismissPreRequisitesMessage: function () {
        this.setState({
            showPreRequisitesMessage: false
        });
    },

    saveOfflineLog: function () {
        var offlineLogOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/saveOfflineLog/{0}/{1}"
                .format(this.props.learnerModuleData.moduleId, 1)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (response) {

            }
        });
        offlineLogOperation.submitRequest();
    },

    makeModuleOffline: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.listing.selfpacedModuleDownloadingMessage").format(this.props.learnerModuleData.name)
        });
        this.saveOfflineLog();
        var me = this;
        var getActivitiesWithModuleDetailRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getModuleWithActivitiesForLearner/{0}/{1}"
                .format(this.props.learnerModuleData.moduleId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (modulesAndActivities) {
                var skillModuleData = JSON.parse(modulesAndActivities), activities = [];
                skillModuleData.activities.forEach(function (activityData) {
                    activities.push(new Skilltron.model.LearnerActivity(activityData));
                });
                me.getActivityDetail(activities);
            }
        });
        getActivitiesWithModuleDetailRequest.submitRequest();
    },

    getActivityDetail: function (activities) {
        var filesToPersist = [], activityAjaxCalls = [], totalFilesSize = 0;
        activities.forEach(function (activity) {
            var apiToCall = activity.getApiMethodByActivityType(false,Skilltron.model.User.isLearner(this.props.userContext));
            activityAjaxCalls.push(new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                userName: this.props.user.userName,
                headers: [{name: "For-Offline-Use", value: "true"}],
                callback: function (activityDetail) {
                    activityDetail = JSON.parse(activityDetail);
                    if (activity.activityType === Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD) {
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
                    else if (activity.activityType === Skilltron.model.Activity.ActivityTypes.VIDEO) {
                        const decryptedUsageAnalytics = Skilltron.app.EncryptionHelper.doAESDecryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, activityDetail?.learnerUsageAnalytics || "");
                        const parsedUsageAnalytics = JSON.parse(decryptedUsageAnalytics || "[]");
                        activityDetail.usageAnalytics = parsedUsageAnalytics;
                        activityDetail.learnerUsageAnalytics = parsedUsageAnalytics;
                        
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
                    isDownloadInProgress: true
                }, function () {
                    Skilltron.app.NativeAppHelper.persistFilesToDevice(this.props.learnerModuleData.moduleId, filesToPersist, "Module: " + this.props.learnerModuleData.name, -1, "Skilltron.app.NativeAppHelper.signalModuleDownloadCompletion", "Skilltron.app.NativeAppHelper.signalModuleDownloadFailure");

                })
            }
        }, {scope: this});
    },
    markModuleAsNotDownloaded: function (moduleId) {
        if (this.props.learnerModuleData.moduleId === moduleId) {
            this.setState({
                isAvailableOffline: false,
                isDownloadInProgress: false
            });
        }
    },
    markModuleAsDownloaded: function (moduleId) {
        if (this.props.learnerModuleData.moduleId === moduleId) {
            this.setState({
                isAvailableOffline: true,
                isDownloadInProgress: false
            }, function () {
                var alreadyDownloadedModules = this.getDownloadedModules();
                if (!alreadyDownloadedModules.contains(this.props.learnerModuleData.moduleId)) {
                    alreadyDownloadedModules.push(this.props.learnerModuleData.moduleId);
                    Heuristix.CoreConnector.persistDataForUser(
                        this.props.user.userName, "DOWNLOADED_MODULES", JSON.stringify(alreadyDownloadedModules));
                }
            });
        }
    },

    getDownloadedModules: function () {
        var alreadyDownloadedModulesStr = Heuristix.CoreConnector.retrievePersistedDataForUser(
            this.props.user.userName, "DOWNLOADED_MODULES");

        var downloadedModules = alreadyDownloadedModulesStr ? JSON.parse(alreadyDownloadedModulesStr) : [];
        return downloadedModules;
    }

});
