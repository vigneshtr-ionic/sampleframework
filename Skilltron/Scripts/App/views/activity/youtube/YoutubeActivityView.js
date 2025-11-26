Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.youtube");

import DisprzBanner from '../../../components/disprz-components/Banner/DisprzBanner';
import EarlyCompletionWarningPopup from '../../../components/EarlyCompletionWarningPopup';
import FloatingMessageBox from '../../../components/FloatingMessageBox';
import InfoIconTooltip from '../../../components/InfoIconTooltip';
import MarkAsCompletePopup from '../../../components/MarkAsCompletePopup';
import { checkActivityEarlyCompletion } from '../../../helpers/CheckActivityEarlyCompletion';

SkilltronUI.view.youtube.YoutubeActivityView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin, SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.ActivityAnalyticsCaptureMixin],
    playStartTimestamp : 0,
    thresholdCheckInterval:null,
    propTypes: {
        ctrCls: React.PropTypes.string,
        isNew: React.PropTypes.bool,
        youtubeActivityId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool.isRequired,
        onDone: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        onSaveComplete: React.PropTypes.func,
        forceActivityTracking: React.PropTypes.bool,
        isPersonalized: React.PropTypes.bool,
        estimatedDuration: React.PropTypes.number,
        onDoneValidator: React.PropTypes.func,
        moduleId:React.PropTypes.number,
        isHostedModule:React.PropTypes.bool,
        durationManipulatorRenderer: React.PropTypes.func,
        isEditable: React.PropTypes.bool,
        activity: React.PropTypes.object,
        moduleType: React.PropTypes.number,
        showMandatoryActivityPopup: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onSaveComplete: Utils.emptyFn,
            forceActivityTracking: false,
            estimatedDuration: 0,
            onDoneValidator: Utils.emptyFn,
            durationManipulatorRenderer: Utils.emptyFn,
            isEditable: false,
            moduleType: null,
            showMandatoryActivityPopup: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1. adding new video url  2. preview mode 3. preview after save.
            videoDuration: null,
            youtubeMetaInformation: "",
            videoUrl: this.props.videoUrl || "",
            videoId: "",
            pageTitle: "",
            showPreview: false,
            isMandatory: true,
            isPublished: false,
            isPersonalized: this.props.isPersonalized || false, // ONLY FOR EDU FLOW
            showSettings: false,
            showDeleteConfirmation: false,
            showMandatoryActivityPopup: Utils.emptyFn,
            isMarkedAsComplete: false,
            isVideoPlaybackError: false,
            canDisableDoneBtn: true,
            isPlaying: false,
            lastPlayedDuration:0,
            alreadyWatchedTime: 0,
            isCompleted: false,
            showEarlyCompletionWarning: false,
            showMarkAsCompletePopup: true,
            cumulativeTimeSpent: 0,
            isTracking: false,
        };
    },

    componentDidMount: function () {  
        // Event to handle close button in Creation
        this._isMounted = true;
        this._sessionTimeSpent = 0, //useful during unmounting since state is async
        this._actualSessionTimeSpent = 0, //useful during unmounting since state is async
        this._isYTActivity = true ,
        Skilltron.app.AppHelper.bind("corporateflow:activitySettingClicked", this.openSettings);
        document.addEventListener('visibilitychange', this.handleVisibilityOrNetworkChange);
        window.addEventListener('offline', this.handleOffline);
        if (this.props.isNew) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
            return;
        }
        var me = this;
        const canGetAnalyticsMetaData = me.props.isLearner;
        var getYoutubeActivityDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getActivityById/{0}/{1}/{2}?moduleId={3}&isHostedModule={4}&canGetAnalyticsMetaData={5}"
                .format(this.props.youtubeActivityId, this.props.forceActivityTracking, this.props.isLearner, this.props.moduleId, this.props.isHostedModule,canGetAnalyticsMetaData)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                if (me._isMounted) {
                    var videoDetails = JSON.parse(data);
                    var videoMetaInformation = {};
                    let lastPlayedDuration = 0,alreadyWatchedTime = 0;
                    if (videoDetails != "") {
                        videoMetaInformation = JSON.parse(videoDetails.metaInformation);
                        lastPlayedDuration = JSON.parse(videoDetails?.analyticsMetaData || "{}")?.lastPlayedDuration || 0;
                        alreadyWatchedTime = JSON.parse(videoDetails?.analyticsMetaData || "{}")?.totalWatchTime || 0;
                    }
                    if (me.props.isLearner || me.props.forceActivityTracking) {
                        if (videoDetails.analyticsId) {
                            Skilltron.app.AppHelper.fire("corporateflow:activityDetailFetched", true);
                        }
                    }
                    me.checkYoutubeAccess();
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        videoId: videoMetaInformation.videoId,
                        videoUrl: videoMetaInformation.videoUrl,
                        viewState: 3,
                        pageTitle: videoMetaInformation.title,
                        showPreview: videoMetaInformation.videoId != '',
                        isMandatory: videoDetails.isMandatory,
                        isPublished: videoDetails.isPublished,
                        isPersonalized: videoDetails.isPersonalized,
                        lastPlayedDuration: lastPlayedDuration,
                        alreadyWatchedTime: alreadyWatchedTime,
                        youtubeMetaInformation: videoDetails.metaInformation,
                        isCompleted: videoDetails.isCompleted,
                        cumulativeTimeSpent: videoDetails.cumulativeTimeSpent
                    });
                }

            }
        });
        getYoutubeActivityDetails.submitRequest();
        Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    },

    componentWillUnmount: function () {
        this.handlePause();
        this._isMounted = false;
        this.playStartTimestamp=0;
        Skilltron.app.AppHelper.unbind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.unbind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
        document.removeEventListener('visibilitychange', this.handleVisibilityOrNetworkChange);
        window.removeEventListener('offline', this.handleOffline);
    },

    handleVisibilityOrNetworkChange: function(isOffline = false) {
        if ((document.hidden || isOffline) && this.state.isPlaying) {
            //Bcz browser might handle muted videos differently across iframes
            if(this.youtubePlayer.isMuted()) {
                const currentVolume = this.youtubePlayer.getVolume();
                this.youtubePlayer.unMute();
                this.youtubePlayer.setVolume(0);
                this.youtubePlayer.pauseVideo();
                this.youtubePlayer.setVolume(currentVolume);
                this.youtubePlayer.mute();
            } else {
                this.youtubePlayer.pauseVideo();
            }
            this.handlePause();
        }
    },

    handleOffline: function(){
        this.showOfflinePopup();
        this.handleVisibilityOrNetworkChange(true);
    },

    showOfflinePopup: function() {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("youtubeActivityView.networkError"),
        });
    },

    handleYTPlayerInit: function(event) {
        this.youtubePlayer = event.target;
        const me = this;
        me.checkProgress();
        try {
            if(this.youtubePlayer.isMuted()) {
                this.youtubePlayer.unMute();
            }
            const lastPosition = me.state.lastPlayedDuration;
            if (lastPosition > 0) {
                this.youtubePlayer.seekTo(lastPosition, true);
                setTimeout(() => {
                    me.youtubePlayer.pauseVideo();
                }, 500);

            }
        } catch(e) {
            console.error('Error seeking to last position:', e);
        }
        
    },

    openSettings: function () {
        this.setState({
            showSettings: true
        });
    },

    hideSettings: function () {
        this.setState({
            showSettings: false
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivitySettingClose", this);
        });
    },

    showFetchingMessage: function () {
        var msg = S.getLocaleText("videoActivityView.fetchInProgress");
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar", msg, true);
    },

    showEmptyData: function () {
        return Utils.emptyFn;
    },

    showData: function () {
        var onDone = this.onDone;
        var userInputSection = (
            <div className="col-xs-12 col-md-6 col-md-offset-3 weblink-input-section">
                <SkilltronUI.util.RequiredField ctrCls="weblink-value"
                                                labelItem={S.getLocaleText("youtubeActivityView.youtubeLinkLabel")}>
                    <input type="text" placeholder={S.getLocaleText("youtubeActivityView.linkPlaceholder")}
                           onChange={this.requestChange("videoUrl")}
                           value={this.state.videoUrl}/>
                </SkilltronUI.util.RequiredField>
                <AppButton buttonCls="weblink-load" disabled={!this.isValidUrl()} buttonIconCls="icon-join"
                           buttonLabel={S.getLocaleText("common.go")}
                           clickHandler={this.getVideoUrl} uniqueId={1756103243083}/>
            </div>);

        var buttonContainer = [];
        if (this.state.viewState === 2) {
            buttonContainer.push(
                <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                           buttonIconCls="icon-close-delete"
                           clickHandler={this.props.onCancel} key={2} uniqueId={1756103261113}/>);
            buttonContainer.push(
                <AppButton buttonLabel="common.saveButton" buttonCls="action" buttonIconCls="icon-okay"
                           clickHandler={this.saveVideoId} key={3} uniqueId={1756103276121}/>);
        } else if (this.state.viewState === 3) {
            if (this.props.isLearner) {
                userInputSection = "";
            }
            else {
                userInputSection = (
                    <div className="weblink-input-section">
                        <div className="url-title">{this.state.pageTitle}</div>
                        <div className="url-label">({this.state.videoUrl})</div>
                    </div>);
            }
            var doneBtnText = S.getLocaleText("skillDetailedView.creation.markAsCompleteLabel");
            if (!this.props.isLearner) {
                if ((!this.state.isPublished || this.props.isEditable) && this.props.user.canEditActivity({isPersonalized: this.state.isPersonalized}, this.props?.moduleType)) {
                    buttonContainer.push(
                        <AppButton buttonLabel={"common.change"} buttonCls="secondary-button youtube-change-button"
                                   buttonIconCls="icon-edit" clickHandler={this.changeVideoUrl} key={5} uniqueId={1756103294268}/>);
                    if (this.props.user.isMultiContentLanguageEnabled()) {
                        buttonContainer.push(<AppButton key={7} buttonLabel="common.delete"
                                                        buttonIconCls="icon-reupload"
                                                        buttonCls="reupload-activity-button hidden-xs hidden-sm hidden-md secondary-button"
                                                        clickHandler={this.showDeleteConfirmation} uniqueId={1756103311178}/>)
                    }
                }
                doneBtnText = S.getLocaleText("common.saveButton");
            }
            buttonContainer.push(
                <AppButton buttonLabel={doneBtnText} buttonCls="action" buttonIconCls="icon-okay"
                           clickHandler={this.props.isLearner ? this.handleMarkAsComplete : () => this.onDone(true)} 
                           disabled={this.state.isCompleted || this.state.canDisableDoneBtn} key={6} uniqueId={1756103329864}/>);
            if(this.props.isLearner && !this.state.isCompleted){
                buttonContainer.push(this.renderToolTip())
            }
        }

        const isPrivacyControlEnabled = this.props.user.isPrivacyControlEnabled();
        const piiMessageDetails = Skilltron.app.AppHelper.getPIIFloatingMessageDetails();
        const piiAlert = isPrivacyControlEnabled && !this.state.showPreview
                            ? (<div className="pii-alert-container">
                                <FloatingMessageBox
                                    ctrCls="pii-message-udf"
                                    type = "info"
                                    messageTitle={piiMessageDetails.messageTitle}
                                    message={piiMessageDetails.messageForAsset}
                                />
                            </div>)
                            : null;
        var previewFrameContent = (
            <div className="text-center center-message">
                <AppIcon ctrCls="content-icon" iconCls="icon-play-video"/>
                {S.getLocaleText("youtubeActivityView.previewFrameText")}
            </div>);

        if (!this.state.showPreview && this.state.viewState == 2) {
            previewFrameContent = (
                <div className="text-center center-message">
                    <AppIcon ctrCls="content-icon" iconCls="icon-notifications"/>
                    {this.state.errorMessage}
                </div>);
        }

        if (this.state.showPreview) {
            previewFrameContent =this.renderYTPlayer()
        }

        var ctrCls = "col-xs-12 data-input-form youtube-container weblink-container document-activity-viewer " +
            (this.props.ctrCls || "v-span-viewport-below-top-bar");

        return (
            <div className={ctrCls}>
                {userInputSection}
                <div
                    className={"section weblink-preview-section {0}".format(this.props.isLearner ? "learner-preview-section" : "")}>
                    {previewFrameContent}
                </div>
                    {piiAlert}
                <div className={`text-center buttons-ctr ${this.props.isLearner ? 'ctr-left' : ''}`}>
                    {this.props.isLearner && <div className='mandatory-msg'data-dz-unique-id={`youtube-activity-mandatory-msg-1753696762424`}>
                            {this.renderBanner()}
                        </div>
                    }
                    {buttonContainer}
                </div>
                {this.checkAndRenderActivitySettings()}
                {this.checkAndRenderDeleteConfirmation()}
                {this.state.showMarkAsCompletePopup 
                  && this.props.isLearner 
                  && !this.state.isCompleted && !this.props.activity?.isInProgress &&  <MarkAsCompletePopup onAcknowledge={this.acknowledgeMarkAsCompletePopup}
              />}
            </div>);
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

    checkAndRenderActivitySettings: function () {
        var activitySettings = "";
        if (this.state.showSettings) {
            activitySettings = <div className={"activity-setting-overlay setting-overlay youtube-setting"}>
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
                        {/*<SkilltronUI.util.Checkbox
                            checkBoxLabel={S.getLocaleText("documentActivityView.learnerAnalyticsView.allowDownload")}
                            onCheckboxChange={this.updateDownloadState}
                            checked={this.state.isDownloadable}
                            cls={"setting-row lock-settings"}/>*/}
                        <SkilltronUI.util.Checkbox
                            checkBoxLabel={S.getLocaleText("common.mandatory")}
                            onCheckboxChange={this.updateMandatoryState}
                            checked={this.state.isMandatory}
                            cls={"setting-row mandatory-setting"}/>
                    </div>
                    <div className={"button-container"}>
                        <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                                   clickHandler={this.hideSettings} uniqueId={1756103346709}/>
                        <AppButton buttonCls={"close-icon"} buttonLabel={"common.saveButton"}
                                   clickHandler={this.saveActivitySettings} uniqueId={1756103361026}/>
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
            activityId: this.props.activity.activityId,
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
                me.setState({
                    isMandatory: settingObject.isMandatory,
                    isDownloadable: settingObject.isDownloadable
                })
                me.props.onDone(settingObject.estimatedDuration, settingObject.isMandatory, settingObject.isDownloadable);
            }
        });
        saveActivitySettingsRequest.submitRequest({
            errorHandler: function(errorCode,errorText,responseText){
                var response = JSON.parse(responseText);
                if(response.errorCode == "NON_MANDATORY_UPDATE_NOT_ALLOWED"){
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.hideSettings();
                    var {activity, showMandatoryActivityPopup} = me.props;
                    me.setState({
                        estimatedDuration: activity.estimatedDuration,
                        isMandatory: activity.isMandatory,
                        isDownloadable: activity.isDownloadable
                    })
                    showMandatoryActivityPopup();
                }
            }
        });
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
            showDeleteConfirmation: true
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivityDelete", me);
        });
    },

    onDoneWithValidator: function (e) {
        if (this.props.onDoneValidator()) {
            this.onDone(e);
        }
    },

    isValidUrl: function () {
        return (this.state.videoUrl != "");
    },

    getVideoUrl: function () {
        var url = this.state.videoUrl;

        //http://stackoverflow.com/questions/10591547/how-to-get-youtube-video-id-from-url
        var videoid = url.match(/(?:https?:\/{2})?(?:w{3}\.)?youtu(?:be)?\.(?:com|be)(?:\/watch\?v=|\/)([^\s&]+)/);
        if (videoid != null) {
            this.setState({
                videoId: videoid[1],
                viewState: 2,
                showPreview: true
            });
        } else {
            this.setState({
                errorMessage: S.getLocaleText("youtubeActivityView.parseError"),
                viewState: 2,
                showPreview: false
            });
        }
    },

    saveVideoId: function () {
        var me = this, title = "", duration;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("youtubeActivityView.saveVideoInfoInProgress")});

        const getYouTubeVideoMetaData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getYouTubeVideoMetaData/{0}/{1}".format(this.props.youtubeActivityId,this.state.videoId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (response) => {
                //http://stackoverflow.com/questions/30950603/get-video-duration-with-youtube-data-api
                // Refer https://developers.google.com/youtube/v3/docs/videos#contentDetails.duration for doc on this property
                const data = JSON.parse(JSON.parse(response));
                duration = moment.duration(data.items[0].contentDetails.duration).asSeconds();
                title = data.items[0].snippet.title;

                var metaInformation = JSON.stringify({
                    videoId: me.state.videoId,
                    videoUrl: me.state.videoUrl,
                    title: title
                });
                var activityData = new Skilltron.model.Activity({
                    activityId: me.props.youtubeActivityId,
                    activityType: Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO,
                    metaInformation: metaInformation,
                    volume: duration,
                    isValid: true,
                    isMandatory: me.props.activity.isMandatory
                });

                var updateActivityOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
                parameterString: JSON.stringify(activityData),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        viewState: 3,
                        pageTitle: title,
                        videoDuration: duration,
                        youtubeMetaInformation: metaInformation
                    }, function () {
                        me.onDone();
                    });
                }
                });
                updateActivityOperation.submitRequest();
            }
        });
        getYouTubeVideoMetaData.submitRequest();
    },

    handlePlay: function() {
        this.playStartTimestamp = Date.now();
        this._actualSessionTimeSpent = new Date().valueOf();;
        this.thresholdCheckInterval = setInterval(() => {
            if (this.state.isPlaying) {
                const currentTimeSpent = (Date.now() - this.playStartTimestamp) / 1000;    
                const tempTotalTime = this.state.alreadyWatchedTime + this._sessionTimeSpent + currentTimeSpent;
                const duration = this.youtubePlayer.getDuration();
                const threshold = (this.props.user.getPlatformModuleConfiguration().getYoutubePlayerThreshold() / 100) * duration;        
                if (tempTotalTime >= threshold) {
                    this.setState({ canDisableDoneBtn: false });
                }
            }
        }, 3000);
        var getYoutubeActivityDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/activity/getActivityById/{0}/{1}/{2}?moduleId={3}&isHostedModule={4}"
                .format(
                    this.props.youtubeActivityId, 
                    this.props.forceActivityTracking, 
                    this.props.isLearner, 
                    this.props.moduleId, 
                    this.props.isHostedModule,
                )
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (data) => {
                const response = JSON.parse(data);
                if (response.analyticsId) {
                    this.startTrackingUsingAnalyticsId(response.analyticsId);
                    this.setState({ isPlaying: true });
                }
            }
        });
        getYoutubeActivityDetails.submitRequest({
            errorHandler: this.errorHandler
        });
        Skilltron.app.AppHelper.fire("youtube:videoPlaying")
        if(!this.state.isTracking){
            this.setState({isTracking: true});
        }
    },

    errorHandler: function(errorCode, errorText, responseText) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("youtubeActivityView.getError"),
        });
    },

    handlePause: function() {
        if (this.state.isPlaying) {
            this.pauseSessionTime();
            if (this.thresholdCheckInterval) {
                clearInterval(this.thresholdCheckInterval);
            }
            this.retrieveAndPersistAnalytics(null,true);
        }else if(this.state.isMarkedAsComplete){
            this.retrieveAndPersistAnalytics(null,true);
        }
        this.pauseTracking()
        Skilltron.app.AppHelper.fire("youtube:videoPaused")
        
        if(this.state.isTracking){
            this.setState({isTracking: false});
        }
    },

    pauseSessionTime: function() {
        const timeSpent = (Date.now() - this.playStartTimestamp) / 1000;
        this._sessionTimeSpent += timeSpent;
        this.setState({
            isPlaying: false,
        }, () => {
            this.checkProgress();
        });
    },

    onPlayerStateChange: function(event) {
        const PlayerState = window.YT.PlayerState;
        switch(event.data) {
            case PlayerState.PLAYING:
                if(!navigator.onLine){
                    this.showOfflinePopup();
                    this.youtubePlayer?.pauseVideo();
                    return;
                }
                this.handlePlay();
                break;
            case PlayerState.PAUSED:
                this.handlePause();
                break;
            case PlayerState.BUFFERING:
                if(this.state.isPlaying)
                    this.pauseSessionTime();
                break;
            case PlayerState.ENDED:
                this.handlePause();
                break;
        }
    },

    checkProgress: function() {
        if (!this.youtubePlayer) return;
        try{
            const duration = this.youtubePlayer.getDuration();
            const threshold = (this.props.user.getPlatformModuleConfiguration().getYoutubePlayerThreshold() / 100) * duration;
            const totalWatchTime = this.state.alreadyWatchedTime + this._sessionTimeSpent;
            this.setState({ 
                canDisableDoneBtn: totalWatchTime +1 < threshold 
            });
        } catch(e) {
            console.error('Error checking progress:', e);
        }
    },

    checkCanDisableDoneBtn: function() {
        if ( this.props.isLearner  && this.youtubePlayer) {
            const currentTime = this.youtubePlayer.getCurrentTime();
            const duration = this.youtubePlayer.getDuration();
            const progress = Math.floor((currentTime / duration) * 100);
            if(progress > this.props.user.getPlatformModuleConfiguration().getYoutubePlayerThreshold()){
                this.setState({
                    canDisableDoneBtn: false
                })
            }
        }
    },

    renderYTPlayer: function() {
        if(this.state.isVideoPlaybackError) {
            return this.renderVideoUnavailableView();
        }

        return (
            <div className="youtube-video-wrapper">
                <YoutubePlayer
                    onReady={this.handleYTPlayerInit}
                    className={"weblink-preview"}
                    videoId={this.state.videoId}
                    opts={{ 
                        height: '405',
                        width: '720',
                        playerVars: {
                            controls:1,
                            disablekb: 1,
                            fs:0,
                            rel:0
                        }
                    }}
                    onStateChange={this.onPlayerStateChange}
                />
                <div
                    className='youtube-logo-blocker'
                    onClick={this.handleLogoClick}
                />
            </div>
        );
    },

    handleLogoClick: function() {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("youtubeActivityView.youtubeBlockMsg")
        })
    },

    renderToolTip() {
        if(!this.state.canDisableDoneBtn) return null;
        return (<span>
            <InfoIconTooltip rawHtml={S.getLocaleText("youtubeActivityView.completeTooltipMsg").format(this.props.user.getPlatformModuleConfiguration().getYoutubePlayerThreshold())} position={Skilltron.model.PositionTypes.TOP}/>
            </span>
        );
    },

     renderBanner: function () {
        return (
            <DisprzBanner
                uniqueId={1755844369364}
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

    handleMarkAsComplete: function () {
        const shouldShowEarlyCompletionWarning = checkActivityEarlyCompletion(this.props.activity.estimatedDuration, this.state.cumulativeTimeSpent, this.state.actualTimeSpent); 
        if (this.props.isLearner && shouldShowEarlyCompletionWarning) {
            this.setState({showEarlyCompletionWarning: true});
        } else {
            this.setState({isMarkedAsComplete: true}, () => this.onDone(true));
        }
    },
 
    cancelEarlyCompletion: function() {
        this.setState({
        showEarlyCompletionWarning: false
        });
    },

    confirmEarlyCompletion: function() {
      this.setState({
        showEarlyCompletionWarning: false, 
        isMarkedAsComplete: true
      }, () => this.onDone(true));
    },
 
    checkAndRenderEarlyCompletionWarning: function() {
        return (
             <EarlyCompletionWarningPopup
                onConfirm={this.confirmEarlyCompletion}
                onCancel={this.cancelEarlyCompletion}
            />
            );
    },

    changeVideoUrl: function () {
        this.setState({
            viewState: 2
        });
    },

    updateCurrentUsageAnalytics: function (onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;
        const currentTime = this.youtubePlayer?.getCurrentTime() || 0;
        const watchTime = this.state.alreadyWatchedTime + this._sessionTimeSpent;
        this._actualSessionTimeSpent = (new Date().valueOf() - this.playStartTimestamp.valueOf());
        
        onUpdate({
            markComplete: this.state.isMarkedAsComplete,
            metaData: JSON.stringify({
                lastPlayedDuration: currentTime,
                totalWatchTime:watchTime
            }),
            actualTimeSpent: this.state.isTracking ? this._actualSessionTimeSpent : 0
        });
    },

    updateMandatoryState: function (state) {
        this.setState({
            isMandatory: !state
        });
    },

    onDone: function (isViaCTA=false) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.saveInProgress")});
        var me = this;
        setTimeout(function () {
            Skilltron.app.AppHelper.hideLoadingMask();
            me.props.onDone({
                activityVolume: me.state.videoDuration,
                metaInformation: me.state.youtubeMetaInformation,
                isMandatory: me.state.isMandatory,
                isActivityValid: me.isYoutubectivityValid(),
                estimatedDuration: me.props.estimatedDuration
            },null,null,isViaCTA);
        }, 2000);
    },

    isYoutubectivityValid: function () {
        return this.props.user.isK12Segment() || this.state.videoId !== "";
    },

    checkYoutubeAccess: function(cb) {
        var me = this;
        const setVideoErrorState = function(isVideoPlaybackError) {
            me.setState({
                isVideoPlaybackError: isVideoPlaybackError
            }, function() {
                cb && cb();
            });
        }

        fetch("https://www.youtube.com/iframe_api", { mode: "no-cors" }).then(
            function() {
                setVideoErrorState(false);
            }
        ).catch(
            function() {
                setVideoErrorState(true);
            }
        );
    },

    renderVideoUnavailableView: function() {
        return (
            <div className="playback-unavailable-container">
                <img 
                    className="video-unavailable-icon" 
                    src={"Images/artifact/video-playback-unavailable.svg"} 
                    alt="artifact-video-playback-unavailable" 
                />
                <div className="description-container">
                    <h2>{S.getLocaleText("artifactView.videoPlaybackUnavailable")}</h2>
                    <p>{S.getLocaleText("artifactView.videoPlaybackUnavailableDesc")}</p>
                </div>
            </div>
        );
    },
});
