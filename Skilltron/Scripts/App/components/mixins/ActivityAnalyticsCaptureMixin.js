Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ActivityAnalyticsCaptureMixin = {
    isAnalyticsSavingInProgress: false,
    analyticsId: null,
    analyticsTracker: null,

    /*getInitialState: function () {
        return {
            analyticsId: null,
            analyticsTracker: null
        };
    },*/

    componentDidMount: function () {
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            Skilltron.app.AppHelper.bind("appflow:analyticsIdReceived", this.startTrackingUsingAnalyticsId, this);
        }
    },

    componentWillUnmount: function () {
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            Skilltron.app.AppHelper.unbind("appflow:analyticsIdReceived", this.startTrackingUsingAnalyticsId, this);
            if (this.analyticsTracker) {
                this.analyticsTracker.kill();
            }
        }
    },

    enableAnalyticsTracking: function () {
        Skilltron.app.AppHelper.bind("appflow:analyticsIdReceived", this.startTrackingUsingAnalyticsId, this);
    },

    disableAnalyticsTracking: function () {
        Skilltron.app.AppHelper.unbind("appflow:analyticsIdReceived", this.startTrackingUsingAnalyticsId, this);
        if (this.analyticsTracker) {
            this.analyticsTracker.kill();
        }
    },

    startTrackingUsingAnalyticsId: function (analyticsId) {
        if (!this.analyticsTracker) {
            var analyticsTracker = new Heuristix.PeriodicActionTimer({
                periodicAction: this.retrieveAndPersistAnalytics,
                scope: this,
                actionInterval: 2 * 60 // every 2 mins
            });
            analyticsTracker.start();

            this.analyticsId = analyticsId;
            this.analyticsTracker = analyticsTracker;
        } else {
            this.analyticsTracker.kill(); // Just for safety
            this.analyticsTracker.start();
            this.analyticsId = analyticsId;
        }
    },

    pauseTracking: function () {   
        if (this.analyticsTracker) {
            this.analyticsTracker.kill();
            this.analyticsId = null;
        } 
    },

    updateAnalytics: function(dataToSave, isXAPI, markComplete, onUpdate){
        var me = this;
        const activityIdQuery =  this.props.youtubeActivityId ? `&activityId=${this.props.youtubeActivityId}` : "";
        var updateAnalyticsOperation = new Heuristix.AjaxCaller({ 
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/activity/updateAnalytics?moduleId=${this.props.moduleId || this.state?.moduleId}&isHostedModule=${!!this.state.moduleData?.isHostedModule}${activityIdQuery}`),
            parameterString: JSON.stringify(dataToSave),
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            headers: [{ name: "authToken", value: btoa(markComplete) }],
            failSilentlyOffline: true,
            callback: function (data) {
                me.isAnalyticsSavingInProgress = false;
                var result = JSON.parse(data);

                dataToSave.markComplete = markComplete;
                if(!isXAPI){
                    onUpdate.call(me, result, dataToSave);
                }
                else{ // For lrs activites, get completion status separate and update
                    let activityId = me.state.selectedActivity.activityId;
                    let currentModuleData = me.state.moduleData;
                    var updateAnalyticsOfLrsOperation = new Heuristix.AjaxCaller({ 
                        serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrlFromMSVC(`v1/api/activity/${me.props?.moduleId}/${activityId}/lrs/completion-status?isHostedModule=${currentModuleData?.isHostedModule}`),
                        headers: [{name: "access-token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
                        callType: Heuristix.AjaxCaller.MethodTypes.GET,
                        callback: function (data) {
                            let response = JSON.parse(data);                                

                            dataToSave.markComplete = response;
                            onUpdate.call(me, true, dataToSave);
                        }
                    });
                    updateAnalyticsOfLrsOperation.submitRequest({
                        scope: this,
                        offlineNotAvailableHandler: function () {
                            Skilltron.app.AppHelper.hideLoadingMask();
                        }
                    });                    
                }
            }
        });
        updateAnalyticsOperation.submitRequest({
            scope: this,
            offlineNotAvailableHandler: function () {
                Skilltron.app.AppHelper.hideLoadingMask();
            },
            errorHandler: function(status, statusText, responseText) {
                var response = !!responseText ? JSON.parse(responseText) : {};
                if (response.errorCode === "DIS_Quiz_007") {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("quizView.learner.quizSubmittedorInprogresserror"),
                        okButtonClickHandler: () => Skilltron.app.AppHelper.navigateToUrl("/l/landingpage")
                    });
                }else if(status != 0){ //excluding network error
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("youtubeActivityView.updateError")
                    });
                }
            }
        });
    },

    retrieveAndPersistAnalytics: function (onUpdate, stopTracking) {
        if (!this.analyticsId && !this._isYTActivity) {
            // In case this method gets called unexpectedly later, when this.state.analyticsId has already been set to null
            return;
        }
        onUpdate = onUpdate || Utils.emptyFn;

        // Fire an event, whose listener will call a callback with the data to be saved
        Skilltron.app.AppHelper.fire("appflow:analyticsReadyToSave", function (analyticsData) {  
            var markComplete = analyticsData.markComplete === true;
            
            var dataToSave = {
                analyticsId: this.analyticsId,
                metaData: analyticsData.metaData || "",
                isAccessedOnline: Skilltron.app.NativeAppHelper.isAndroidApp() ? Skilltron.app.NetworkListener.getNetworkStatus() : true, 
                closingActivity: stopTracking,
                actualTimeSpent: analyticsData.actualTimeSpent || null, 
                isXAPI: analyticsData.isXAPI || false,
                lrsConfig: analyticsData.lrsConfig || {},
                analyticsMeta: Skilltron.app.EncryptionHelper.doAESEncryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, "{0}+{1}".format(markComplete, new Date().valueOf())),
                trackingMetadata: analyticsData?.metaData 
                                    ? Skilltron.app.EncryptionHelper.doAESEncryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, analyticsData?.metaData || "")
                                    : ""
            };

            if(analyticsData?.isPassed){
                dataToSave["isPassed"] = analyticsData.isPassed;
            }

            if (Skilltron.app.NativeAppHelper.isAndroidApp() && Skilltron.app.NetworkListener.getNetworkStatus() === Skilltron.app.NetworkListener.NetworkStatus.Offline) {
                var key = String.format('{0}_{1}_{2}_{3}_{4}_{5}', Skilltron.app.AppHelper.getServerUrl("api/activity/updateAnalytics"),
                    this.state.currentActivityData.activityId,
                    this.state.currentActivityData.activityType,
                    "analyticssyncdata",
                    this.props.user.userId,
                    this.analyticsId);
                Skilltron.app.OfflinePersistanceManager.persistData(this.props.user.userName, key, JSON.stringify(dataToSave));
                onUpdate.call(this, true, dataToSave);
                return;
            }

            this.isAnalyticsSavingInProgress = true;
            this.updateAnalytics(dataToSave, analyticsData.isXAPI, markComplete, onUpdate);
        }.bind(this));
    },

    stopTracking: function (stoppingMessage, onStop, forceTracking, isYoutube= false,markYTCompletion =false) {
        onStop = onStop || Utils.emptyFn;
        forceTracking = forceTracking === true;
        if(isYoutube){//if its youtube video then no need to track while navigating back, it will be handle in willunmount
            Skilltron.app.AppHelper.showLoadingMask({ text: stoppingMessage })
            onStop.call(this, { markComplete: markYTCompletion });
            setTimeout(() => {
                Skilltron.app.AppHelper.hideLoadingMask();
            }, 1000);
            return;
        }
        if (!this.analyticsId || (!forceTracking && !Skilltron.model.User.isLearner(this.props.userContext))) {
            onStop.call(this, { markComplete: true }); // Assumption that this flow will happen only during OFFLINE mode
            return;
        }

        if (this.analyticsTracker) {
            this.analyticsTracker.kill();
        }

        // Method will be call in scope of this
        var persistAnalyticsOneLastTime = function () {
            if (this.analyticsId && (!Skilltron.app.NativeAppHelper.isAndroidApp() || (Skilltron.app.NetworkListener.getNetworkStatus() === Skilltron.app.NetworkListener.NetworkStatus.Online))) {
                Skilltron.app.AppHelper.showLoadingMask({ text: stoppingMessage });
            }
            this.retrieveAndPersistAnalytics(function (result, savedAnalyticsData) {
                Skilltron.app.AppHelper.hideLoadingMask();
                this.analyticsId = null;
                onStop.call(this, savedAnalyticsData);
                Skilltron.app.AppHelper.hideLoadingMask();
            }, true);
        };

        if (this.isAnalyticsSavingInProgress) {
            this.waitUntilSaveCompletes(persistAnalyticsOneLastTime);
        } else {
            persistAnalyticsOneLastTime.call(this);
        }
    },

    waitUntilSaveCompletes: function (onComplete) {
        if (this.isAnalyticsSavingInProgress) {
            var me = this;
            setTimeout(function () {
                me.waitUntilSaveCompletes.call(me, onComplete);
            }, 500);
        } else {
            onComplete.call(this);
        }
    }

};

