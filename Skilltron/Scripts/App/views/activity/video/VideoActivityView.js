import { parseContentForQuizGeneration } from "../../../helpers/GenAiGenerationHelper/GenAiParserForQuiz";
import { isJSON } from "../../../helpers/JsonHelper";
import { cleanupPageVisibilityListeners, setupIsPageActive } from "../../../helpers/PageVisibilityHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.video")

SkilltronUI.view.video.VideoActivityView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        isNew: React.PropTypes.bool,
        activity: React.PropTypes.object,
        videoActivityId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool.isRequired,
        onDone: React.PropTypes.func,
        duration: React.PropTypes.number,
        forceActivityTracking: React.PropTypes.bool,
        isPersonalized: React.PropTypes.bool,
        defaultToAnalyticsMode: React.PropTypes.bool,
        subjectId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        onCancel: React.PropTypes.func,
        isEditable: React.PropTypes.bool,
        isHostedModule:React.PropTypes.bool,
        activities: React.PropTypes.array,
        isReopened: React.PropTypes.bool,
        moduleType: React.PropTypes.number,
        showMandatoryActivityPopup: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            forceActivityTracking: false,
            isPersonalized: false,
            defaultToAnalyticsMode: false,
            isEditable: false,
            isHostedModule:false,
            activities: [],
            isReopened: false,
            moduleType: null,
            showMandatoryActivityPopup: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            exists: true,
            viewState: this.props.isNew ? 1 : null, // 1 - File Selection view, 2 - File Processing Progress, 3 - Video Viewing , 4 - Analytics
            fileObject: null,
            videoActivity: null,
            videoDuration: null,
            inReUploadMode: false,
            isOfflineLoad: false,
            offlineLoadingProgress: 0,
            fromContentVault: false,
            showAnalytics: this.props.defaultToAnalyticsMode,
            isFullScreen: this.props.defaultToAnalyticsMode,
            reUpload: false,
            isUploadCompleted: false
        };
    },

    componentWillUnmount: function () {
        this._isMounted = false;
        Skilltron.app.AppHelper.unbind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.unbind("corporateflow:activityAnalyticsClicked", this.viewVideoAnalytics);
        Skilltron.app.AppHelper.unbind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.fire("corporateflow:onAssetDetailsUpdate", null);
        this.props.setShowVideoDragAlertIcon(false);
        this.props.isLearner && cleanupPageVisibilityListeners();
    },

    componentDidMount: function () {
        this._isMounted = true;
        // Event to handle close button in Creation
        Skilltron.app.AppHelper.bind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.bind("corporateflow:activityAnalyticsClicked", this.viewVideoAnalytics);
        Skilltron.app.AppHelper.bind("corporateflow:activitySettingClicked", this.openSettings);
        if (this.props.isNew) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            });
            return;
        }

        var me = this;
        let callbackFun = (data)=> {
            if (me._isMounted) {
                var videoDetails = JSON.parse(data), videoActivityDetails;
                if (Skilltron.app.NativeAppHelper.isAndroidApp() && Skilltron.app.NetworkListener.getNetworkStatus() === Skilltron.app.NetworkListener.NetworkStatus.Offline) {
                    videoDetails.analyticsId = "offline_" + parseInt(Math.random() * 100000);
                    var key = String.format('{0}_{1}_{2}', videoDetails.activityId, Skilltron.model.Activity.ActivityTypes.VIDEO, "analyticssyncdata");
                    var offlineAnalyticsStringData = Skilltron.app.NativeAppHelper.getOfflineSyncData(key, "syncdata");
                    if (offlineAnalyticsStringData) {
                        var offlineAnalyticsData = JSON.parse(offlineAnalyticsStringData);
                        var usageAnalytics = [];
                        for (var analyticsKey in offlineAnalyticsData) {
                            var analyticsObj = JSON.parse(offlineAnalyticsData[analyticsKey]);
                            usageAnalytics.push(analyticsObj.metaData);
                        }
                    }
                    videoDetails.usageAnalytics.push.apply(videoDetails.usageAnalytics, usageAnalytics);

                    var interactiveVideoKey = String.format('{0}_{1}_{2}', videoDetails.activityId, Skilltron.model.Activity.ActivityTypes.VIDEO, "interactivequestionanswer");
                    var interactiveAnswerStringData = Skilltron.app.NativeAppHelper.getOfflineSyncData(interactiveVideoKey, "syncdata");
                    if (interactiveAnswerStringData) {
                        var offlineAnswerData = JSON.parse(interactiveAnswerStringData);
                        var answeredQuestions = [];
                        for (var questionKey in offlineAnswerData) {
                            var splittedKeys = questionKey.split("_");
                            var questionId = splittedKeys[splittedKeys.length - 1];
                            answeredQuestions.push(parseInt(questionId));
                        }
                        videoDetails.userAnsweredQuestionIds.push.apply(videoDetails.userAnsweredQuestionIds, answeredQuestions);
                    }
                }
                if (videoDetails.convertedPagesInfo && videoDetails.convertedPagesInfo.length > 0) {
                    videoActivityDetails = new Skilltron.model.video.VideoActivity(videoDetails, me.props.user);
                    videoActivityDetails.isEmbedded = true;
                    if (videoDetails.analyticsId) {
                        Skilltron.app.AppHelper.fire("corporateflow:activityDetailFetched", true);
                        Skilltron.app.AppHelper.fire("appflow:analyticsIdReceived", videoDetails.analyticsId);
                    }
                }

                if (videoDetails?.interactiveQuestions.length > 0) {
                    me.props.setShowVideoDragAlertIcon(true);
                }

                if (videoActivityDetails) {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        viewState: (me.props.defaultToAnalyticsMode) ? 4 : 3,
                        videoActivity: videoActivityDetails
                    });
                    const videoURL = videoActivityDetails.isAudioActivity
                                        ? videoDetails.convertedPagesInfo[0]?.pageUrl
                                            : videoDetails.originalUrl;
                    const metaData = {
                        fileName: Skilltron.app.AppHelper.getFileNameFromURL(videoURL)
                    }
                    Skilltron.app.AppHelper.fire("corporateflow:onAssetDetailsUpdate", metaData);
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        viewState: 1
                    });
                }
            }

        }
        this.props.isLearner && setupIsPageActive();
        this.retriveVideoActivity(this.props.videoActivityId,callbackFun);
    },

    retriveVideoActivity(videoActivityId,callbackFun = Utils.emptyFn){
        let getVideoActivityDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getVideoActivityDetails/{0}/{1}/{2}?secure=true&moduleId={3}&isHostedModule={4}"
                .format(videoActivityId,
                 this.props.forceActivityTracking,
                  this.props.isLearner,
                  this.props.moduleId,
                  this.props.isHostedModule)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: (response) => {
                let data = JSON.parse(response || "{}");
                const decryptedUsageAnalytics = Skilltron.app.EncryptionHelper.doAESDecryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, data?.learnerUsageAnalytics || "");
                const parsedUsageAnalytics = JSON.parse(decryptedUsageAnalytics || "[]");
                data.usageAnalytics = parsedUsageAnalytics;
                data.learnerUsageAnalytics = parsedUsageAnalytics;
                callbackFun(JSON.stringify(data));
            } 
        });
        getVideoActivityDetails.submitRequest();
    },

    openSettings: function () {
        // This handler is needed here, since the flowplayer may not be initiated on video upload complete
    },

    showFetchingMessage: function () {
        var msg = (this.state.viewState === 2) ? S.getLocaleText("videoActivityView.embedVideoInProgress") : S.getLocaleText("videoActivityView.fetchInProgress");
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar", msg, true);
    },

    showEmptyData: function () {
        var emptyContent,
            ctrCls = "col-xs-12 " + (this.props.ctrCls || "v-span-viewport-below-top-bar");
        if (!this.state.exists) {
            emptyContent = this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
                S.getLocaleText("videoActivityView.invalidVideoActivityId"));
        } else if (this.state.viewState === 1) {
            var vaultConfig = Skilltron.app.SimpleFileHelper.getContentVaultConfig(this.props.user, 1, this.props.subjectId);
            var contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(function (language) {
                return language.lang === this.props.activity.contentLanguage;
            }, this);
            var selectionMessage = contentLanguage && this.props.user.isMultiContentLanguageEnabled() ? S.getLocaleText("videoActivityView.splashscreenselectionmessage").format(contentLanguage.display) : S.getLocaleText("splashView.documentSelectionSplashView.chooseFile");
            const {SupportedAudioFileExtensions} = Skilltron.model.FileProcessing;
            const maxFileSizeInMBByExtension = SupportedAudioFileExtensions.reduce( (acc, cur) => ({...acc, [cur] : 50}), {}); // setting max file size(50 MB) for all audio file extensions
            emptyContent = (<SkilltronUI.view.document.DocumentSelectionSplashView
                                ctrCls={ctrCls}
                                selectionMessage={selectionMessage}
                                contentVaultConfig={vaultConfig}
                                onClosePanel={this.props.onCancel}
                                isCloseBtnNeeded={true}
                                onReadyFromContentVault={this.processSelectedFileFromContentVault}
                                allowContentVaultUpload={this.props.user.isK12Segment()}
                                user={this.props.user}
                                onReadyForUpload={this.processSelectedFile}
                                fileCategory={2}
                                activity={(this.props.isNew || this.state.videoActivity == null) ? this.props.activity :this.state.videoActivity}
                                activities={this.props.activities}
                                retriveActivity={this.retriveVideoActivity}
                                reUpload={this.state.reUpload}
                                maxFileSizeInMBByExtension={maxFileSizeInMBByExtension}
                                />);
        } else if (this.state.viewState === 2) {
            emptyContent =
                <SkilltronUI.view.document.FileUploadProcessor ctrCls={ctrCls}
                                                               fileContextId={this.props.videoActivityId}
                                                               fileContextType={Skilltron.model.FileProcessing.FileContextTypes.ACTIVITY}
                                                               uploadProgressFraction={0.75}
                                                               fileObject={this.state.fileObject}
                                                               fromContentVault={this.state.fromContentVault}
                                                               onProcessAborted={this.goBackToFileSelection}
                                                               onProcessComplete={this.viewVideoActivity}
                                                               autoTriggerProcessCompleteHandler={true}
                                                               activityType={Skilltron.model.Activity.ActivityTypes.VIDEO}
                                                               reUpload={this.state.reUpload}/>;
        }

        return emptyContent;
    },

    toggleFullScreen: function () {
        var isFullScreen = !this.state.isFullScreen;
        this.setState({
            isFullScreen: isFullScreen
        }, function () {
            var videoAnalytics = this.refs.videoanalytics;
            if (videoAnalytics) {
                videoAnalytics.initializeChart();
            }
        });
    },

    showData: function () {
        if (this.state.showAnalytics === true) {
            return <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay analytics-overlay {0}".format(this.state.isFullScreen ? "fullscreen-overlay" : "")}>
                <div className={"overlay-container"}>
                    <div className={"overlay-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("videoActivityView.learnerAnalytics.videoAnalyticsLabel")}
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
                                clickHandler={this.hideVideoAnalytics}/>
                        </div>
                    </div>
                    <div className={"overlay-body"}>
                        <SkilltronUI.view.video.VideoActivityLearnerAnalyticsView ctrCls={this.props.ctrCls}
                                                                                  ref={"videoanalytics"}
                                                                                  user={this.props.user}
                                                                                  onDone={this.onDone}
                                                                                  moduleId={this.props.moduleId}
                                                                                  videoActivity={this.state.videoActivity}
                                                                                  onBackToVideo={this.goBackToVideo}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>;
        }

        var ctrCls = "col-xs-12 " + (this.props.ctrCls || "v-span-viewport-below-top-bar");
        var canEdit = !this.props.isLearner
            // && !this.state.videoActivity.isPublished
            && this.props.user.canEditActivity(this.state.videoActivity, this.props?.moduleType);
        var canEditSettings = !this.props.isLearner && this.props.user.canEditActivitySettings(this.props?.moduleType);
        var canViewAnalytics = !this.props.isLearner && this.state.videoActivity.isPublished;
        var offlineLoadingOverlay = this.renderOfflinLoadingMessage();
        const canEnableBackgroundPlayOfVideoActivity = false;
        var toRender = "";
        var flowPlayerComponentProps = {
            key: "flowplayer",
            ref: "videoViewer",
            activity: this.props.activity,
            videoActivity: this.state.videoActivity,
            ctrCls: ctrCls,
            user: this.props.user,
            showProgress: this.props.forceActivityTracking || this.props.isLearner,
            onReUpload: this.proceedToReUpload,
            isPublished: this.state.videoActivity.isPublished,
            isLearner: this.props.isLearner,
            onDone: this.onDone,
            totalDuration: this.props.duration,
            onCancel: this.props.onCancel,
            canEditSettings: canEditSettings,
            onViewAnalytics: this.viewVideoAnalytics,
            onBlobConversion: this.showLoadingMessage,
            onOfflineLoading: this.updateOfflineLoadProgress,
            onBlobConversionEnd: this.hideLoadingMessage,
            canViewAnalytics: canViewAnalytics,
            canEdit: canEdit,
            isEditable: this.props.isEditable,
            isReopened: this.props.isReopened,
            reUpload: this.state.reUpload,
            isHostedModule:this.props.isHostedModule,
            moduleId:this.props.moduleId,
            isUploadCompleted: this.state.isUploadCompleted,
            showMandatoryActivityPopup: this.props.showMandatoryActivityPopup,
            canEnableBackgroundPlayOfVideoActivity,
            viewState: 1, // 1. Activity view
        };
        return (
            <div className="videoplayer-container">
                {offlineLoadingOverlay}
                <SkilltronUI.view.activity.WithActivityDurationState
                    ref="videoViewer"
                    component={SkilltronUI.view.video.FlowPlayerViewer}
                    componentProps={flowPlayerComponentProps}
                    methodsReferenced={["getVideoDuration"]}
                />
            </div>);
    },

    processSelectedFile: function (fileObject) {
        this.setState({
            viewState: 2,
            fileObject: fileObject,
            fromContentVault: false
        });
    },

    processSelectedFileFromContentVault: function (fileData) {
        this.setState({
            viewState: 2,
            fileObject: fileData,
            fromContentVault: true
        });
    },

    goBackToFileSelection: function () {
        this.setState({
            viewState: 1,
            fileObject: null
        });
    },

    proceedToReUpload: function () {
        this.setState({
            viewState: 1,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            inReUploadMode: true,
            reUpload : this.props.isReopened && this.props.activity.isConsumed,
            isUploadCompleted: false,
            ...(this.props.isReopened?{}:{videoActivity: null})
        });
    },

    showLoadingMessage: function () {
        this.setState({
            isOfflineLoad: true
        });
    },

    renderOfflinLoadingMessage: function () {
        if (this.state.isOfflineLoad) {
            var offlineLoadMsg = (this.state.offlineLoadingProgress > 0) ? S.getLocaleText("videoActivityView.offlineLoadingMessage").format(this.state.offlineLoadingProgress) : S.getLocaleText("videoActivityView.retrievingVideoProgress");
            return <SkilltronUI.util.LocalizedOverlay key={"flowplayeroverlay"}>
                <div className="module-buttons-container">
                    <div className="heading-text">
                        {offlineLoadMsg}
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
    },

    updateOfflineLoadProgress: function (percentage) {
        this.setState({
            offlineLoadingProgress: percentage
        });
    },

    hideLoadingMessage: function () {
        this.setState({
            offlineLoadingProgress: 0,
            isOfflineLoad: false
        });
    },

    viewVideoActivity: function (completionMode, processedFileConfig) {
        var videoActivityDetails = new Skilltron.model.video.VideoActivity({
            activityId: processedFileConfig.contextId,
            convertedPagesInfo: processedFileConfig.convertedPagesInfo,
            isEmbedded: false,
            isMandatory: this.props.activity.isMandatory,
            isDownloadable: this.props.user.canDownloadActivity(),
            isPersonalized: this.props.isPersonalized,
            extension: processedFileConfig.extension
        }, this.props.user);

        /**
         * isPersonalized property is set here, soon after file is processed , file is set properly on VideoActivity model class
         */
        var me = this;
        this.setState({
            viewState: 3,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            fileObject: null,
            videoActivity: videoActivityDetails
        }, function () {
            if(me.props.user.isGenAiQuizAuthoringEnabled() 
                && Skilltron.model.FileProcessing.SupportedParserFileExtension.contains(videoActivityDetails.extension.toLowerCase())
                && me.props.activity.volume <= Skilltron.model.FileProcessing.VideoLimitForParserInMts){
                    me.parseActivityForGenAi();
                    me.updateActivityDetail();
            }
            else {
                me.updateActivityDetail();
            }
        });
    },

    parseActivityForGenAi: function() {
        const payload = {
            serverAPI: Skilltron.app.AppHelper.getMonolithApiUrl("") || Skilltron.app.AppHelper.getServerUrl(""),
            modularAPI: Skilltron.app.AppHelper.getModularMonolithApiUrlFromMSVC("") ||  Skilltron.app.AppHelper.getModularMonolithApiUrl(""),
            dbPointer: this.props.user.dbPointer.toLowerCase(),
            moduleType: this.props.moduleType,
            moduleId: this.props.moduleId,
            activityIds: [
              this.props.activity.activityId
            ],
            raiseEvent: true
        }

        parseContentForQuizGeneration(payload)
            .then(() => {
                var metaData = isJSON(this.props.activity.metaInformation) ? JSON.parse(this.props.activity.metaInformation) : {};
                metaData.activityParsingStatus = Skilltron.model.Activity.ActivityParsingStatus.IN_PARSING_QUEUE;
                this.props.activity.setMetaInformation(JSON.stringify(metaData));
            })
    },

    updateActivityDetail: function (activityParsingStatus = undefined) {
        var me = this, inReUploadMode = this.state.inReUploadMode, videoActivityDetails = this.state.videoActivity;
        if (this.props.isNew || inReUploadMode) {
            me.refs.videoViewer.getVideoDuration(function (videoMetaData) {
                var duration = Math.ceil(videoMetaData.duration || videoMetaData); // in seconds
                var activityDataToSave = new Skilltron.model.Activity({
                    activityId: me.props.videoActivityId,
                    activityType: Skilltron.model.Activity.ActivityTypes.VIDEO,
                    volume: duration,
                    isMandatory: me.props.activity.isMandatory
                });
                activityDataToSave.activityParsingStatus = activityParsingStatus;
                me.setState({
                    videoDuration: duration,
                    isUploadCompleted: me.props.activity.isConsumed,
                    inReUploadMode: false,
                });

                var updateActivityOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
                    parameterString: JSON.stringify(activityDataToSave),
                    callback: function (data) {
                        var updateResult = JSON.parse(data);
                        videoActivityDetails.isValid = true;
                        Skilltron.app.AppHelper.fire("corporateflow:onActivityUpdate", videoActivityDetails);
                        console.log("Volume for Video Activity (Id = {0}) has been updated to {1}."
                            .format(me.props.videoActivityId, duration));
                    }
                });
                updateActivityOperation.submitRequest();
                // Automatically update the Estimated Duration field using the 'duration'
                me.refs.videoViewer.updateEstimatedDuration(activityDataToSave.getInitialValueForEstimatedDuration(), true, "videoViewer");
                me.props.onDone({
                    activityVolume: duration,
                    estimatedDuration: duration,
                    isMandatory: me.state.isMandatory,
                    isActivityValid: me.isVideoActivityValid()
                });
            });
        }
    },

    viewVideoAnalytics: function () {
        this.setState({
            showAnalytics: true
        });
    },

    hideVideoAnalytics: function () {
        this.setState({
            showAnalytics: false,
            isFullScreen: false
        });
    },

    goBackToVideo: function () {
        this.setState({
            viewState: 3
        });
    },

    onDone: function (estimatedDuration, isMandatory) {
        this.props.onDone({
            activityVolume: this.state.videoDuration,
            estimatedDuration: estimatedDuration,
            isMandatory: isMandatory,
            isActivityValid: this.isVideoActivityValid()
        });
    },

    isVideoActivityValid: function () {
        return this.props.user.isK12Segment() || this.state.videoDuration > 0 || (this.state.videoActivity && this.state.videoActivity.isValid);
    }

});
