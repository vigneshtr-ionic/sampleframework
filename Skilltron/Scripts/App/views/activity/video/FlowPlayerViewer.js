import EarlyCompletionWarningPopup from '../../../components/EarlyCompletionWarningPopup';
import DisprzBanner from '../../../components/disprz-components/Banner/DisprzBanner';
import MarkAsCompletePopup from '../../../components/MarkAsCompletePopup';
import { checkActivityEarlyCompletion } from '../../../helpers/CheckActivityEarlyCompletion';

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.video");

SkilltronUI.view.video.FlowPlayerViewer = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        activity: React.PropTypes.object,
        videoActivity: React.PropTypes.object.isRequired,
        showProgress: React.PropTypes.bool,
        canEditSettings: React.PropTypes.bool,
        onReUpload: React.PropTypes.func,
        onDone: React.PropTypes.func,
        totalDuration: React.PropTypes.number,
        onCancel: React.PropTypes.func,
        onViewAnalytics: React.PropTypes.func,
        canEdit: React.PropTypes.bool,
        canViewAnalytics: React.PropTypes.bool,
        onBlobConversion: React.PropTypes.func,
        onBlobConversionEnd: React.PropTypes.func,
        onOfflineLoading: React.PropTypes.func,
        shouldTrackAnalytics: React.PropTypes.bool,
        isPublished: React.PropTypes.bool,
        isLearner: React.PropTypes.bool,
        estimatedDuration: React.PropTypes.number,
        onDoneValidator: React.PropTypes.func,
        durationManipulatorRenderer: React.PropTypes.func,
        isEditable: React.PropTypes.bool,
        reUpload: React.PropTypes.bool,
        moduleId: React.PropTypes.number,
        isHostedModule:React.PropTypes.bool,
        isUploadCompleted: React.PropTypes.bool,
        showMandatoryActivityPopup: React.PropTypes.func,
        canEnableBackgroundPlayOfVideoActivity: React.PropTypes.bool,
        viewState: React.PropTypes.number
    },

    _progressEventTicker: 0, // Simple counter that will increment to 4, to signal continuous playback progress indication

    getDefaultProps: function () {
        return {
            ctrCls: "",
            canEdit: false,
            isHostedModule:false,
            onReUpload: Utils.emptyFn,
            activity: null,
            onDone: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onViewAnalytics: Utils.emptyFn,
            shouldTrackAnalytics: true,
            isPublished: false,
            isLearner: true,
            estimatedDuration: 0,
            onDoneValidator: Utils.emptyFn,
            durationManipulatorRenderer: Utils.emptyFn,
            showDeleteConfirmation: false,
            isEditable: false,
            reUpload: false,
            isUploadCompleted: false,
            showMandatoryActivityPopup: Utils.emptyFn,
            canEnableBackgroundPlayOfVideoActivity: true,
            viewState: 0,
        };
    },

    getInitialState: function () {
        return {
            flowplayerInstance: null,
            videoMetaDataLoaded: false,
            videoMetaDataLoadedCallback: Utils.emptyFn,
            videoDuration: null,
            isDownloadable: this.props.videoActivity.isDownloadable || false,
            isMandatory: this.props.videoActivity.isMandatory || false,
            usageAnalyticsModel: new Skilltron.activity.model.ActivityPlaybackUsageAnalyticsModel({
                previousUsageAnalytics: this.props.videoActivity.usageAnalytics,
                activityMetaInformation: this.props.videoActivity.activityMetaInformation,
                playbackDuration: this.props.totalDuration
            }),
            interactiveQuestions: this.props.videoActivity.interactiveQuestions || [],
            toShowInteractiveQuestion: false,
            isRewatchedClip: false,
            isOffline: false,
            userSubmittedCorrectAnswers: [],
            userResponseMetaData: [],
            currentQuestionObjectForReverting: {},
            displaySeekForwardPopup: false,
            displayInteractiveQuestionTrash: false,
            newQuestionAdded: false,
            restricted: false,
            showViewsConfig: false,
            allowedViewCount: this.props.videoActivity.activityMetaInformation.allowedViewCount,
            isFullScreen: false,
            key: new Date().valueOf(),
            allowDone: false,
            selectedPlayBackSpeed: 1,
            showSettings: false,
            showReuploadConfirmation:false,
            reUploadStatus: false,
            isVideoDragged: 0,   // 1 - Dragged automatically, 2 - Manual Drag
            showVideoDragAlert: false,
            isVideoLoaded : false,
            isTracking: false,  
            timeSpentStartTime: new Date().valueOf(),
            actualTimeSpent: 0,    // In milliseconds
            showEarlyCompletionWarning: false,
            showMarkAsCompletePopup: true,
            isMarkAsCompleted: false
        };
    },
    componentDidMount: function () { 
        Skilltron.app.AppHelper.bind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.bind("corporateflow:onVideoBeforeDrag", this.setShowVideoDragAlertPopup);
        if (this.props.videoActivity.hasExceededViewingLimit(this.state.usageAnalyticsModel.viewedCount)) {
            this.setState({
                restricted: true
            }, function () {
                this.unBindEvents();
            });
            return;
        }
        var videoInfo = this.props.videoActivity.convertedPagesInfo[0];
        var videoOnlineUrl = videoInfo.pageUrl; // this will be used to play when the user is online
        var videoOfflineUrl = videoInfo.previewUrl; // this will be used to play when the user is offline
        //After splitting the filetype would be mp4 or webm or m3u8 (HLS Video URL)
        var fileType = videoOnlineUrl.split('?')[0].split(".").pop().toLowerCase();
        if (Skilltron.app.NativeAppHelper.isNativeApp() && Skilltron.app.NetworkListener.getNetworkStatus() === Skilltron.app.NetworkListener.NetworkStatus.Offline) {
            var me = this;
            Skilltron.app.ConnectivityHelper.checkServerAccess(
                function () { // Network available callback
                    me.initializePlayerWithVideo(videoOnlineUrl, fileType);
                },
                function () {  // Offline callback
                    me.props.onBlobConversion();
                    //After splitting the filetype would be either mp4 or webm
                    fileType = videoOfflineUrl.split('?')[0].split(".").pop().toLowerCase();
                    // REFACTOR THIS CODE - make this into a utility method and use it here
                    var req = new XMLHttpRequest();
                    req.open('GET', videoOfflineUrl, true); // (1) Ajax call to videoUrl, to download the video fully, before playing
                    req.responseType = 'blob';
                    req.onprogress = me.updateProgress;
                    req.onload = function () {
                        // Onload is triggered even on 404
                        // so we need to check the status code
                        me.props.onBlobConversionEnd();
                        if (this.status === 200) {
                            var videoBlob = this.response;
                            var videoDataUrl = URL.createObjectURL(videoBlob); // (2) get Video blob dataURL (IE10+)
                            me.initializePlayerWithVideo(videoDataUrl, fileType); // (3) invoke initializePlayerWithVideo(dataUrl);
                        }
                    };

                    req.onerror = function (e) { // Error
                        let dbPointer = this.props?.user?.dbPointer
                        let userId = this.props?.user?.userId;
                        console.error(`----Error on load flowplayer----${dbPointer}-${userId}`,videoOnlineUrl || "")
                        me.props.onBlobConversionEnd();
                    };

                    req.send();
                    me.setOfflineState(true);
                }
            );
        } else {
            this.initializePlayerWithVideo(videoOnlineUrl, fileType);
        }
        if (!Heuristix.support.isTablet() && !Heuristix.support.isMobilePhone()) {
            screenfull.on("change", this.checkFullscreenChange);
        }
        if (!this.props.canEnableBackgroundPlayOfVideoActivity && !this.props.videoActivity?.isAudioActivity && this.props.isLearner) {
            Skilltron.app.AppHelper.bind("appflow:setPageVisibilityChange", this.checkAndPauseVideo, false);
        }
    },

    setOfflineState: function (state) {
        this.setState({
            isOffline: state
        });
    },

    updateProgress: function (e) {
        if (e.lengthComputable) {
            var percentage = Math.round((e.loaded / e.total) * 100);
            this.props.onOfflineLoading(percentage);
        } else {
            this.props.onBlobConversionEnd();
        }
    },

    initializePlayerWithVideo: function (videoUrl, videoType) {
        // Prepare the sources object for instantiating a flowplayer
        var sources = [], userSubmittedCorrectAnswers = [];
        const lastPlayedTimelineMarkerInMs = this.state.usageAnalyticsModel?.getLastPlayedTimelineMarkerInMs();
        const seekTime = lastPlayedTimelineMarkerInMs / 1000 - 2;
        const videoSourceType = videoType;

        const isAudioActivity = this.props.videoActivity.isAudioActivity;
        if(isAudioActivity){
            videoType = `audio/${videoType}`
        } else if (videoType == "m3u8") {
            videoType = "application/x-mpegurl";
        } else {
            videoType = `video/${videoType}`;
        }
        sources.push({type: videoType, src: videoUrl});

        // TODO: Can we do this inside VideoActivity class?
        this.props.videoActivity.interactiveQuestions.forEach(function (questionItem) {
            // user's already submitted answers
            if (this.props.videoActivity.userAnsweredQuestionIds.contains(questionItem.questionId)) {
                userSubmittedCorrectAnswers.push(questionItem.timeToProjectQuestion / 1000);
            }
        }, this);

        var fpKeyValue = Skilltron.app.AppHelper.getFlowPlayerKey();

        // Create a flowplayer instance and set it in state
        var flowPlayerId = "#flowplayerEl";
        if (this.props.videoActivity.activityId) {
            flowPlayerId = "#flowplayerEl_{0}".format(this.props.videoActivity.activityId);
        }

        var isFasterPlayBackAllowed = this.props.user.isFasterPlayBackIsAllowed();
        var allowedSpeeds = [0.5, 0.75, 1, 1.5, 2];
// Checking props.activity is available to ensure its an activity video not other type (buzz/other)
        if (this.props.isLearner && (this.props.activity && this.props.videoActivity) && (!this.props.videoActivity.isComplete || (this.props.videoActivity.isComplete && !isFasterPlayBackAllowed))) {
            allowedSpeeds = [0.5, 0.75, 1];
        }

        let flowPlayerConfig = {
                clip: {
                    hlsjs: {
                        safari: true,
                        startLevel: 8,
                        recoverMediaError: true,
                        recoverNetworkError: true,
                        xhrSetup: function (xhr) {
                            if(videoUrl.toLowerCase().indexOf('video.m3u8') > -1){
                                xhr.withCredentials = true;
                            }
                        }
                    },
                    sources: sources
                },
                speeds: allowedSpeeds,
                key: fpKeyValue,
                embed: false,
                share: false,
                keyboard: true,
                fullscreen: false,
                cuepoints: this.props.videoActivity.getInteractiveQuestionLocations()
            };

        if(isAudioActivity){
            flowPlayerConfig.poster = "Images/AudioBanner.jpg";
        }
        if (videoSourceType == "m3u8"){
            flowPlayerConfig.clip.hlsjs.defaultAudioCodec = 'mp4a.40.2';
        }

        let flowplayerInstance = flowplayer(flowPlayerId, flowPlayerConfig);
        this.setState({
            flowplayerInstance: flowplayerInstance,
            userSubmittedCorrectAnswers: userSubmittedCorrectAnswers,
            isVideoDragged: (seekTime == 0 || lastPlayedTimelineMarkerInMs == 0) ? 1 : 0
        }, function () {
            this.clearContextMenu();
        });
        flowplayerInstance.bind("ready", this.setVideoDuration);
        flowplayerInstance.bind("quality", this.setVideoQualityLabel);
        flowplayerInstance.bind("resume", this.createNewUsageAnalyticsPacket);
        flowplayerInstance.bind("pause", this.updateLastUsageAnalyticsPacket);
        flowplayerInstance.bind("progress", this.handlePlaybackProgress);
        flowplayerInstance.bind("beforeseek", this.onBeforeSeek);
        flowplayerInstance.bind("seek", this.onSeek);
        flowplayerInstance.bind("speed", this.onSpeed);
        flowplayerInstance.bind("finish", this.updateLastUsageAnalyticsPacket);
        flowplayerInstance.bind("cuepoint", this.displayInteractiveQuestion);
        if(flowplayerInstance.engine?.hlsjs){
            flowplayerInstance.engine.hlsjs.on("hlsError",this.checkAndSetWarningForBuffering);
            flowplayerInstance.engine.hlsjs.on("hlsFragBuffered", this.checkAndSetWarningForBuffering);
        }
        if (this.props.shouldTrackAnalytics) {
            Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
            Skilltron.app.AppHelper.bind("appflow:beforeBack", this.checkAndPauseVideo);
        }
    },

    onSpeed: function (speed) {
        console.log(speed);
    },

    componentWillUnmount: function () {
        this.unBindEvents();
    },
    unBindEvents: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.unbind("corporateflow:onVideoBeforeDrag", this.setShowVideoDragAlertPopup);
        if (this.state.flowplayerInstance) {
            this.state.flowplayerInstance.unbind("ready", this.setVideoDuration);
            this.state.flowplayerInstance.unbind("quality", this.setVideoQualityLabel);
            this.state.flowplayerInstance.unbind("resume", this.createNewUsageAnalyticsPacket);
            this.state.flowplayerInstance.unbind("beforeseek", this.onBeforeSeek);
            this.state.flowplayerInstance.unbind("progress", this.handlePlaybackProgress);
            this.state.flowplayerInstance.unbind("seek", this.onSeek);
            this.state.flowplayerInstance.unbind("cuepoint", this.displayInteractiveQuestion);
            this.state.flowplayerInstance.unbind("pause", this.updateLastUsageAnalyticsPacket);
            this.state.flowplayerInstance.unbind("finish", this.updateLastUsageAnalyticsPacket);
            if(this.state.flowplayerInstance.engine?.hlsjs){
                this.state.flowplayerInstance.engine.hlsjs.off("hlsError",this.checkAndSetWarningForBuffering);
                this.state.flowplayerInstance.engine.hlsjs.off("hlsFragBuffered", this.checkAndSetWarningForBuffering);
            }
            // https://github.com/flowplayer/flowplayer-hlsjs/issues/57
            this.state.flowplayerInstance.stop();
            if (this.state.flowplayerInstance.engine && this.state.flowplayerInstance.engine.hlsjs !== undefined) {
                this.state.flowplayerInstance.engine.hlsjs.stopLoad();
            }
            this.state.flowplayerInstance.shutdown();
        }
        if (this.props.shouldTrackAnalytics) {
            Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
            Skilltron.app.AppHelper.unbind("appflow:beforeBack", this.checkAndPauseVideo);
        }

        if (!Heuristix.support.isTablet() && !Heuristix.support.isMobilePhone()) {
            screenfull.off("change", this.checkFullscreenChange);
        }

        if (!this.props.canEnableBackgroundPlayOfVideoActivity && !this.props.videoActivity?.isAudioActivity && this.props.isLearner) {
            Skilltron.app.AppHelper.unbind("appflow:setPageVisibilityChange", this.checkAndPauseVideo);
        }
    },

    componentDidUpdate: function () {
        var flowplayerEl = ReactDOM.findDOMNode(this.refs.flowplayerRef);
        var existingSpeedMenu = flowplayerEl.querySelector(".fp-controls .video-playback-speed-menu");
        var flowPlayerControls = flowplayerEl.querySelector(".fp-controls");
        if (this.state.flowplayerInstance && (this.props.canEdit || !this.props.isLearner) && (this.props.activity && !this.props.activity.isConsumed)) {
            var existingAddQuestionButton = flowplayerEl.querySelector(".fp-controls .add-interactive-question-btn");
            if (!existingAddQuestionButton) {
                var addQuestionButtonEl = ReactDOM.findDOMNode(this.refs.addQuestionButton);
                if (flowPlayerControls) {
                    flowPlayerControls.appendChild(addQuestionButtonEl);
                }
            }
        }
        if (!existingSpeedMenu) {
            var speedMenuEl = ReactDOM.findDOMNode(this.refs.speedMenu);
            if (flowPlayerControls) {
                flowPlayerControls.appendChild(speedMenuEl);
            }
        }
    },

    render: function () {
        var extraCls = this.props.ctrCls || "v-span-viewport-below-top-bar",
            buttonContainer = "", buttonContainerItems = this.getButtons();
    
        if (buttonContainerItems.length > 0 && !this.state.isFullScreen) {
            extraCls += " include-embed-buttons";
            buttonContainer = (
                <div key="fp-2" className={`text-center buttons-ctr ${this.props.isLearner ? 'ctr-left' : ''}`}>
                    {this.props.isLearner && this.props.viewState == 1 &&  <div className='mandatory-msg'>
                       { this.renderBanner()}
                    </div>
                    }
                    {buttonContainerItems}
                </div>);
        }

        var viewProgressIndicator = "";
        if (this.props.showProgress) {
            extraCls += " position-relative";
            if (this.props.videoActivity.isComplete) {
                viewProgressIndicator =
                    <SkilltronUI.view.video.PlaybackIndicator playbackData={[{start: 0, end: 100}]}
                                                              playbackDuration={100}/>;
            } else {
                viewProgressIndicator =
                    <SkilltronUI.view.video.PlaybackIndicator
                        playbackData={this.state.usageAnalyticsModel.getPlaybackAnalytics()}
                        playbackDuration={this.state.usageAnalyticsModel.getPlaybackDuration()}/>;
            }
        }

        var isMobileDevice = Heuristix.support.isTablet() || Heuristix.support.isMobilePhone();
        var isdevice = (isMobileDevice) ? "isTabisPhone" : "", toRender = "";
        var addQuestionCls = (this.props.canEdit && !this.props.isLearner) ? "" : "hide";
        var speedMenu = "";
        var isFasterPlayBackAllowed = this.props.user.isFasterPlayBackIsAllowed();
        var allowedOptions = [
            {value: 0.5, label: "0.5X"},
            {value: 0.75, label: "0.75X"},
            {value: 1, label: "1X"},
            {value: 1.5, label: "1.5X"},
            {value: 2, label: "2X"}
        ];
        if (this.props.isLearner && (this.props.activity && this.props.videoActivity) && (!this.props.videoActivity.isComplete || (this.props.videoActivity.isComplete && !isFasterPlayBackAllowed))) {
            allowedOptions = [
                {value: 0.5, label: "0.5X"},
                {value: 0.75, label: "0.75X"},
                {value: 1, label: "1X"}
            ];
        }

        speedMenu = <SelectControl className="video-playback-speed-menu" searchable={false}
                                   ref={"speedMenu"}
                                   options={allowedOptions} value={this.state.selectedPlayBackSpeed}
                                   clearable={false} onChange={this.setPlaybackSpeed}/>;

        if (this.state.restricted) {
            extraCls += " restricted-element";
            var limitText = S.getLocaleText("videoActivityView.flowPlayerViewer.videoOverlayQuiz.maxViewCount").format(this.props.videoActivity.activityMetaInformation.allowedViewCount);
            toRender = (
                [<SkilltronUI.util.LocalizedOverlay>
                    <div key="fp-restricted-0" className="restricted"><AppIcon iconCls={"icon-not-allowed"}/>{limitText}
                    </div>
                    ,
                    <div key="fp-restricted-1" className="text-center buttons-ctr">
                        <AppButton buttonLabel={"common.okayButton"} buttonIconCls="icon-okay"
                                   clickHandler={this.props.onCancel} /></div>
                </SkilltronUI.util.LocalizedOverlay>]);
        }
        else {
            var playerId = "flowplayerEl";
            if (this.props.videoActivity.activityId) {
                playerId = "flowplayerEl_{0}".format(this.props.videoActivity.activityId);
            }
            let flowplayerCls = this.state.isFullScreen ? "is-fullscrreen" : "";
            flowplayerCls += this.props.videoActivity.isAudioActivity ? " audio-activity-element" : "";
            toRender = (
                [<div key="fp-0"
                      className={"flowplayer fixed-controls no-toggle video-activity-element {0}".format(flowplayerCls)}
                      id={playerId} ref="flowplayerRef">
                    {this.openViewsConfigurationSettings()}
                    {this.displayImaginarySeekbar()}

                    {viewProgressIndicator}
                    {speedMenu}
                    <AppButton
                        buttonCls={"add-interactive-question-btn hidden-xs {0}".format(addQuestionCls)}
                        ref="addQuestionButton"
                        buttonLabel={S.getLocaleText("videoActivityView.flowPlayerViewer.videoOverlayQuiz.addQuestion")}
                        buttonIconCls="icon-timer"
                        clickHandler={this.addNewInteractiveQuestion}/>
                </div>,
                    <div key="fp-1" className={"flowplayer video-activity-element fp-branding"}
                         ref="flowplayerbranding">
                        {this.displayBranding()}
                    </div>,
                    buttonContainer
                ]);
        }
        return (
            <div className={"col-xs-12 document-activity-viewer video-type " + extraCls} ref="interactiveVideoRef">
                {toRender}
                {this.state.isFullScreen ?
                    <AppButton buttonCls="hidden-xs fullscreen-btn" buttonIconCls="icon-exit-fullscreen"
                               clickHandler={this.exitFullScreen}/> : ""}
                {this.renderSeekForwardPopup()}
                {this.checkAndRenderActivitySettings()}
                {this.displayInteractiveQuestionOverlay()}
                {this.checkAndRenderDeleteConfirmation()}
                {SkilltronUI.view.ActivityAssetReuploadHelper.renderReuploadConfirmation(this.state.showReuploadConfirmation,this.toggleReuploadConfirmation,this.props.onReUpload)}
                {!this.state.reUploadStatus && this.props.isUploadCompleted && SkilltronUI.view.ActivityAssetReuploadHelper.activityStatusAlert(SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.SUCCESS,this.onClosePopup,S.getLocaleText("common.video"))}
                {this.checkAndRenderVideoDragAlert()}
                {this.state.showEarlyCompletionWarning && this.checkAndRenderEarlyCompletionWarning()}
                {this.state.showMarkAsCompletePopup 
                  && this.props.isLearner 
                  && !this.props.videoActivity.isComplete && !this.props.activity?.isInProgress && this.props.viewState == 1 && <MarkAsCompletePopup onAcknowledge={this.acknowledgeMarkAsCompletePopup}
              />}
            </div>
        );
    },

    renderBanner () {
        return (
            <DisprzBanner
                uniqueId={1748947763384}
                content={S.getLocaleText("DocumentViewer.mandatoryCompletionMessage")}
                ctrCls={"mandatoryDefaultBanner"}
            />
        );
    },

    acknowledgeMarkAsCompletePopup: function() {
    this.setState({
        showMarkAsCompletePopup: false
    });
  },

    checkAndRenderVideoDragAlert () {
        let toRender = "";
        const message = (!this.props?.activity?.isMandatory && this.state.interactiveQuestions?.length > 0) ?
                        S.getLocaleText("moduleDetailedView.interactiveQuestionDragAlert") :
                        S.getLocaleText("moduleDetailedView.videoDragAlertText");
        if (this.state.showVideoDragAlert) {
            toRender = (<SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()}
                                                           ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"video-drag-alert-popup"}
                                                                 messageText={message}
                                                                 displayNoButton={false}
                                                                 yesButtonText={S.getLocaleText("common.okay")}
                                                                 onSubmit={() => this.setShowVideoDragAlertPopup()}/>
            </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    setShowVideoDragAlertPopup (value) {
        const { showVideoDragAlert, isVideoDragged } = this.state
        const showAlert = showVideoDragAlert ? false : (!value || !(isVideoDragged == 2));
        this.setState({
            showVideoDragAlert: showAlert,
            isVideoDragged: value ? 2 : isVideoDragged
        }, () => {
            if (showAlert) {
                setTimeout(() => {
                    this.state.flowplayerInstance.pause()
                }, 500);
            } else if (this.state.flowplayerInstance.paused) {
                this.state.flowplayerInstance.play()
            }
        })
    },

    setPlaybackSpeed: function (selectedSpeed) {
        this.setState({
            selectedPlayBackSpeed: selectedSpeed.value
        }, function () {
            this.state.flowplayerInstance.speed(selectedSpeed.value);
        });
    },

    displayBranding: function () {
        var toRender = "";
        var logo = LogoLoader.getLogoConfig().toplogoSmall;
        var displayName = this.props.user.getFullName();
        if (this.state.flowplayerInstance) {
            toRender = (
                <div className="fp-branding-ctrl" ref="flowplayerbrandingcontrol">
                    <div className="client-logo">
                        <img src={logo}/>
                    </div>
                    <div className="tag">
                        <div className="user-display-name"> {displayName}</div>
                        <div className="video-view-date">{new Date().toLocaleDateString()}</div>
                    </div>

                </div>);
        }
        return toRender;
    },
    toDisplayLogoOnContent: function () {
        return this.props.videoActivity.activityMetaInformation.allowedViewCount > 0;
    },

    showViewsConfiguration: function () {
        this.setState({
            showViewsConfig: true
        });
    },
    closeSettings: function (viewCountValue) {
        this.setState({
            showViewsConfig: false
        });
    },
    closeWithUpdatedSettings: function (viewCountValue) {
        this.setState({
            showViewsConfig: false,
            allowedViewCount: viewCountValue
        });
    },
    saveSettings: function () {
        var value = parseInt(this.refs.allowedViewedCount.getValue());
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("videoActivityView.flowPlayerViewer.updateSettingsInProgress")});
        var activityDataToSave = new Skilltron.model.Activity({
            activityId: this.props.videoActivity.activityId,
            activityType: Skilltron.model.Activity.ActivityTypes.VIDEO,
            metaInformation: JSON.stringify({
                allowedViewCount: value,
                durationThresholdPercentage: this.props.videoActivity.activityMetaInformation.durationThresholdPercentage
            })
        });
        var saveRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(activityDataToSave),
            callback: function () {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        saveRequest.submitRequest({
            scope: this,
            successHandler: function () {
                this.closeWithUpdatedSettings(value);
            }
        });
    },

    openViewsConfigurationSettings: function () {
        var toRender = "";
        if (this.state.showViewsConfig) {

            var contentTextPrefix = S.getLocaleText("videoActivityView.flowPlayerViewer.maxViewsAllowed");
            var contentTextSuffix = S.getLocaleText("videoActivityView.flowPlayerViewer.zeroToNoRestrictions");
            var noteText = S.getLocaleText("videoActivityView.flowPlayerViewer.viewNotesText").format(this.props.videoActivity.activityMetaInformation.durationThresholdPercentage);
            toRender = [
                <div key={"view-settings-0"} className={"settings-panel"}>
                    <AppButton buttonLabel="" buttonCls="secondary-button close-settings"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.closeSettings}/>
                    <div className={"content"}>
                        <div className={"input"}>
                            {contentTextPrefix}
                            <SkilltronUI.util.ActionInput min={0} allowOnlyNumbers={true}
                                                          ctrCls="allow-count"
                                                          value={this.state.allowedViewCount}
                                                          ref="allowedViewedCount"/>
                            <span className={"small-text"}> {contentTextSuffix}</span>
                        </div>

                        <div className={"note"}>{noteText}</div>
                        <div className={"text-center"}>

                            <AppButton buttonLabel="common.saveButton" buttonCls="save save-settings"
                                       buttonIconCls="icon-save"
                                       clickHandler={this.saveSettings}/>
                            <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button close-settings"
                                       buttonIconCls="icon-close-delete"
                                       clickHandler={this.closeSettings}/>
                        </div>
                    </div>
                </div>
            ];
        }
        return toRender;
    },
    getButtons: function () {
        var buttonContainerItems = [], keyValue = 0;
        if(this.props.isReopened && this.props.activity && this.props.activity.isConsumed){
            buttonContainerItems.push(<AppButton buttonLabel={S.getLocaleText("common.reupload")}
                                        buttonIconCls="icon-reupload"
                                        buttonCls="secondary-button reupload-activity-button hidden-xs hidden-sm hidden-md"
                                        clickHandler={this.toggleReuploadConfirmation}
                                        key={++keyValue}/>);
        }
        if (this.props.canEdit && (!this.props.isPublished || this.props.isEditable) && this.props.activity && !this.props.activity.isConsumed) {
            buttonContainerItems.push(
                <AppButton key={++keyValue} buttonLabel="common.reupload" buttonIconCls="icon-reupload"
                           buttonCls="reupload-activity-button hidden-xs hidden-sm hidden-md secondary-button"
                           clickHandler={this.props.onReUpload}/>);
            if (this.props.user.isMultiContentLanguageEnabled()) {
                buttonContainerItems.push(<AppButton key={++keyValue} buttonLabel="common.delete"
                                                     buttonIconCls="icon-reupload"
                                                     buttonCls="reupload-activity-button hidden-xs hidden-sm hidden-md secondary-button"
                                                     clickHandler={this.showDeleteConfirmation}/>)
            }
        }

        if (((this.props.activity && this.props.activity.isDownloadable) || this.props.canEditSettings) && !this.state.isOffline && Skilltron.app.SimpleFileHelper.isDownloadSupported() && !Skilltron.app.AppHelper.isInitialCreationMode()) {
            buttonContainerItems.push(
                <AppButton key={++keyValue}
                           buttonLabel={this.state.isDownloading ? "common.downloading" : "common.download"}
                           buttonIconCls="icon-save"
                           buttonCls="download-activity-button hidden-xs hidden-sm secondary-button"
                           clickHandler={this.downloadVideo}/>);
        }
        var buttonText = this.props.isLearner ? S.getLocaleText("skillDetailedView.creation.markAsCompleteLabel") : S.getLocaleText("common.saveButton");
        buttonContainerItems.push(
            <AppButton key={++keyValue} buttonLabel={buttonText} buttonIconCls="icon-okay"
                       disabled={!this.state.allowDone || this.props.videoActivity.isComplete || !(this.state.usageAnalyticsModel.isUsageAlreadyComplete() || this.state.usageAnalyticsModel.isUsageComplete())}
                       clickHandler={this.handleMarkAsComplete} uniqueId={`video-activity-save-1750681988259`} />);
        buttonContainerItems.push(
            <AppButton key={++keyValue} buttonCls="hidden-xs fullscreen-btn" buttonIconCls="icon-fullscreen"
                       clickHandler={this.makeFullScreen}/>);

        return buttonContainerItems;
    },

    checkAndRenderDeleteConfirmation: function () {
        var deleteConfirmation = "";
        if (this.state.showDeleteConfirmation) {
            var contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(function (language) {
                return language.lang === this.props.activity.contentLanguage;
            }, this);
            var deleteConfirmationMessage = contentLanguage && this.props.user.isMultiContentLanguageEnabled() ? S.getLocaleText("videoActivityView.flowPlayerViewer.videolangdelete").format(contentLanguage.display) : S.getLocaleText("videoActivityView.flowPlayerViewer.videodelete");
            deleteConfirmation = (
                <SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert onSubmit={this.deleteVideo}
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

    deleteVideo: function () {
        var me = this;
        this.setState({
            showDeleteConfirmation: false
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivityDelete", me);
        });
    },

    onDone: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.saveInProgress")});
        var me = this;
        setTimeout(function () {
            Skilltron.app.AppHelper.hideLoadingMask();
            me.props.onDone(me.props.estimatedDuration, me.state.isMandatory, me.state.isDownloadable);
        }, 2000);
    },

    handleMarkAsComplete: function () {
        let totalTimeSpent = this.handleTimeTrackingOnSubmit();
        const shouldShowEarlyCompletionWarning = checkActivityEarlyCompletion(this.props.estimatedDuration, this.props.videoActivity?.cumulativeTimeSpent, totalTimeSpent); 
        if (this.props.isLearner && shouldShowEarlyCompletionWarning) {
        this.setState({showEarlyCompletionWarning: true});
        } else {
            this.setState({isMarkAsCompleted: true}, () => this.onDone());
        }
    },
 
  cancelEarlyCompletion: function() {
    this.setState({
        showEarlyCompletionWarning: false,  
    });
  },

  confirmEarlyCompletion: function() {
    this.setState({
        showEarlyCompletionWarning: false,
        isMarkAsCompleted: true
    }, () => this.onDone());
  },

    checkAndRenderEarlyCompletionWarning: function() {
    return (
        <EarlyCompletionWarningPopup
            onConfirm={this.confirmEarlyCompletion}
            onCancel={this.cancelEarlyCompletion}
        />
    );
  },

    displayImaginarySeekbar: function () {
        var toRender = "";
        // console.log(this.state.flowplayerInstance);
        if (this.state.flowplayerInstance) {
            toRender = (
                <SkilltronUI.util.ImaginarySeekbar ref="ImaginarySeekbarComponent"
                                                   key={this.state.key}
                                                   interactiveQuestions={this.state.interactiveQuestions}
                                                   onQuestionMarkerSelection={this.displayQuestion}
                                                   onQuestionMarkerDragStop={this.adjustAndSaveProjectionTimeForQuestion}
                                                   editable={this.props.canEditSettings}
                                                   userSubmittedCorrectAnswers={this.state.userSubmittedCorrectAnswers}
                                                   totalDuration={this.state.flowplayerInstance.video.duration * 1000}/>);
        }
        return toRender;
    },

    displayInteractiveQuestionOverlay: function () {
        var toRender = "";
        var interactiveQuestion = this.state.interactiveQuestions[this.state.currentQuestionNumber - 1],
            readOnlyMode = !this.props.canEdit;
        var nextQuestionProjectsOn = 0;
        if (this.state.currentQuestionNumber < this.state.interactiveQuestions.length) {
            nextQuestionProjectsOn = this.state.interactiveQuestions[this.state.currentQuestionNumber].timeToProjectQuestion;
        }
        //if user already submitted answer
        if (interactiveQuestion) {
            if (this.props.isLearner) {
                // readOnlyMode is to preselect correct Option
                readOnlyMode = this.state.userSubmittedCorrectAnswers.contains(interactiveQuestion.timeToProjectQuestion / 1000);
            }
        }
        toRender = (
            <ReactCSSTransitionGroup key="fp-transition-0"
                                     transitionName="interactive-question-animation"
                                     transitionLeaveTimeout={300}
                                     transitionEnterTimeout={300}
            >
                {
                    (this.state.toShowInteractiveQuestion && interactiveQuestion) &&
                    <SkilltronUI.util.VideoOverlayQuizQuestion
                        videoActivityId={this.props.videoActivity.activityId}
                        interactiveQuestion={interactiveQuestion}
                        editable={!this.props.isLearner && ((this.props.isPublished) ? interactiveQuestion.isNew() : this.props.canEdit)}
                        isAnswering={true}
                        onQuestionUpdate={this.updateInteractiveQuestionsCollection}
                        onQuestionClose={this.closeQuestionOverlayAndResumePlayback}
                        onRemoveQuestion={this.removeQuestionFromQuestionsCollection}
                        readOnlyMode={readOnlyMode}
                        submitAnswerRemotely={this.submitInteractiveQuestionAnswer}
                        deletable={this.props.canEdit && this.state.displayInteractiveQuestionTrash && !interactiveQuestion.isNew() && !this.props.isPublished}
                        rewatchClipFromPreviousCuepoint={this.rewatchClipFromPreviousCuepoint}
                        nextQuestionProjectsOn={nextQuestionProjectsOn}
                        allowSelectiveEdit={!this.props.isLearner}
                    />
                }


            </ReactCSSTransitionGroup>
        );
        return toRender;
    },

    rewatchClipFromPreviousCuepoint: function (t) {
        var highestCuepoint = 0;

        this.state.flowplayerInstance.cuepoints.forEach(function (cuepoint) {
            if (cuepoint < t) {
                highestCuepoint = Math.max(cuepoint, highestCuepoint);
            }
        });

        if (highestCuepoint > 0) {
            highestCuepoint += 0.1;
        }
        this.setState({
            toShowInteractiveQuestion: false,
            isRewatchedClip: true
        }, function () {
            this.state.flowplayerInstance.seek(highestCuepoint);
            this.playFlowPlayerInstance();
        });
    },

    submitInteractiveQuestionAnswer: function (metadata, questionObject) {
        //Activity published or not , don't submit answer for master
        if (!this.props.canEditSettings) {
            // if user already submitted answer in previous sessions
            if (!this.state.userSubmittedCorrectAnswers.contains(questionObject.timeToProjectQuestion / 1000)) {
                metadata.isRewatched = this.state.isRewatchedClip;
                this.state.userResponseMetaData.push(metadata);
                if (metadata.isCorrect) {
                    this.state.userSubmittedCorrectAnswers.push(questionObject.timeToProjectQuestion / 1000);
                    var interactiveVideoResponse = {
                        interactiveVideoId: this.props.videoActivity.activityId,
                        userResponseMetadata: JSON.stringify(this.state.userResponseMetaData),
                        userId: this.props.user.userId,
                        questionId: questionObject.questionId,
                        correctOption: questionObject.questionObject.getCorrectAnswers()[0]
                    };
                    var apiToCall = "api/activity/submitInteractiveVideoResponse";
                    if (Skilltron.app.NativeAppHelper.isAndroidApp() && Skilltron.app.NetworkListener.getNetworkStatus() === Skilltron.app.NetworkListener.NetworkStatus.Offline) {
                        var key = String.format('{0}_{1}_{2}_{3}_{4}_{5}', Skilltron.app.AppHelper.getServerUrl(apiToCall),
                            this.props.videoActivity.activityId,
                            Skilltron.model.Activity.ActivityTypes.VIDEO,
                            "interactivequestionanswer",
                            this.props.user.userId,
                            questionObject.questionId);
                        Skilltron.app.OfflinePersistanceManager.persistData(this.props.user.userName, key, JSON.stringify(interactiveVideoResponse));
                        this.setState({
                            isRewatchedClip: false,
                            userResponseMetaData: []
                        });
                        return;
                    }
                    var setUserResponse = new Heuristix.AjaxCaller({
                        serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
                        callType: Heuristix.AjaxCaller.MethodTypes.POST,
                        parameterString: JSON.stringify(interactiveVideoResponse),
                        callback: function (responseText) {
                            //to-do
                            // console.log("response Received", responseText);
                        }
                    });
                    setUserResponse.submitRequest();
                    this.setState({
                        isRewatchedClip: false,
                        userResponseMetaData: []
                    });
                } else {
                    this.setState({});
                }
            }
        }
    },

    calculateTimeSpent: function() {
        const now = new Date().valueOf();
        let currentTimeSpent = now - this.state.timeSpentStartTime;
        let totalTimeSpent = this.state.actualTimeSpent + currentTimeSpent; 
        return totalTimeSpent;
    },

    pauseTimeTracking: function() {
        if(this.state.isTracking){
            let totalTimeSpent = this.calculateTimeSpent();
            this.setState({
                isTracking: false,
                timeSpentStartTime: null,
                actualTimeSpent: totalTimeSpent
            });
        return totalTimeSpent;
        }
    },

    resumeTimeTracking: function() {
        if(!this.state.isTracking) {
            const now = new Date().valueOf();
            this.setState({
                isTracking: true,
                timeSpentStartTime: now
            })
        }
    },

    pauseFlowplayerInstance: function() {
        this.state.flowplayerInstance.pause();
        this.pauseTimeTracking();
    },

    playFlowPlayerInstance: function() {
        this.state.flowplayerInstance.play();
        this.resumeTimeTracking();
    },

    createNewUsageAnalyticsPacket: function (e, player) {
        this.resumeTimeTracking();
        var usageAnalyticsModel = this.state.usageAnalyticsModel;
        //player.video.time is null for android devices
        usageAnalyticsModel.updateCurrentUsageAnalytics(true, player.video.time || 0);
        this.setState({
            usageAnalyticsModel: usageAnalyticsModel
        });
    },
    updateLastUsageAnalyticsPacket: function (e, player) {
        if(this.state.flowplayerInstance.paused){
            this.pauseTimeTracking();
        }
        var usageAnalyticsModel = this.state.usageAnalyticsModel;
        usageAnalyticsModel.updateCurrentUsageAnalytics(false, player.video.time);
        this.setState({
            usageAnalyticsModel: usageAnalyticsModel
        });
    },
    onBeforeSeek: function (e, player, target) {
        console.log("BEFORESEEK fired: seeking = ", player);

        const selectedActivity = this.props?.activity || {};
        if (this.props.isLearner && this.state.isVideoDragged == 1 && target > player.video?.time &&
            selectedActivity?.activityType == Skilltron.model.Activity.ActivityTypes.VIDEO &&
            !selectedActivity?.isCompleted && (selectedActivity?.isMandatory || this.state.interactiveQuestions.length > 0)
        ) {
            this.setShowVideoDragAlertPopup(true);
        }

        if (this.state.isVideoDragged == 0) {
            this.setState({
                isVideoDragged: 1
            })
        }

        if (player.playing) {
            this.updateLastUsageAnalyticsPacket(e, player);
        }
    },
    positionBranding: function (e, player) {
        var playbackPercentage = parseInt(player.video.time);
        this.refs.flowplayerbranding.style.visibility = "visible";
        if (playbackPercentage % 10 === 9) {
            this.refs.flowplayerbrandingcontrol.style.opacity = 0;
        }
        if (playbackPercentage % 10 === 0) { // each 10s of video playback
            if (this.positionedBranding) {
                return;
            }
            var brandingEleRect = this.refs.flowplayerbranding.getBoundingClientRect();
            var brandingCtrlRect = this.refs.flowplayerbrandingcontrol.getBoundingClientRect();
            var maxTopValue = brandingEleRect.height - brandingCtrlRect.height;
            var maxLeftValue = brandingEleRect.width - brandingCtrlRect.width;
            var topValue = parseInt(Math.random() * (maxTopValue)) + "px";
            var leftValue = parseInt(Math.random() * (maxLeftValue)) + "px";
            this.refs.flowplayerbrandingcontrol.style.top = topValue;
            this.refs.flowplayerbrandingcontrol.style.left = leftValue;
            this.positionedBranding = true;
            this.refs.flowplayerbrandingcontrol.style.opacity = 1;
        }
        else {
            this.positionedBranding = false;
        }
    },
    onSeek: function (e, player) {
        console.log("SEEK fired: seeking = " + player.seeking);

        if (player.playing) {
            this.createNewUsageAnalyticsPacket(e, player);
        }
    },
    monitorForPlaybackProgress: function (e, player) {
        // console.log("PROGRESS fired: seeking={0}; playing={1}; paused={2}".format(player.seeking, player.playing, player.paused));
        this._progressEventTicker++;
        if (this._progressEventTicker === 1) {
            if (player.seeking !== true && player.paused !== true) { // Progress event is fired with seeking without pausing the video
                console.log("Updating usage analytics for rendering playback.");
                this.updateLastUsageAnalyticsPacket(e, player);
            }
            this._progressEventTicker = 0;
        }
    },

    displayInteractiveQuestion: function (e, player, cuepoint) {
        if (!this.state.userSubmittedCorrectAnswers.contains(cuepoint.time)) {
            player.pause();
            this.findAndDisplayQuestionFromTime(cuepoint.time * 1000);
        }
    },

    handleTimeTrackingOnSubmit: function() {
        let now = new Date().valueOf();
        let totalTimeSpent;
        if(this.state.isTracking) {
            totalTimeSpent = this.calculateTimeSpent();
        }
        else {
            totalTimeSpent =  this.state.actualTimeSpent;
        }
        this.setState({
            timeSpentStartTime: this.state.isTracking ? now : null,
            actualTimeSpent: totalTimeSpent,
        }); 
        return totalTimeSpent;
    },

    updateCurrentUsageAnalytics: function (onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;

        if (this.state.flowplayerInstance && this.state.flowplayerInstance.playing) {
            this.updateLastUsageAnalyticsPacket({}, this.state.flowplayerInstance);
        }
        var totalTimeSpent = this.handleTimeTrackingOnSubmit();

        // Trigger the callback with usage analytics data
        var usageAnalyticsModel = this.state.usageAnalyticsModel;
        onUpdate({
            metaData: JSON.stringify(usageAnalyticsModel.getCurrentUsageAnalytics()),
            playbackDuration: usageAnalyticsModel.getTotalPlaybackPercentage(),
            viewedCount: this.props.videoActivity.viewedCount,
            markComplete: this.state.isVideoLoaded ? !this.props.videoActivity.isComplete && this.state.isMarkAsCompleted : false,
            actualTimeSpent: totalTimeSpent
        });
    },

    checkAndPauseVideo: function (data = {}) {
        const { isPageInactive = true } = data;
        console.log("Checking if video is playing");
        if (this.state.flowplayerInstance && this.state.flowplayerInstance.playing && isPageInactive) {
            console.log("Pausing video before back");
            this.pauseFlowplayerInstance();
        }
    },

    setVideoDuration: function (e, player, videoInfo) {
        let dbPointer = this.props?.user?.dbPointer
        let userId = this.props?.user?.userId;
        console.log(`----Video player ready----${dbPointer}-${userId}`,videoInfo?.url)
        this.setState({ isVideoLoaded: true });
        var durationInMs = parseInt(videoInfo.duration * 1000);
        this.state.usageAnalyticsModel.setPlaybackDuration(durationInMs);
        this.state.videoMetaDataLoadedCallback({
            duration: videoInfo.duration
        });
        if (!this.props.videoActivity.isComplete) {
            var lastPlayedTimelineMarkerInMs = this.state.usageAnalyticsModel.getLastPlayedTimelineMarkerInMs();
            if (lastPlayedTimelineMarkerInMs !== 0) {
                var seekTo = ((lastPlayedTimelineMarkerInMs / 1000) - 2);
                if (seekTo > 0) {
                    player.seek(seekTo)
                } else {
                    player.seek(lastPlayedTimelineMarkerInMs / 1000);
                }
            }
        }
        this.setDefaultQualityLabel(player.video.height);
        this.setState({
            usageAnalyticsModel: this.state.usageAnalyticsModel,
            videoMetaDataLoaded: true,
            videoDuration: videoInfo.duration,
            allowDone: true,
            videoMetaDataLoadedCallback: Utils.emptyFn // Set this to empty, since this has been called once now
        });
    },

    clearContextMenu: function () {
        var flowplayerEl = ReactDOM.findDOMNode(this.refs.flowplayerRef);
        var cMenu = flowplayerEl.querySelector(".fp-context-menu");
        if (cMenu) {
            cMenu.innerHTML = "";
        }
    },

    setDefaultQualityLabel: function (quality) {
        var flowplayerEl = ReactDOM.findDOMNode(this.refs.flowplayerRef);
        var qMenu = flowplayerEl.querySelector(".fp-controls > .fp-qsel");
        if (qMenu) {
            qMenu.innerHTML = "{0} ({1}p)".format(S.getLocaleText("videoActivityView.flowPlayerViewer.qualityAuto"), quality);
        }
    },

    handlePlaybackProgress: function (e, player, index) {
        // https://demos.flowplayer.com/plugins/hlsjs.html
        var hlsengine = player.engine.hlsjs;
        if (hlsengine) {
            var current = hlsengine.currentLevel,
                level = hlsengine.levels[current];
            if (level) {
                if (player.video.quality === -1) {
                    var flowplayerEl = ReactDOM.findDOMNode(this.refs.flowplayerRef);
                    var qMenu = flowplayerEl.querySelector(".fp-controls > .fp-qsel");
                    if (qMenu) {
                        if (qMenu.innerHTML.includes(S.getLocaleText("videoActivityView.flowPlayerViewer.qualityAuto"))) {
                            qMenu.innerHTML = "{0} ({1}p)".format(S.getLocaleText("videoActivityView.flowPlayerViewer.qualityAuto"), level.height);
                        }
                    }
                }
            }
        }
        if (this.props.showProgress && !this.props.videoActivity.isComplete) {
            this.monitorForPlaybackProgress(e, player);
        }
        if (this.toDisplayLogoOnContent()) {
            this.positionBranding(e, player);
        }
    },

    checkAndSetWarningForBuffering: function (e, data) {
        if (e === "hlsError" && ( data.details === "bufferStalledError" || data.details === "fragLoadError")) {
            var flowplayerEl = ReactDOM.findDOMNode(this.refs.flowplayerRef);
            var qMenu = flowplayerEl.querySelector(".fp-header");
            if (qMenu) {
                var qWarning = flowplayerEl.querySelector(".fp-header > .fp-warning");
                if (qWarning) {
                    qWarning.innerHTML = S.getLocaleText("videoActivityView.flowPlayerViewer.lowBandwidthWarning");
                }
                else {
                    qMenu.innerHTML += "<span class='fp-warning'>{0}</span>".format(S.getLocaleText("videoActivityView.flowPlayerViewer.lowBandwidthWarning"));
                }
            }
        }
        else {
            var flowplayerEl = ReactDOM.findDOMNode(this.refs.flowplayerRef);
            var qMenu = flowplayerEl.querySelector(".fp-header > .fp-warning");
            if (qMenu) {
                qMenu.parentNode.removeChild(qMenu);
            }

        }
    },

    setVideoQualityLabel: function (e, player, index) {
        var flowplayerEl = ReactDOM.findDOMNode(this.refs.flowplayerRef);
        var qMenu = flowplayerEl.querySelector(".fp-controls > .fp-qsel");
        if (qMenu) {
            var newQuality = player.video.qualities.find(function (item) {
                return item.value === index;
            });
            var qualityLabel = "";
            if (newQuality.value === -1) {
                qualityLabel = "{0} ({1}p)".format(newQuality.label, player.video.height);
            }
            else {
                qualityLabel = newQuality.label
            }
            qMenu.innerHTML = qualityLabel;
        }
    },


    getVideoDuration: function (callback) {
        if (this.state.videoMetaDataLoaded) {
            callback(this.state.videoDuration);
        } else {
            // Set the callback on the state, so that it can get called.
            this.setState({
                videoMetaDataLoadedCallback: callback
            });
        }
    },

    downloadVideo: function (e) {
        e.stopPropagation();
        var me = this;
        var userContext = this.props.isLearner ? Skilltron.app.AppHelper.UserContexts.LEARNER :  Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
        me.setState({isDownloading: true});
        var downloadFileWindow = window.open("about:blank", "_blank");
        var getVideoFileUrl = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/activity/downloadActivity/{0}?isHostedModule=${this.props.isHostedModule}&moduleId=${this.props.moduleId}&userContext=${userContext}`
            .format(this.props.videoActivity.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.setState({isDownloading: false});
                var videoUrlObj = JSON.parse(data);
                if(videoUrlObj.sharedAccessUrl){
                    downloadFileWindow.location.href = videoUrlObj.sharedAccessUrl
                }
                else{
                    downloadFileWindow.close();
                    Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.genericErrorMessage")});
                }
            }
        });
        getVideoFileUrl.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                me.setState({isDownloading: false});
                let dbPointer = this.props?.user?.dbPointer
                let userId = this.props?.user?.userId;
                console.log(`----Error on download video----${dbPointer}-${userId}`,this.props?.moduleId)
                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.genericErrorMessage")});
            }
        });
    },

    addNewInteractiveQuestion: function () {
        if (this.state.flowplayerInstance.playing) {
            this.pauseFlowplayerInstance();
        }
        var currentTimePosition = Math.round(this.state.flowplayerInstance.video.time * 1000); // Rounding off to milliseconds
        // TODO: if a question already exists in currentTimePosition, return

        var newInteractiveQuestion = new Skilltron.model.video.VideoInteractiveQuestion({
            questionObject: new Heuristix.model.quiz.MultipleChoiceQuestion({
                options: [
                    new Heuristix.model.quiz.QuizQuestionContentItem(),
                    new Heuristix.model.quiz.QuizQuestionContentItem(),
                    new Heuristix.model.quiz.QuizQuestionContentItem(),
                    new Heuristix.model.quiz.QuizQuestionContentItem()
                ]
            }),
            // if question is added at 0 seconds
            timeToProjectQuestion: currentTimePosition
        });

        var interactiveQuestions = this.state.interactiveQuestions;
        interactiveQuestions.push(newInteractiveQuestion);
        this.setState({
            currentQuestionNumber: this.state.interactiveQuestions.length,
            interactiveQuestions: interactiveQuestions,
            toShowInteractiveQuestion: true,
            displayInteractiveQuestionTrash: false,
            newQuestionAdded: true
        });
    },

    closeQuestionOverlayAndResumePlayback: function () {
        if (this.state.newQuestionAdded) {
            // removing not saved question
            var questionToRemove = this.state.interactiveQuestions[this.state.currentQuestionNumber - 1];
            this.removeQuestionFromQuestionsCollection(questionToRemove.questionId);
        }
        this.setState({
            toShowInteractiveQuestion: false,
            currentQuestionObjectForReverting: {},
            newQuestionAdded: false
        }, function () {
            this.playFlowPlayerInstance();
        });
    },

    updateInteractiveQuestionsCollection: function (isNewQuestion, updatedInteractiveQuestion, generatedQuestionId) {
        var interactiveQuestions = this.state.interactiveQuestions, existingQuestionIndex;
        if (isNewQuestion === true) {
            this.state.flowplayerInstance.addCuepoint(updatedInteractiveQuestion.timeToProjectQuestion / 1000);
            existingQuestionIndex = interactiveQuestions.findIndex(function (q) {
                return q.questionId === generatedQuestionId;
            });
        } else {
            existingQuestionIndex = interactiveQuestions.findIndex(function (q) {
                return q.questionId === updatedInteractiveQuestion.questionId;
            });
        }
        interactiveQuestions[existingQuestionIndex] = updatedInteractiveQuestion;

        this.setState({
            interactiveQuestions: interactiveQuestions,
            toShowInteractiveQuestion: false,
            newQuestionAdded: false
        }, function () {
            if (this.state.flowplayerInstance.paused) {
                this.playFlowPlayerInstance();
            }
        });
    },

    removeQuestionFromQuestionsCollection: function (questionIdToRemove) {
        var interactiveQuestions = this.state.interactiveQuestions;
        var removedQuestion = interactiveQuestions.findAndRemove(function (q) {
            return q.questionId === questionIdToRemove;
        });
        if (removedQuestion) {
            this.state.flowplayerInstance.removeCuepoint(removedQuestion.timeToProjectQuestion / 1000);
            this.setState({
                toShowInteractiveQuestion: false,
                interactiveQuestions: interactiveQuestions
            });
        }
    },

    updateDownloadState: function (isChecked) {
        this.setState({
            isDownloadable: !isChecked
        });
    },

    updateMandatoryState: function (isChecked) {
        this.setState({
            isMandatory: !isChecked
        });
    },

    displayQuestion: function (questionId) {
        //learner not allowed to view questions ahead
        //learner allowed to view question if already submitted answer
        var interactiveQuestionIndex = this.state.interactiveQuestions.findIndex(function (question) {
            return question.questionId === questionId;
        });
        var interactiveQuestion = this.state.interactiveQuestions[interactiveQuestionIndex];
        var questionTime = interactiveQuestion.timeToProjectQuestion / 1000;
        var toDisplayQuestion = (this.props.isLearner)
            ? (this.state.userSubmittedCorrectAnswers.contains(questionTime) || this.state.flowplayerInstance.video.time > questionTime)
            : (this.props.canEdit || this.props.isPublished);

        if (toDisplayQuestion) {
            this.pauseFlowplayerInstance();
            this.setState({
                currentQuestionNumber: interactiveQuestionIndex + 1,
                toShowInteractiveQuestion: true,
                displayInteractiveQuestionTrash: true
            });
        }
    },

    findAndDisplayQuestionFromTime: function (time) {
        var questionToDisplayIndex = this.state.interactiveQuestions.findIndex(function (q) {
            return (Math.round(q.timeToProjectQuestion * 100) / 100 === Math.round(time * 100) / 100);
        });

        // console.log("Storing object for reverting",questionToDisplay);
        this.setState({
            currentQuestionNumber: questionToDisplayIndex + 1,
            toShowInteractiveQuestion: true
        });
    },

    adjustAndSaveProjectionTimeForQuestion: function (questionId, adjustment) {
        var interactiveQuestions = this.state.interactiveQuestions;
        var questionToAdjust = interactiveQuestions.find(function (question) {
            return question.questionId === questionId;
        });
        questionToAdjust.setProjectionTime(questionToAdjust.timeToProjectQuestion + adjustment);
        this.updateQuestion(questionToAdjust, function () {
            this.setState({
                toShowInteractiveQuestion: false,
                interactiveQuestions: interactiveQuestions
            })
        });
    },

// TODO: Below saving code is already part of VideoOverlayQuestion, try to combine - Not high priority
    updateQuestion: function (questionToUpdate, callback) {
        callback = callback || Utils.emptyFn;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("videoActivityView.flowPlayerViewer.videoOverlayQuiz.saveInteractiveQuestionInProgess")});

        var isNew = questionToUpdate.isNew(), me = this;
        var interactiveVideoQuestionObj = {
            questionId: isNew ? 0 : questionToUpdate.questionId,
            questionObject: questionToUpdate.serializeForDataSave(),
            questionContextType: 1,
            questionContextID: this.props.videoActivityId
        };

        var saveInteractiveQuestionOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/saveInteractiveQuestionsForActivity"),
            parameterString: JSON.stringify(interactiveVideoQuestionObj),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();

                var updatedQuestion = JSON.parse(responseText);
                if (isNew) {
                    questionToUpdate.setQuestionId(updatedQuestion.questionId);
                }
                callback.call(me);
            }
        });
        saveInteractiveQuestionOperation.submitRequest();
    },
    renderSeekForwardPopup: function () {
        if (!this.state.displaySeekForwardPopup) {
            return null;
        }
        return (
            <div key="fp-seek-0" className="seekforward-popup">
                <div className="seekforward-popup-block">
                    <div className="icon-ctr">
                        <AppIcon iconCls="icon-seek-disabled" ctrCls="icon-seek-disabled"/>
                    </div>
                    <div className="summary-ctr">
                        <div className="summary-text">
                            {S.getLocaleText("videoActivityView.flowPlayerViewer.skipVideoRestriction")}
                        </div>
                    </div>
                </div>
            </div>
        );
    },

    makeFullScreen: function () {
        var element = this.refs.interactiveVideoRef;
        if (screenfull.enabled) {
            screenfull.request(element);
        }
    },

    exitFullScreen: function () {
        if (this.state.isFullScreen && screenfull.isFullscreen) {
            if (screenfull.enabled) {
                screenfull.exit();
            }
        }
    },

    checkFullscreenChange: function () {
        var me = this;
        this.setState({
            isFullScreen: screenfull.isFullscreen,
            key: new Date().valueOf()
        }, function () {
            var element = me.refs.flowplayerRef;
            if (!element.classList.contains("is-ready")) { // Flowplayer clears the required classes on fullscreen toggle, hence adding  the necessary  classes.
                element.classList.add("is-ready");
            }
            if (me.state.flowplayerInstance.paused) {
                if (!element.classList.contains("is-paused")) {
                    element.classList.add("is-paused");
                }
            } else {
                if (!element.classList.contains("is-playing")) {
                    element.classList.add("is-playing");
                }
            }
        });
    },

    openSettings: function (isAssignmentActivity) {
        if (!isAssignmentActivity) {
            this.setState({
                showSettings: true
            });
        }
    },

    hideSettings: function () {
        this.setState({
            showSettings: false
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivitySettingClose", this);
        });
    },

    getEstimatedDurationAsMins: function () {
        return this.props.estimatedDuration / 60;
    },

    checkAndRenderActivitySettings: function () {
        var activitySettings = "";
        if (this.state.showSettings) {
            var estimatedDurationAsMins = this.getEstimatedDurationAsMins();
            activitySettings = <div className={"activity-setting-overlay setting-overlay"}>
                <div className={"col-xs-4 advance-setting-alert user-alert activity-settings-container"}>
                    <div className={"popup-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("common.settings")}
                            <span className={"applicable-warning"}>
                                {S.getLocaleText("documentActivityView.learnerAnalyticsView.applicablewarning")}
                            </span>
                        </div>
                    </div>
                    <div className={"setting-container"}>
                        <div
                            className={"control-heading"}>{S.getLocaleText("documentActivityView.learnerAnalyticsView.durationofactivity")}</div>
                        <span
                            className={"duration-note"}>{S.getLocaleText("documentActivityView.learnerAnalyticsView.videodurationnote")}</span>
                        <SkilltronUI.util.Checkbox
                            checkBoxLabel={S.getLocaleText("documentActivityView.learnerAnalyticsView.allowDownload")}
                            onCheckboxChange={this.updateDownloadState}
                            checked={this.state.isDownloadable}
                            cls={"setting-row lock-settings"}/>
                        <SkilltronUI.util.Checkbox
                            checkBoxLabel={S.getLocaleText("common.mandatory")}
                            onCheckboxChange={this.updateMandatoryState}
                            checked={this.state.isMandatory}
                            cls={"setting-row mandatory-setting"}/>
                    </div>
                    <div className={"button-container"}>
                        <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                                   clickHandler={this.hideSettings}/>
                        <AppButton buttonCls={"close-icon"} buttonLabel={"common.saveButton"}
                                   clickHandler={this.saveActivitySettings}/>
                    </div>
                </div>
            </div>;
        }
        return activitySettings;
    },

    saveActivitySettings: function () {
        var me = this;
        var activityDataToUpdate = Utils.extend({}, this.props.activity);
        activityDataToUpdate.isMandatory = this.state.isMandatory;
        var settingObject = {
            activityId: this.props.videoActivity.activityId,
            isDownloadable: this.state.isDownloadable,
            isMandatory: this.state.isMandatory,
            estimatedDuration: this.props.estimatedDuration
        };
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("videoActivityView.flowPlayerViewer.updateSettingsInProgress")});
        var saveActivitySettingsRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivitySettings"),
            parameterString: JSON.stringify(settingObject),
            callback: function () {
                Skilltron.app.AppHelper.fire("corporateflow:onSelectedActivityUpdate", activityDataToUpdate);
                Skilltron.app.AppHelper.hideLoadingMask();
                me.hideSettings();
                Skilltron.app.AppHelper.fire("corporateflow:onActivitySave");
                me.props.onDone(settingObject.estimatedDuration, settingObject.isMandatory, settingObject.isDownloadable);
            }
        });
        saveActivitySettingsRequest.submitRequest({
            errorHandler: function(errorCode,errorText,responseText){
                var response = JSON.parse(responseText);
                if(response.errorCode == "NON_MANDATORY_UPDATE_NOT_ALLOWED"){
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.hideSettings();
                    var {videoActivity, showMandatoryActivityPopup} = me.props;
                    me.setState({
                        estimatedDuration: videoActivity.estimatedDuration,
                        isMandatory: videoActivity.isMandatory,
                        isDownloadable: videoActivity.isDownloadable
                    })
                    showMandatoryActivityPopup();
                }
            }
        });
    },

    getEstimatedDurationAsSecs: function (value) {
        return value * 60;
    },

    onDurationChange: function (e) {
        var value = e.target.value;
        this.props.onDurationChange(this.getEstimatedDurationAsSecs(parseInt(value)));
    },

    toggleReuploadConfirmation: function() {
        this.setState({
            showReuploadConfirmation: !this.state.showReuploadConfirmation
        })
    },

    onClosePopup(){
        this.setState({
            reUploadStatus:true
        })
    },
});
