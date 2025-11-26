import NSFWReportTypes from "../model/enum/NSFWReportTypes";
import AiSummaryView from "../views/exploration/AiSummaryView";
import ReportContent from "../views/exploration/nsfw/ReportContent";
import Toast from "./Toast";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");
import { getArtifactsAISummary } from "../helpers/ArtifactHelper";
import InfoIconTooltip from "./InfoIconTooltip";
import MarkAsCompletePopup from './MarkAsCompletePopup';
import EarlyCompletionWarningPopup from "./EarlyCompletionWarningPopup";
import  CorporateUserConfirmationAlertV2 from "./CorporateUserConfirmationAlertV2";

var isYTAccessRestricted = false;

SkilltronUI.util.ArtifactView = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        viewSource: React.PropTypes.string,
        user: React.PropTypes.object,
        onArtifactModuleItemClick: React.PropTypes.func,
        moduleData: React.PropTypes.object,
        onClose: React.PropTypes.func,
        userContext: React.PropTypes.number,
        toUpdateWhatsNew: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            viewSource: "",
            onArtifactModuleItemClick: null,
            moduleData: {},
            onClose: Utils.emptyFn,
            toUpdateWhatsNew: false
        };
    },

    getShimmerData: function () {
        var mockTags = [];
        for (var i = 0; i < 6; i++) {
            mockTags.push(<span className={"tag-container loading-view"}>{"Lorem Ipsum"}</span>);
        }
        var mockArtifact = [];
        for (var i = 0; i < 10; i++) {
            var mockArtifactContent = [];
            for (var j = 0; j < 4; j++) {
                var mockArtifactContentStyle = {
                    width: j === 3 ? (Math.floor(Math.random() * 40) + 10) + '%' : '100%'
                };
                mockArtifactContent.push(<p key={j} style={mockArtifactContentStyle}
                    className={"loading-view"}>{"Lorem Ipsum is simply dummy text of the printing and typesetting industry."}</p>);
            }
            mockArtifact.push(<div key={i} className={"shimmer-data"}>{mockArtifactContent}</div>);
        }
        var defaultArtifactCount = 10;
        return {
            "defaultArtifactCount": defaultArtifactCount,
            "mockTags": mockTags,
            "mockArtifact": mockArtifact
        }
    },

    getInitialState: function () {
        var artifactCssFile = 'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/ArtifactAssets/disprz_artifact_article.css';
        Skilltron.app.SimpleFileHelper.loadCSS(artifactCssFile);
        return this.intialState();
    },

    intialState: function () {
        return {
            similarArtifact: [],
            artifact: new Skilltron.model.ArtifactModule({}),
            loadingState: false,
            loadMore: false,
            loadMoreComments: false,
            isLoaded: false,
            isLoadedSimilarArtifact: false,
            artifactMockContent: this.getShimmerData().mockArtifact,
            mockTags: this.getShimmerData().mockTags,
            skipIndex: 0,
            skipCommentIndex: 0,
            ratingIndex: 0,
            isOpenCommentBox: false,
            // isCopiedToClipboard: false,
            loadingMoreSimilarArtifact: false,
            totalArtifactCount: 0,
            loadedArtifactCount: this.getShimmerData().defaultArtifactCount,
            defaultArtifactCount: this.getShimmerData().defaultArtifactCount,
            updateKey: new Date().valueOf(),
            artifactAnalyticsId: 0,
            comments: "",
            artifactRatingComments: [],
            addingRateComments: false,
            isComplete: true,
            isLoadComplete: false,
            averageOfRating: 0,
            currentUserRating: 0,
            totalRatedUserCount: 0,
            showThankYouMsg: false,
            progress: 0,
            selectedArtifact: null,
            highlightCurrentUserRating: false,
            toCloseArtifact: false,
            trackingInterval: 2 * 60 * 1000,
            filterkey: new Date().valueOf(),
            selectedSortOption: {label: S.getLocaleText("artifactView.sortOptions.latestFirst"), value: 1},
            sortingComments: false,
            deletingComments: false,
            isEdittingComments: false,
            showReportContent: false,
            showToast: false,
            isVideoPlayerInitialised: false,
            isVideoPlaybackError: isYTAccessRestricted,
            artifactAISummary: null,
            showFullAiDescription: false,
            canDisableDoneBtn: true,
            showMarkAsCompletePopup: true,
            showEarlyCompletionWarning: false,
            useNewTimeSpentFramework: false
        };
    },

    toggleShowReportContent(e) {
        e.stopPropagation();
        this.setState((prevState) => (
            { showReportContent: !prevState.showReportContent }
        ));
    },

    toggleShowToast() {

        this.setState((prevState) => (
            { showToast: !prevState.showToast }
        ));
    },

    getArtifactInitialState: function () {
        this.setState(this.intialState())
    },

    acknowledgeMarkAsCompletePopup: function () {
        this.setState({
            showMarkAsCompletePopup: false
        }, function () {
            if (this.state.artifact.isArticle()) {
                this.canTrack = true; 
                this.trackStart = new Date().valueOf(); 
                this.addUserIdleHandlers();
            }
        });
    },

    componentDidMount: function () {
        this.messageEvent = Utils.bindFunction(this.getPostMessage, this);
        window.addEventListener("message", this.messageEvent);
        window.addEventListener('offline', this.handleOffline);

        //TODO:Enable this post migration is done for all customers to the new Time Spent framework and the feature flag for isNewTimeSpentFrameworkEnabled is removed.
        //document.addEventListener('visibilitychange', this.handleTabSwitching);
        Skilltron.app.AppHelper.bind('corporateflow:onNSFWContentReport', this.onNSFWContentReport, this);

        clearTimeout(this.trackerTimeout);
        clearTimeout(this.thresholdCheckInterval);
        this.trackerTimeout = null;
        this.thresholdCheckInterval = null;
        this.canTrack = false;
        this.trackStart = new Date().valueOf();
        this.trackDurationInSecs = 0;

        this.getArtifact(this.props.moduleData.moduleId);
        this.getSimilarArtifact(this.props.moduleData.moduleId);
        this.getArtifactRatingComments(this.props.moduleData.moduleId);
        getArtifactsAISummary(
            this.props.moduleData?.moduleId,
            this.props.userContext,
            (data) => this.setState({artifactAISummary: data})        
        );

        //TODO:To be used post migration when we have removed the feature flag for isNewTimeSpentFrameworkEnabled
        this.decideWhetherToUseNewTimeSpentFramework();
    },

    handleTabSwitching: function () {
        if (document.hidden) {
            this.pauseTracking(this.state.artifact.isPodcast());
        } else if (this.state.artifact.isArticle()) {
            this.continueTracking();
        }
    },

    decideWhetherToUseNewTimeSpentFramework: function () {
        const isEnabled = this.props.user.getPlatformModuleConfiguration().isNewTimeSpentFrameworkEnabled();
        this.setState({ useNewTimeSpentFramework: isEnabled });
    },


    getPostMessage: function(event) {
        if(event.data){
            var data = typeof (event.data) === "string" ? JSON.parse(event.data) : event.data;
            var playerIframe = this.refs.artifactPlayer;
            switch (data.type) {
                case "disprz_initArtifacts":
                    playerIframe.contentWindow.postMessage({
                        type: "disprz_artifactsdata",
                        item: this.state.artifact,
                        sender: 'web',
                        isRtl: Skilltron.app.AppHelper.isRtl()
                    }, "*");
                    document.querySelector('.article-body.podcast').classList.add("show-podcast-player");
                    break;
                case "disprz_artifactPlayed":
                    Skilltron.app.AppHelper.fire("podcast:podcastPlaying")
                    this.continueTracking();
                    break;

                case "disprz_artifactPaused":
                    Skilltron.app.AppHelper.fire("podcast:podcastPaused")
                    this.pauseTracking();
                    break;

                case "disprz_artifactEnded":
                    this.pauseTracking();
                    break;

                case "disprz_artifactProgressChanged":
                    this.setState({
                        progress: data.progress
                    })
                    break;
                default:
                    break;
            }
        }
    },

    componentWillUnmount: function () {
        document.removeEventListener('mousemove', this.continueTracking);
        document.removeEventListener('scroll', this.continueTracking);
        document.removeEventListener('click', this.continueTracking);
        document.removeEventListener('visibilitychange', this.handleTabSwitching);
        window.removeEventListener("message", this.messageEvent);
        window.removeEventListener('offline', this.handleOffline);
        window.removeEventListener("beforeunload", this.handleBeforeUnload);

        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.unbind('corporateflow:onNSFWContentReport', this.onNSFWContentReport, this);

        clearTimeout(this.trackerTimeout);
        clearTimeout(this.thresholdCheckInterval);
        //update the track duration based of whether tracking in allowed or not
        this.trackDurationInSecs += (this.canTrack ? (new Date().valueOf() - this.trackStart) / 1000 : 0);
        this.canTrack = false;
        //calling update server with timespent only once
        this.checkAndUpdateTimeSpent(false);
    },

    componentWillReceiveProps: function (nextProps) {
        // if(nextProps)
        // {
        //     this.getArtifactInitialState();
        //     this.getArtifact(nextProps.moduleData.moduleId);
        //     this.getSimilarArtifact(nextProps.moduleData.moduleId);
        //     this.getArtifactRatingComments(nextProps.moduleData.moduleId);
        // }
    },

    onNSFWContentReport: function (reportedModuleId) {
        if(this.props.moduleData.moduleId === reportedModuleId) {
            const homeUrl = this.props.user.getStartPageForUser(this.props.userContext, false);
            Skilltron.app.AppHelper.replaceUrl(homeUrl);
        } else {
            this.setState({
                skipIndex: 0,
                isLoadedSimilarArtifact: false,
                similarArtifact: [],
                loadingMoreSimilarArtifact: false,
                loadMore: false
            }, function() {
                this.getSimilarArtifact(this.props.moduleData.moduleId);
            });
        }
    },

    getArtifact: function (moduleId) {
        var me = this;
        var categoryName = "";
        if(this.props.viewSource === Skilltron.model.Artifact.ViewSource.EMAIL) {
            var category = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.RECOMMENDATION_CATEGORY);
            if(category) {
                categoryName = Skilltron.model.skill.SkillModule.getCategoryNameForLogging(parseInt(category))
            }
        }
        var getArtifact = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}?view=true&viewSource={1}&categoryName={2}&clientSkillId={3}&disprzSkillId={4}".format(moduleId, this.props.viewSource ? this.props.viewSource : "",categoryName, this.props.moduleData.skillId || '', this.props.moduleData.disprzSkillId || 0)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                const artifact = Skilltron.model.ArtifactModule.getArtifactModuleData(response);
                if(artifact.isVideo()) {
                    me.checkYoutubeAccess();

                }
                me.setState({
                    isLoaded: true,
                    artifact: artifact,
                    startTime: new Date().valueOf(),
                    canDisableDoneBtn: !artifact.isArticle()
                }, function () {
                    /**
                     * reset all the counters to start
                     * for tracking
                     */
                    me.trackStart = new Date().valueOf();

                    //TODO:To be used post migration when we have removed the feature flag for isNewTimeSpentFrameworkEnabled
                    // if (this.state.artifact.isArticle()) {
                    //     me.canTrack = true;
                    // }

                    //TODO:To be used post migration when we have removed the feature flag for isNewTimeSpentFrameworkEnabled
                    this.initializeTrackingState();
                    this.setupVisibilityHandlers();

                    clearInterval(me.trackerTimeout);
                    clearInterval(me.thresholdCheckInterval);
                    if (this.state.artifact.isArticle() && this.canTrack) {
                        this.addUserIdleHandlers();
                    }
                    me.checkAndUpdateTimeSpent();
                    me.trackDurationInSecs = 0;
                    Skilltron.app.SearchHelper.storeArtifact(me.state.artifact.moduleId,{ isEnrolledAlready: true });
                    this.props.moduleData.artifactType = me.state.artifact.artifactType;
                });
            }
        });
        getArtifact.submitRequest();
    },

    /**
     * Sets up visibility change handlers for time tracking based on artifact type
     * Only adds handlers for non-podcasts or podcasts using new framework
    */
    setupVisibilityHandlers: function () {
        const artifact = this.state.artifact;
        const shouldAddHandler = !artifact.isPodcast() || this.state.useNewTimeSpentFramework;

        if (!shouldAddHandler) { return; }

        document.addEventListener('visibilitychange', this.handleTabSwitching);
        window.addEventListener("beforeunload", this.handleBeforeUnload);
    },

    shouldShowMarkAsCompletePopup: function () {
        return this.state.showMarkAsCompletePopup &&
            this.state.isLoaded &&
            this.state.artifact.timeSpent === 0;
    },

    initializeTrackingState: function () {
        if (this.state.artifact.isArticle()) {
            // Enable tracking if popup won't show
            this.canTrack = !this.shouldShowMarkAsCompletePopup();
        } else if (this.state.artifact.isVideo()) {
            this.canTrack = false;
        } else if (this.state.artifact.isPodcast()) {
            this.canTrack = !this.state.useNewTimeSpentFramework;
        }
    },

    addUserIdleHandlers: function () {
        var artifact = this.state.artifact;
        if (artifact.isArticle()) {
            document.addEventListener('mousemove', this.continueTracking);
            document.addEventListener('scroll', this.continueTracking);
            document.addEventListener('click', this.continueTracking);
        }
    },

    handleBeforeUnload: function() {
        this.pauseTracking();
    },

    pauseTracking: function (triggerEvents = false) {
        console.log('User is IDLE!!!')
        //check if it is not a successive call for user idle state
        if (this.canTrack) {
            this.checkAndUpdateTimeSpent(false);
        }
        this.canTrack = false;
        this.trackStart = new Date().valueOf();
        clearTimeout(this.trackerTimeout);
        clearInterval(this.thresholdCheckInterval)
        if(this.state.artifact.isVideo()){
            this.youtubePlayer?.pauseVideo();
        }
        if (triggerEvents && this.state.artifact.isPodcast() && this.refs.artifactPlayer) {
            var playerIframe = this.refs.artifactPlayer;
            try {
                if (playerIframe.contentWindow) {
                    playerIframe.contentWindow.postMessage({
                        type: "disprz_pauseArtifact"
                    }, "*");
                }
            } catch (error) {
                console.error("Error sending message to podcast iframe:", error);
            }
        }
    },

    continueTracking: function () {
        console.log('User is Active!!!')
        if (!this.canTrack) {
            this.trackStart = new Date().valueOf();
            this.canTrack = true;
            clearTimeout(this.trackerTimeout);
            this.trackerTimeout = setTimeout(this.checkAndUpdateTimeSpent, this.state.trackingInterval);
            clearInterval(this.thresholdCheckInterval)
            if ((this.state.artifact.isVideo() || this.state.artifact.isPodcast()) && this.state.canDisableDoneBtn) {
                this.thresholdCheckInterval = setInterval(() => { this.checkAndUpdateTimeSpent(_, true) }, 3000)
            }
        }
    },

    checkAndUpdateTimeSpent: function (repeat, isThresholdCheck = false) {
        repeat = typeof repeat === "undefined" || repeat;
        var me = this;
        var moduleId = this.props.moduleData.moduleId;
        var artifactAnalyticsId = this.state.artifactAnalyticsId;

        const { timeSpentInSeconds, totalTimeSpent, elapsed } = this.getTimeSpentData();

        if (elapsed > 0) {
            this.trackDurationInSecs += elapsed;
        }

        // Reset start for next cycle
        this.trackStart = new Date().valueOf();

        var callback = repeat && this.canTrack
            ? function () {
                clearTimeout(me.trackerTimeout);
                me.trackerTimeout = setTimeout(me.checkAndUpdateTimeSpent, me.state.trackingInterval);
            }
            : Utils.emptyFn;

        if (isThresholdCheck) {
            let duration = this.getArtifactDuration();
            const thresholdPercentage = this.props.user.getPlatformModuleConfiguration()?.getYoutubePlayerThreshold();

            if (duration > 0 && thresholdPercentage > 0) {
                const threshold = (thresholdPercentage / 100) * duration;
                if (totalTimeSpent >= threshold) {
                    this.setState({ canDisableDoneBtn: false });
                }
            }
            return;
        }
        this.trackArtifact(moduleId, artifactAnalyticsId, timeSpentInSeconds, callback);
    },

    getArtifactDuration: function () {
        let duration = 0;

        if (this.state.artifact.isVideo() && this.youtubePlayer?.getDuration) {
            duration = this.youtubePlayer.getDuration();
        } else if (this.state.artifact.isPodcast()) {
            duration = (this.state.artifact.estimatedDurationInSecs || this.state.artifact.duration);
        } else if (this.state.artifact.isArticle()) {
            //Average Reading speed is ~ 200 Words Per Minute
            return (this.state.artifact.contentLength * 60) / 200;
        }
        return duration;
    },

    getTimeSpentData: function () {
        // minimum trackable time: 1s for video, 10s otherwise
        const minTS = this.state.artifact.isVideo() ? 1 : 10;

        const now = new Date().valueOf();
        const elapsed = this.canTrack ? (now - this.trackStart) / 1000 : 0; // seconds since last trackStart
        const currentTrackDuration = this.trackDurationInSecs + elapsed;

        const timeSpentInSeconds = Math.round(Math.max(currentTrackDuration, minTS));
        const totalTimeSpent = (this.state.artifact.timeSpent || 0) + timeSpentInSeconds;

        return { timeSpentInSeconds, totalTimeSpent, elapsed, currentTrackDuration };
    },

    cancelEarlyCompletion: function () {
        this.setState({
            showEarlyCompletionWarning: false, 
        }, () => {
            if (this.state.artifact.isArticle()) {
                this.addUserIdleHandlers();
                this.continueTracking();
            }
        });
    },

    confirmEarlyCompletion: function () {
        // Close the popup and then continue with normal finish flow
        this.setState({ showEarlyCompletionWarning: false }, () => {
            this.finishLearningFlow();
        });
    },

    decideWhetherToShowEarlyCompletionWarningPopup: function () {
        const totalDuration = this.getArtifactDuration();
        const minimumTimeSpentRequired = 0.5 * totalDuration;
        const { totalTimeSpent } = this.getTimeSpentData();
        return totalTimeSpent <= minimumTimeSpentRequired;
    },
    openCommentBoxAndCloseArtifact: function () {
        if (this.state.isLoaded) {
            this.triggerComment(true, true);
        }
    },
    renderEarlyCompletionWarningPopup: function () {
        return (
            <EarlyCompletionWarningPopup
                onConfirm={this.confirmEarlyCompletion}
                onCancel={this.cancelEarlyCompletion}
            />
        );
    },

    handleFinishAttempt: function () {
        this.removeUserIdleHandlers();
        this.pauseTracking(true);

        if (this.decideWhetherToShowEarlyCompletionWarningPopup()) {
            this.setState({ showEarlyCompletionWarning: true });
            return;
        }

        this.finishLearningFlow();
    },

    finishLearningFlow: function () {
        if (this.hasUserRatedArtifact()) {
            this.onCloseArtifact();
        } else {
            this.openCommentBoxAndCloseArtifact();
        }
    },

    trackArtifact: function (moduleId, artifactAnalyticsId, timeSpentInSeconds, callback) {
        var me = this;
        const currentPlayedDuration = this.youtubePlayer ? this.youtubePlayer?.getCurrentTime() : 0;
        var getArtifact = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}/track?analyticsId={1}&timeSpent={2}&lastPlayedDuration={3}".format(moduleId, artifactAnalyticsId || 0, timeSpentInSeconds,currentPlayedDuration)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                me.setState({
                    artifactAnalyticsId: response.analyticsId,
                    isComplete: response.isComplete,
                    isLoadComplete: true
                }, function () {
                    callback();
                });
            }
        });
        getArtifact.submitRequest({
            errorHandler: function () {
                callback();
            }
        });
    },

    getCurrentUserReview: function () {
        var currentUserReview = this.state.artifactRatingComments.find(function (item) {
            return item.userId === this.props.user.userId
        }, this);
        return this.state.artifactRatingComments.length > 0 ? currentUserReview : null;
    },

    hasUserRatedArtifact: function () {
        return this.state.artifactRatingComments.length > 0 && this.getCurrentUserReview() ? this.getCurrentUserReview().rating : null;
    },

    hasUserCommentedOnArtifact: function () {
        return this.state.artifactRatingComments.length > 0 && this.getCurrentUserReview() ? this.getCurrentUserReview().comments : null;
    },

    addArtifactRatingComments: function () {
        var me = this;
        this.setState({
            addingRateComments: true,
            isLoadComplete: false
        });
        var artifactRequest = {
            artifactId: me.state.artifact.moduleId,
            rating: me.state.ratingIndex,
            comments: me.state.comments
        };
        var addArtifactRatingComments = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/addreviews"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(artifactRequest),
            callback: function (data) {
                var response = JSON.parse(data);
                if (response) {
                    var addUpdateRatingComments = me.state.artifactRatingComments.filter(function (item) {
                        return item.userId !== response.userId
                    });
                    addUpdateRatingComments.unshift(response);
                    var totalRatedUserCount = me.state.totalRatedUserCount;
                    var averageOfRating = me.state.averageOfRating;
                    if (response.rating && !me.state.isEdittingComments) {
                        var totalUserRating = totalRatedUserCount * averageOfRating;
                        totalRatedUserCount += 1;
                        averageOfRating = ((totalUserRating + response.rating) / totalRatedUserCount).toFixed(1);
                    }
                    me.setState({
                        artifactRatingComments: addUpdateRatingComments,
                        addingRateComments: false,
                        showThankYouMsg: true,
                        isLoadComplete: true,
                        isComplete: true,
                        currentUserRating: response.rating,
                        averageOfRating: averageOfRating,
                        totalRatedUserCount: totalRatedUserCount
                    }, function () {
                        Skilltron.app.SearchHelper.storeArtifact(me.state.artifact.moduleId,{ isComplete: true });
                        if (me.state.isEdittingComments) {
                            me.getArtifactRatingComments(me.props.moduleData.moduleId);
                        }
                        setTimeout(function () {
                            me.state.toCloseArtifact ? me.onCloseArtifact() : me.closeThankYouMsg();
                        }, 2000);
                    });
                }
                else {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("connectivityHelper.somethingWentWrong")
                    });
                }
            }
        });
        addArtifactRatingComments.submitRequest();
    },

    deleteArtifactRatingComments: function () {
        var me = this;
        this.setState({
            deletingComments: true
        });
        var artifactRequest = {
            artifactId: me.state.artifact.moduleId
        };
        var deleteArtifactRatingComments = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}/user-rating/{1}".format(me.state.artifact.moduleId, me.props.user.userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.DELETE,
            callback: function (data) {
                var response = JSON.parse(data);
                if (response) {
                    var updatedArtifactRatingComments = me.state.artifactRatingComments;
                    var currentUserReviewIndex = me.state.artifactRatingComments.findIndex(function (item) {
                        return item.userId === me.props.user.userId
                    });
                    updatedArtifactRatingComments.splice(currentUserReviewIndex, 1);
                    var totalRatedUserCount = me.state.totalRatedUserCount;
                    var totalUserRating = totalRatedUserCount * me.state.averageOfRating;
                    totalRatedUserCount -= 1;
                    var averageOfRating = totalRatedUserCount === 0 ? 0 : ((totalUserRating - me.state.ratingIndex) / totalRatedUserCount).toFixed(1);
                    me.setState({
                        artifactRatingComments: updatedArtifactRatingComments,
                        ratingIndex: 0,
                        averageOfRating: averageOfRating,
                        comments: "",
                        deletingComments: false,
                        totalRatedUserCount: totalRatedUserCount
                    }, function () {
                        Skilltron.app.AppHelper.hideUserAlert();
                    });
                }
            }
        });
        deleteArtifactRatingComments.submitRequest();
    },

    getArtifactRatingComments: function (moduleId) {
        var me = this;
        var getArtifactRatingComments = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}/reviews?skip={1}&limit={2}&sortBy={3}".format(moduleId, this.state.skipCommentIndex * this.state.defaultArtifactCount, this.state.defaultArtifactCount, this.state.selectedSortOption.value)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                if (me.state.skipCommentIndex !== 0) {
                    var artifactRatingComments = me.state.artifactRatingComments;
                    artifactRatingComments = artifactRatingComments.concat(response.results);
                }
                me.setState({
                    artifactRatingComments: me.state.skipCommentIndex === 0 ? response.results : artifactRatingComments,
                    loadingMoreComments: false,
                    loadMoreComments: response.totalCount > me.state.defaultArtifactCount * (me.state.skipCommentIndex + 1),
                    averageOfRating: response.averageOfRating,
                    totalRatedUserCount: response.totalCount,
                    sortingComments: false
                });
                var currentUserResponse = response.results.filter(function (userData) {
                    return userData.userId === me.props.user.userId
                });
                if (currentUserResponse.length > 0) {
                    me.setState({
                        ratingIndex: currentUserResponse[0].rating,
                        comments: currentUserResponse[0].comments
                    })
                }
            }
        });
        getArtifactRatingComments.submitRequest();
    },

    getSimilarArtifact: function (moduleId) {
        var me = this;
        var getSimilarArtifact = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}/similar?skip={1}&limit={2}".format(moduleId, this.state.skipIndex * this.state.defaultArtifactCount, this.state.defaultArtifactCount)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                response.results = (response.results || []).map(Skilltron.model.ArtifactModule.getArtifactModuleData);
                if (me.state.skipIndex !== 0) {
                    me.state.similarArtifact.results = me.state.similarArtifact.results.concat(response.results);
                }
                me.setState({
                    isLoadedSimilarArtifact: true,
                    similarArtifact: me.state.skipIndex === 0 ? response : me.state.similarArtifact,
                    loadingMoreSimilarArtifact: false,
                    loadMore: response.count > me.state.defaultArtifactCount * (me.state.skipIndex + 1),
                    totalArtifactCount: response.count,
                    loadedArtifactCount: response.results.length
                });
            }
        });
        getSimilarArtifact.submitRequest();
    },

    onCloseArtifact: function () {
        var me = this;
        this.refs.navBackButton?.goBack();
        setTimeout(function () {
            if (me.props.toUpdateWhatsNew && !me.state.isComplete) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("corpLandPageView.recommendationsView.exploreArtefacts")
                });
            }
        }, 500);

        Skilltron.app.AppHelper.fire("corporateflow:enrolledToArtifact", this.props.moduleData);
    },

    loadMoreSimilarArtifact: function () {
        var me = this;
        this.setState({
            skipIndex: this.state.skipIndex + 1,
            loadingMoreSimilarArtifact: true
        }, function () {
            me.getSimilarArtifact(me.props.moduleData.moduleId)
        })
    },

    loadMoreComments: function () {
        var me = this;
        this.setState({
            skipCommentIndex: this.state.skipCommentIndex + 1,
            loadingMoreComments: true
        }, function () {
            me.getArtifactRatingComments(me.props.moduleData.moduleId)
        })
    },

    showArtifact: function (module, viewSource) {
        if (this.props.onArtifactModuleItemClick === null) {
            window.location.replace(module.getShareUrl(viewSource, this.props.toUpdateWhatsNew));
        } else {
            this.props.onArtifactModuleItemClick(module, viewSource);
        }
    },

    renderModuleDetails: function (module) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                        onEnrolled={this.updateModuleState}
                        onModuleOpen={this.showArtifact}
                        user={this.props.user}
                                                                                viewSource={Skilltron.model.Artifact.ViewSource.RELATED}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    updateModuleState: function (module) {
        var similarArtifact = this.state.similarArtifact;
        var artifact = similarArtifact.results.find(function (a) {
            return a.moduleId === module.moduleId;
        });
        if (!!artifact) {
            artifact.setEnrollmentState(true);
            this.setState({
                similarArtifact: similarArtifact
            });
        }
    },

    trackArticleRead: function (scrollConfig) {
        var artifactContent = this.refs.artifactcontent;
        var scrollHeight = artifactContent.scrollHeight + this.refs.artifactcontentaisummary?.scrollHeight;
        var progress = (scrollConfig.scrollTop / (scrollHeight - scrollConfig.clientHeight)) * 100;
        this.setState({
            progress: progress > 100 ? 100 : progress
        })
    },

    calculateAspectRatio: function (width, height) {
        return (height === 0) ? width : this.calculateAspectRatio(height, width % height);
    },

    getAspectRatio: function () {
        var w = screen.width;
        var h = screen.height;
        var r = this.calculateAspectRatio(w, h);
        return "{0}:{1}".format(w / r, h / r);
    },

    handleYTPlayerInit: function (event) {
        this.youtubePlayer = event.target;
        const me= this;
        try {
            if(this.youtubePlayer.isMuted()) {
                this.youtubePlayer.unMute();
            }
            const lastPosition = me.state.artifact.lastPlayedDuration;
            if (lastPosition > 0) {
                this.youtubePlayer.seekTo(lastPosition, true);
                setTimeout(() => {
                    me.youtubePlayer.pauseVideo();
                }, 500);

            }
            this.checkAndUpdateTimeSpent(null,true);
        } catch(e) {
            console.error('Error seeking to last position:', e);
        }
    },

    onPlayerStateChange: function(event) {
        const PlayerState = window.YT.PlayerState;
        switch(event.data) {
            case PlayerState.PLAYING:
                if(!navigator.onLine){
                    this.handleOffline();
                    return;
                }
                this.continueTracking();
                Skilltron.app.AppHelper.fire("youtube:videoPlaying")
                break;
            case PlayerState.PAUSED:
                this.pauseTracking();
                Skilltron.app.AppHelper.fire("youtube:videoPaused")
                break;
            case PlayerState.BUFFERING:
                if (this.canTrack) {
                    this.pauseTracking();
                    Skilltron.app.AppHelper.fire("youtube:videoPaused")
                }
                break;
            case PlayerState.ENDED:
                this.pauseTracking();
                Skilltron.app.AppHelper.fire("youtube:videoPaused")
                break;
        }
    },

    handleOffline: function () {
        if (this.state.artifact.isVideo()) {
            this.showOfflinePopup();
            this.pauseTracking();
        }
    },

    showOfflinePopup: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("youtubeActivityView.networkError") ||"offline",
        });
    },

    renderArtifactContent: function () {
        var isLoaded = this.state.isLoaded;
        var artifactHtml, artifactContent;
        switch (this.props.moduleData.artifactType) {
            case "video":
                if (isLoaded) {
                    artifactContent = this.renderYTPlayer();
                }
                else {
                    artifactContent = (<div className={"video-shimmer-data"}>
                        <div className="loading-spinner"/>
                    </div>);
                }
                break;
            case "podcast":
                if(isLoaded){
                    artifactContent = (
                        <div className={"podcast-player-container"}>
                            <img className={"podcast-image"} src={this.state.artifact.getPosterImage()} />
                            {
                                !!this.state.artifact.content
                                    ? (<div className="podcast-transcript"
                                    dangerouslySetInnerHTML={{__html: this.state.artifact.content}}
                                    key={this.state.updateKey}/>
                                    ) : (null)
                            }
                            <div className={"artifact-player-wrapper"}>
                                <iframe
                                    key={this.state.artifact.moduleId}
                                    className={"artifact-player"}
                                    ref={"artifactPlayer"}
                                    src={this.state.artifact.playerUrl}>
                                </iframe>
                            </div>
                        </div>
                    )
                }else {
                    artifactContent = (<div className={"video-shimmer-data"}>
                        <div className="loading-spinner"/>
                    </div>);
                }
                break;
            case "article":
            default:
                if (isLoaded) {

                    artifactContent = (<div className="article-raw-content"
                                            dangerouslySetInnerHTML={{__html: this.state.artifact.htmlContent}}
                                            key={this.state.updateKey}/>);
                }
                else {
                    artifactContent = this.state.artifactMockContent;
                }
                break;
        }
        return artifactContent;
    },

    checkYoutubeAccess: function(cb){
        var me = this;
        const setVideoErrorState = function (isVideoPlaybackError) {
            me.setState({
                isVideoPlayerInitialised: true,
                isVideoPlaybackError: isVideoPlaybackError
            }, function() {
                cb && cb();
            });
        }

        if(isYTAccessRestricted) {
            setVideoErrorState(true);
            return;
        }

        const script = document.createElement("script");
        script.src = "https://www.youtube.com/iframe_api";
        script.onload = () => {setVideoErrorState(false);}
        script.onerror = () => {isYTAccessRestricted = true; setVideoErrorState(true);}
        document.body.appendChild(script);
    },

renderYTPlayer: function() {
    if(this.state.isVideoPlaybackError) {
        return this.renderVideoUnavailableView();
    }

    return (
        <div className="video-wrapper">
            <YoutubePlayer
                onReady={this.handleYTPlayerInit}
                className={"react-youtube-player"}
                videoId={this.state.artifact.videoId}
                onStateChange={this.onPlayerStateChange}
                opts={{
                    playerVars: {
                        disablekb: 1,
                        rel:0
                    }
                }}
            />
            {
                !this.state.isVideoPlayerInitialised && (
                    <div className={"video-shimmer-data"}>
                        <div className="loading-spinner"/>
                    </div>
                )
            }
        </div>
    );
},

    renderVideoUnavailableView: function() {
        return (
            <div className="playback-unavailable-container">
                <img className="video-unavailable-icon" src={"Images/artifact/video-playback-unavailable.svg"} alt="artifact-video-playback-unavailable" />
                <div className="description-container">
                    <h2>{S.getLocaleText("artifactView.videoPlaybackUnavailable")}</h2>
                    <p>{S.getLocaleText("artifactView.videoPlaybackUnavailableDesc")}</p>
                </div>
            </div>
        );
    },

    renderRatings: function () {
        var averageOfRating = this.state.averageOfRating;
        var ratingInfo = averageOfRating ?
            S.getLocaleText("artifactView.artefactRatingDisplay").format(averageOfRating, this.state.totalRatedUserCount) :
            <em className={"not-rated"}>{S.getLocaleText("artifactView.artefactNotYetRated")}</em>;
        return (<div className={"rating-container"}>
            <h4 className={"article-sub-header"}>{S.getLocaleText("artifactView.ratingLabel")}</h4>
            <div className={"article-rating"}>
                <SkilltronUI.util.RatingStars totalStarCount={5}
                    ratingStarCount={(averageOfRating || 0).toString()}
                                              appIconSize={30} showRateCountText={false}/>
                <span>{ratingInfo}</span>
            </div>
        </div>);
    },

    scrollToCurrentUserComment: function () {
        var me = this;
        this.refs.currentuserrating.scrollIntoView({behavior: "smooth", block: 'nearest'});
        this.setState({
            highlightCurrentUserRating: true
        }, function () {
            setTimeout(function () {
                me.setState({
                    highlightCurrentUserRating: false
                });
            }, 2000);
        })
    },

    getSortOptions: function () {
        return [
            {
                value: 1,
                label: S.getLocaleText("artifactView.sortOptions.latestFirst")
            },
            {
                value: 2,
                label: S.getLocaleText("artifactView.sortOptions.highestRating")
            },
            {
                value: 3,
                label: S.getLocaleText("artifactView.sortOptions.lowestRating")
            }
        ];
    },

    renderSort: function () {
        var isLoading = this.state.loadingMoreComments === true;
        var sortOptions = this.getSortOptions();
        return (
            <div className="learner-sort-ctr buzz-sort-ctr" key={"sort-{0}".format(this.state.filterkey)}>
                <AppIcon ctrCls="sort-icon" iconCls="sort-down-icon-18" isNewIcon={true}/>
                <SelectControl className={"learner-sort-dropdown "}
                    value={this.state.selectedSortOption.value}
                    options={sortOptions}
                    onChange={this.selectSortType}
                    clearable={false}
                    searchable={false}
                    aria-expanded={false}
                    disabled={isLoading}
                    placeholder={S.getLocaleText("common.sortByPlaceHolder")}
                />
            </div>

        );
    },

    selectSortType: function (selectedSortOption) {
        this.setState({
            selectedSortOption: selectedSortOption,
            filterkey: new Date().valueOf(),
            sortingComments: true
        }, function () {
            this.getArtifactRatingComments(this.props.moduleData.moduleId);
        });
    },

    renderComments: function () {
        var toRenderComments = [];
        var checkandRenderLoadMore = this.state.loadMoreComments && !this.state.loadingMoreComments ? (
            <div className={"load-more text-center"}>
                <AppButton buttonLabel={S.getLocaleText("common.loadMore")}
                    buttonIconCls="icon-reupload" buttonCls=""
                           clickHandler={this.loadMoreComments}/>
            </div>) : null;
        var sortingComments = this.state.sortingComments;
        var loadingMore = this.state.loadingMoreComments || sortingComments ? (<div className={"load-more text-center {0}".format(sortingComments ? "sorting-loader" : "")}>
            <div className={"loading-spinner"}/>
        </div>) : null;
        var isArtifactCommentsEnabled = this.props.user.isArtifactCommentsEnabled();
        this.state.artifactRatingComments.forEach(function (data, i) {
            var nameChar = data.profilePic == null && data.userDisplayName ? Skilltron.model.User.getProfileAlias(data.userDisplayName) : "";
            var userImage = data.profilePic === null && data.userDisplayName ? <div className="round-thumbnail">
                <div className="thumbnail-name">
                    {nameChar}
                </div>
            </div> : <div className="round-thumbnail"
                          style={{backgroundImage: "url({0})".format(Skilltron.app.SimpleFileHelper.getThumbnailUrl(data.profilePic))}}/>;
            var reviewedOn = moment.utc(data.reviewedOn).toDate();
            var reviewedOnFromNow = moment(reviewedOn).fromNow();
            var isCurrentUserRating = data.userId === this.props.user.userId;
            var editDeleteContainer = isCurrentUserRating && (<div className="edit-delete-section">
                <AppButton buttonIconCls="icon-edit" clickHandler={this.triggerComment.bind(null, true, false, true)} />
                <AppButton buttonIconCls="icon-trash" clickHandler={this.showConfirmationToDeleteReview} />
            </div>);
            if (data.rating) {
                toRenderComments.push(
                    <div
                        className={"user-comments {0} {1} {2}".format(data.profilePic == null && data.userDisplayName ? "corp-thumbnail-image" : "", this.state.highlightCurrentUserRating && isCurrentUserRating ? "highlight-user-rating" : "", this.state.deletingComments && isCurrentUserRating ? "loading-view" : "")}
                        key={i}
                        ref={this.hasUserRatedArtifact() && isCurrentUserRating ? "currentuserrating" : ""}>
                        <div className={"comment"}>
                            {userImage}
                            <div className={"user-name"}>{data.userDisplayName}</div>
                            <SkilltronUI.util.RatingStars totalStarCount={5}
                                ratingStarCount={data.rating ? data.rating.toString() : "0"}
                                                          appIconSize={30} showRateCountText={false}/>
                        </div>
                        <div className={"comment-section {0}".format(isCurrentUserRating ? "current-user-comment" : "")}>
                            <p>{data.comments}</p>
                            {editDeleteContainer}
                        </div>
                        <div className={"duration"}>{reviewedOnFromNow}</div>
                    </div>
                );
            }
        }, this);
        var isCommentsAvailable = toRenderComments.length > 0;
        var emptyDataMsg = isArtifactCommentsEnabled ? S.getLocaleText("artifactView.noCommentsText") : S.getLocaleText("artifactView.noRatingsText");
        return (<div className={"comments-container"}>
            <div className={"header {0}".format(isArtifactCommentsEnabled ? "" : "comment-disabled")}>
                {isArtifactCommentsEnabled && <h4 className={"article-sub-header"}>{S.getLocaleText("artifactView.commentsLabel")}</h4>}
                {isCommentsAvailable ? this.renderSort() : ""}
            </div>
            {isCommentsAvailable ? toRenderComments : <p>{emptyDataMsg}</p>}
            {checkandRenderLoadMore}
            {loadingMore}
        </div>);
    },

    showConfirmationToDeleteReview: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={S.getLocaleText("artifactView.deleteReviewConfirmationMsg")}
                    onSubmit={this.deleteArtifactRatingComments}
                    onCancel={function () {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });
    },

    renderSimilarArtifact: function () {
        var me = this, toRenderSimilarArtifact = [];
        if (this.state.similarArtifact.results && this.state.similarArtifact.results.length > 0) {
            this.state.similarArtifact.results.forEach(function (module, i) {
                toRenderSimilarArtifact.push(
                    <SkilltronUI.view.exploration.ModuleExplorationItemView key={"{0}-{1}".format(module.moduleId, i)}
                        user={this.props.user}
                        moduleData={module}
                        userContext={this.props.userContext}
                                                                            onModuleItemClick={this.renderModuleDetails}/>
                );

            }, this);
        }
        var renderRelatedArtifact = this.state.isLoadedSimilarArtifact ? toRenderSimilarArtifact : (
            <div className="text-center center-message">
                <div className="loading-spinner"/>
                <div>{S.getLocaleText("artifactView.relatedArtefactsFetchingMessage")}</div>
            </div>);
        var checkandRenderLoadMore = this.state.loadMore && !this.state.loadingMoreSimilarArtifact ? (
            <div className={"load-more text-center"}>
                <AppButton buttonLabel={S.getLocaleText("common.loadMore")}
                    buttonIconCls="icon-reupload" buttonCls=""
                           clickHandler={this.loadMoreSimilarArtifact} uniqueId={1747038262533}/>
            </div>) : null;
        var loadingMore = this.state.loadingMoreSimilarArtifact ? (<div className={"load-more text-center"}>
            <div className={"loading-spinner"}/>
        </div>) : null;
        return (<div className={"similar-article-video"}>
            <h4 className={"article-sub-header"} data-dz-unique-id={`article-sub-header-1745399622388-text`}>{S.getLocaleText("artifactView.relatedLabel")}</h4>
            <div className={"similar-article-video-container"} key={this.state.updateKey}>
                {renderRelatedArtifact}
                {checkandRenderLoadMore}
                {loadingMore}
            </div>
        </div>);
    },

    getTags: function () {
        var tags = [];
        if (this.state.artifact.tags) {
            this.state.artifact.tags.forEach(function (tag, i) {
                tags.push(<span key={i} className={"tag-container"} data-dz-unique-id={`tag-container-1747037748009${i}-span`}>{tag}</span>)
            })
        }
        return tags;
    },

    getSkills: function () {
        var skills = [];
        if (this.state.artifact.skills) {
            this.state.artifact.skills.forEach(function (skill, i) {
                skills.push(<span key={i} className={"tag-container"} data-dz-unique-id={`tag-container-1747037765059${i}-span`}>{skill}</span>)
            })
        }
        return skills;
    },

    isArtifactWithoutTagsandSkills: function () {
        return this.state.isLoaded && this.getTags().length === 0 && this.getSkills().length === 0;
    },

    isArtifactWithoutSimilarArtifact: function () {
        return this.state.isLoadedSimilarArtifact && this.state.totalArtifactCount === 0;
    },

    triggerComment: function (isOpenCommentBox, toCloseArtifact, isEdittingComments) {
        this.setState({
            isOpenCommentBox: isOpenCommentBox,
            toCloseArtifact: toCloseArtifact,
            isEdittingComments: isEdittingComments === true
        }, function () {
            if (!isOpenCommentBox && this.state.artifact.isArticle()) {
                if (toCloseArtifact) {
                    // User is completing - don't resume tracking, close artifact
                    this.onCloseArtifact();
                } else {
                    // User canceled - resume tracking, go back to reading
                    this.addUserIdleHandlers();
                    this.continueTracking();
                }
            } else if (!isOpenCommentBox && !this.state.artifact.isArticle()) {
                // For videos/podcasts, handle completion
                if (toCloseArtifact) {
                    this.onCloseArtifact();
                }
            }

            if (this.hasUserRatedArtifact() && !toCloseArtifact) {
                this.scrollToCurrentUserComment();
            }
        });
    },

    removeUserIdleHandlers: function () {
    if (this.state.artifact.isArticle()) {
        document.removeEventListener('mousemove', this.continueTracking);
        document.removeEventListener('scroll', this.continueTracking);
        document.removeEventListener('click', this.continueTracking);
    }
},

    closeThankYouMsg: function () {
        this.setState({
            showThankYouMsg: false
        }, function () {
            this.triggerComment(false, this.state.toCloseArtifact, this.state.isEdittingComments);
        })
    },

    handleRating: function (index) {
        this.setState({
            ratingIndex: index
        })
    },

    commentChange: function (textInput) {
        this.setState({comments: textInput});
    },

    renderCommentBox: function () {
        var ratingStars = [];
        var cancelComment = (<AppButton buttonLabel="common.cancelButton"
            clickHandler={this.triggerComment.bind(null, false, false, this.state.isEdittingComments)}
                                        buttonCls="secondary-button"/>);
        var notAllowToAddReviews = this.state.ratingIndex === 0;
        for (let i = 5; i >= 1; i--) {
            ratingStars.push(<input type="radio" name="rating" id={"rating-{0}".format(i)}
                onChange={this.handleRating.bind(null, i)}
                                    checked={i === this.state.ratingIndex} value={i}/>);
            ratingStars.push(<label key={i} htmlFor={"rating-{0}".format(i)}/>);
        }
        var thankYouMsg = (<div className="text-center center-message">
            <div className={"thankyou-msg"}>{S.getLocaleText("artifactView.thankYouMessageForRating")}</div>
            <div>
                <AppButton buttonLabel={"common.okayButton"}
                    clickHandler={this.closeThankYouMsg}
                           buttonCls="action artifact-submit-button"/>
            </div>
        </div>);
        var addingRateComments = (<div className="text-center center-message">
            <div className="loading-spinner"/>
            <div>{S.getLocaleText("artifactView.addRatingInProgress")}</div>
        </div>);
        var userMessage = this.state.showThankYouMsg ? thankYouMsg : addingRateComments;
        var isArtifactCommentsEnabled = this.props.user.isArtifactCommentsEnabled();
        var artifactCommentContent = this.state.addingRateComments || this.state.showThankYouMsg ? userMessage :
            (<div>
                <h3>
                    <span>{S.getLocaleText("artifactView.ratingPopup.title")}</span>
                    {S.getLocaleText("artifactView.ratingPopup.headerText")}
                </h3>
                <p>{S.getLocaleText("artifactView.ratingPopup.ratingMessageToUser")}</p>
                <div className={"rate-artifact"}>
                    <div className={"rating"}>
                        {ratingStars}
                    </div>
                </div>
                <div className={"comment-artifact"}>
                    {isArtifactCommentsEnabled && <div className="input-item">
                        <div className="input-label-item">
                            {S.getLocaleText("artifactView.ratingPopup.addComment")}
                        </div>
                        <SkilltronUI.util.ExpandingTextArea rows="5" onChange={this.commentChange}
                            value={this.state.comments}
                            maxCharacter={200}
                            toShowCurrentLength={true}
                            ctrCls="input-item artifact-textarea"
                                                            isRequired={false}/>
                    </div>}
                    <div className={"text-right"}>
                        {cancelComment}
                        <AppButton buttonLabel={"common.submit"} clickHandler={this.addArtifactRatingComments}
                                   buttonCls="action artifact-submit-button" disabled={notAllowToAddReviews}/>
                    </div>
                </div>
            </div>);
        var commentBox = (<div className={"artifact-comment-box"}>
            <ReactCSSTransitionGroup transitionName="comment-box-animation" transitionAppear={true}
                transitionAppearTimeout={700} transitionEnterTimeout={700}
                transitionLeaveTimeout={700}>
                <div className={"artifact-comment-content {0}".format(isArtifactCommentsEnabled ? "" : "comment-disabled")}>
                    {artifactCommentContent}
                </div>
            </ReactCSSTransitionGroup>
        </div>);
        return this.state.isOpenCommentBox ? commentBox : null;
    },

    renderSkillsandTags: function () {
        var isLoaded = this.state.isLoaded, tags, skills, skillsWithTags, renderSkillsandTags;
        skills = this.getSkills();
        tags = this.getTags();
        skillsWithTags = skills.concat(tags);
        renderSkillsandTags = this.isArtifactWithoutTagsandSkills() ? null : (<div className={"article-tags"}>
            <div className={"full-height"}>
                <h4 className={"article-sub-header"} data-dz-unique-id={`article-sub-header-1743766626404-text`}>{S.getLocaleText("artifactView.skillsAndTagsSection.heading")}</h4>
                <div className={"tag-holder"}>
                    {isLoaded ? skillsWithTags : this.state.mockTags}
                </div>
            </div>
        </div>);
        return renderSkillsandTags;
    },

    // copyArtifactUrl: function () {
    //     var module = Skilltron.model.ArtifactModule.getArtifactModuleData(this.state.artifact);
    //     var me = this;
    //     var shareUrl = module.getShareUrl();
    //     copyToClipboard(shareUrl);
    //     this.setState({
    //         isCopiedToClipboard: true
    //     }, function () {
    //         setTimeout(function () {
    //             me.setState({
    //                 isCopiedToClipboard: false
    //             });
    //         }, 3000);
    //     })
    // },

    displayShareArtifactView: function () {
        return (
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"learner-completion-list-overlay buzz-share-overlay"}>
                        <SkilltronUI.view.buzz.BuzzArtifactShareDisplay
                            ctrCls={"v-span-viewport-below-top-bar gr-full-width "}
                            artifact={this.state.artifact}
                            key={0}
                            onCancel={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                            }}
                            user={this.props.user} userContext={this.props.userContext}/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            })
        );
    },

    navigateToArtifact: function () {
        var me = this;
        me.pauseTracking(true);
        
        if (me.state.artifact.isArticle()) {
            me.removeUserIdleHandlers();
        }

        var artifactUrl = this.state.artifact.getArtifactSourceUrl();

        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <CorporateUserConfirmationAlertV2
                        yesButtonText={S.getLocaleText('artifactView.stayHereLabel')}
                        headerText=''
                        noButtonText={S.getLocaleText('artifactView.openANewTabLabel')}
                        swapButtons={true}
                        messageText={S.getLocaleText(`artifactView.openInNewTabWarningMsg.${me.state.artifact.getArtifactType()}`)}
                        onCancel={function () {
                            Skilltron.app.AppHelper.hideUserAlert();
                            window.open(artifactUrl, "_blank");
                        }}
                        onSubmit={function () {
                            Skilltron.app.AppHelper.hideUserAlert();
                            if (me.state.artifact.isArticle()) {
                                me.continueTracking();
                                me.addUserIdleHandlers();
                            }
                        }}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    onSubmitReport: function(reasonText) {
        if(reasonText === NSFWReportTypes.INAPPROPRIATE) {
            const homeUrl = this.props.user.getStartPageForUser(this.props.userContext, false);
            Skilltron.app.AppHelper.replaceUrl(homeUrl);
        }
    },

    renderTooltip: function () {
        if (this.state.canDisableDoneBtn && !this.state.isComplete)
            return (<span>
                <InfoIconTooltip tooltipCls={"artifact-tooltip"} rawHtml={S.getLocaleText(`artifactView.completeTooltipMsg.${this.state.artifact.getArtifactType()}`).format(this.props.user.getPlatformModuleConfiguration().getYoutubePlayerThreshold())} position={Skilltron.model.PositionTypes.BOTTOM} />
            </span>
            );
    },

    renderArtifactInfo: function () {
        if (!this.state.isLoaded) {
            return (<div className="artifact-info shimmer-data"></div>);
        }
        var artifact = this.state.artifact;
        var publishedOn = moment(artifact.publishedOn);
        var durationInSeconds = artifact.getArtifactDurationInMinutes() * 60;
        var infoNodes = [];
        if (publishedOn.isValid()) {
            infoNodes.push(<span key={1}>{publishedOn.format("MMM Do, YYYY")}</span>);
        }
        if (infoNodes.length > 0 && durationInSeconds > 0) {
            infoNodes.push(<span key={2}>.</span>)
        }
        if (durationInSeconds > 0) {
            infoNodes.push(
                <span key={3}>
                    {Date.formatToHumanizedText(durationInSeconds)}
                    {artifact.isArticle()
                        ? S.getLocaleText("artifactView.artefactDuration.readLabel")
                        : (
                            artifact.isPodcast()
                                ? S.getLocaleText("artifactView.artefactDuration.listenLabel")
                                : S.getLocaleText("artifactView.artefactDuration.watchLabel")
                        )}
                </span>
            );
        }
        return (
            <div className="artifact-info">
                {infoNodes}
            </div>
        );
    },

    renderAISummary: function () {
        const {aiGeneratedSummary, publishedOn} = this.state.artifactAISummary;

        return (
            <div className="ai-summary-accordion" ref={"artifactcontentaisummary"}>
                <div
                    className="ai-summary-accordion-header"
                    onClick={() => this.setState({showFullAiDescription: !this.state.showFullAiDescription})}
                >
                    <div className={"ai-title"}>
                        <img src="Images/aiIcon.svg" alt="AI Icon" />
                        <div className="subtext-container">
                            <div className='ai-summary-tab-title ai-summary-accordion-title'>
                                <span>{S.getLocaleText("exploreView.moduleDetailedPopup.tabs.aiSummaryTabText")}</span>
                                <SkilltronUI.util.SlickImage ctrCls="feedback-item-icon-background"
                                                                        imageUrl={"Images/ai_summary_star.svg"}/>
                            </div>
                            {this.state.showFullAiDescription
                                ? <div className='generated-on-summary'>
                                    {S.getLocaleText("exploreView.moduleDetailedPopup.generatedOn")
                                        .format(moment(publishedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime()))}
                                </div>
                                : <div className="minified-description generated-on-summary">{aiGeneratedSummary}</div>}
                        </div>
                    </div>
                    <AppIcon isNewIcon={true} iconCls={"accordion-drop-down"} ctrCls="" />
                </div>
                {this.state.showFullAiDescription && <div className={'ai-summary-accordion-body'}>
                    {<AiSummaryView summary={aiGeneratedSummary} generatedOn={publishedOn} />}
                </div>}
            </div>
        )
    },

    render: function () {
        var isLoaded = this.state.isLoaded;
        var moduleData = new Skilltron.model.ArtifactModule(this.props.moduleData)
        var isArticle = moduleData.isArticle();
        var isLoadedSimilarArtifact = this.state.isLoadedSimilarArtifact;
        var loadingViewCls = isLoaded ? "" : "loading-view";
        var completeLabel = S.getLocaleText("artifactView.completeLabel") ;
        var closeLabel = S.getLocaleText("common.closeButton");
        if(!this.state.isComplete){
            completeLabel = S.getLocaleText("artifactView.finishReadingLabel");
            closeLabel = moduleData.isPodcast()
                ? S.getLocaleText("artifactView.listenLaterLabel")
                : moduleData.isVideo()
                    ? S.getLocaleText("artifactView.watchLaterLabel")
                    : S.getLocaleText("artifactView.readLaterLabel");
            if(this.state.artifact.isVideo()) {
                completeLabel = S.getLocaleText("artifactView.finishWatchingLabel");
            } else if(this.state.artifact.isPodcast()) {
                completeLabel = S.getLocaleText("artifactView.finishListeningLabel");
            }
        }
        var markAsCompleteLabel = isLoaded && this.state.isLoadComplete ? completeLabel : S.getLocaleText("artifactView.waitLabel");
        var openCommentBox = isLoaded ? this.triggerComment.bind(null, true, false) : Utils.emptyFn;
        var shareOnBuzzPost = isLoaded && isLoadedSimilarArtifact ? this.displayShareArtifactView : Utils.emptyFn;
        var openArtifactUrl = isLoaded && isLoadedSimilarArtifact ? this.navigateToArtifact : Utils.emptyFn;
        var artifactHead = isArticle ? (
            <h3 className={"article-header {0}".format(loadingViewCls)}>{this.state.artifact.name}</h3>) : null;
        var artifactHeadLogo = (<span className="article-header-logo"
                                      style={{backgroundImage: "url({0}".format(this.state.artifact.moduleTypeImageUrl)}}/>);
        var relatedArtifact = this.isArtifactWithoutSimilarArtifact() ? null : (<div
            className={"related-articles {0}".format(this.isArtifactWithoutTagsandSkills() ? "article-without-tags" : "")}>
            {this.renderSimilarArtifact()}
        </div>);
        var isArtifactWithoutSimilarandSkillsTags = this.isArtifactWithoutSimilarArtifact() && this.isArtifactWithoutTagsandSkills();
        var tagsSkillsWithRelatedArtifacts = isArtifactWithoutSimilarandSkillsTags ? null : (
            <div className={"tag-with-related-articles full-height"}>
                {this.renderSkillsandTags()}
                {relatedArtifact}
            </div>);
        var ratioCls = "";
        if (this.state.artifact.isVideo()) {
            var aspectRatio = this.getAspectRatio();
            switch (aspectRatio) {
                case "16:9":
                    ratioCls = "vary-large-screen";
                    break;
                case "8:5":
                    ratioCls = "large-screen";
                    break;
                case "5:4":
                    ratioCls = "medium-screen";
                    break;
                case "6:5":
                    ratioCls = "small-screen";
                    break;
                case "4:3":
                    ratioCls = "normal-screen";
                    break;
                default:
                    ratioCls = "vary-large-screen";
                    break;
            }
        }

        const isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        const isNSFWEnabled = this.props.user.isNSFWContentManagementEnabled();

        // var copiedToClipBoard = this.state.isCopiedToClipboard ? (<div className={"copied-prompt-msg"}>{"Copied To Clipboard"}</div>) : null;
        return (<div className={"article-container v-span-viewport-below-top-bar full-height"}>
            <div className={"full-screen-header bread-crumb"}>
                <div className={"source element"}>
                    <div className="artifact-top-bar">
                        <span className="artifact-title">{this.state.artifact.name}</span>
                        {artifactHeadLogo}
                    </div>
                </div>
                <div className={"artifact-control-section"}>
                    {this.hasUserRatedArtifact() && <AppButton
                        buttonIconCls={this.hasUserRatedArtifact() ? "icon-rating-star-fill-18" : "icon-rating-star-18"}
                        buttonCls={"artifact-action-icon {0}".format(loadingViewCls)}
                        isNewIcon={true}
                        clickHandler={this.hasUserRatedArtifact() ? this.scrollToCurrentUserComment.bind(null, null) : openCommentBox}
                        uniqueId={1745397566061}
                    />}
                    {this.hasUserRatedArtifact() && this.props.user.isArtifactCommentsEnabled() && <AppButton buttonIconCls="icon-comment-18"
                        buttonCls={"artifact-action-icon {0}".format(loadingViewCls)}
                        isNewIcon={true}
                               clickHandler={this.hasUserCommentedOnArtifact() ? this.scrollToCurrentUserComment.bind(null, null) : openCommentBox} uniqueId={1745397581504}/>}

                    { (isLearner === true && isNSFWEnabled === true) &&
                        <AppButton
                            buttonIconCls="icon-report-flag"
                            buttonCls={loadingViewCls}
                            clickHandler={this.toggleShowReportContent}
                            isNewIcon={true}
                            uniqueId={1745397596634}
                        />
                    }

                    {this.props.user.isBuzzEnabled() &&
                    <AppButton buttonIconCls="icon-share" buttonCls={loadingViewCls} clickHandler={shareOnBuzzPost} uniqueId={1745397614829}/>}
                    <AppButton buttonIconCls="icon-publish"
                               buttonCls={loadingViewCls} clickHandler={openArtifactUrl} uniqueId={1745397629702}/>
                    <AppButton buttonLabel={markAsCompleteLabel}
                        buttonIconCls={this.state.isComplete && isLoaded && this.state.isLoadComplete ? "icon-correct" : ""}
                        buttonCls={"secondary-button {0}".format(this.state.isComplete && isLoaded && this.state.isLoadComplete ? "completed-button" : "")}
                        clickHandler={this.handleFinishAttempt}
                        disabled={this.state.isComplete || this.state.isVideoPlaybackError || this.state.canDisableDoneBtn} uniqueId={1745397645581} />
                    {this.renderTooltip()}
                    <SkilltronUI.util.BackNavigationControl ref={"navBackButton"}
                        ctrCls={"secondary-button"}
                        displayLabel={closeLabel}
                        displayType={Skilltron.model.BackNavDisplayType.BUTTON}
                                                            onBack={this.onCloseArtifact}/>
                    {/* {copiedToClipBoard} */}
                </div>
            </div>
            <div className={"article-body {0}".format(moduleData.isPodcast() ? "podcast" : "")}>
                <div className={"scroll-progress"} style={{width: '{0}%'.format(this.state.progress)}}/>
                <Scrollbars ref={"artifactbody"} onScrollFrame={isArticle ? this.trackArticleRead : Utils.emptyFn}>
                    <div className={"article-body-content full-height"}>
                        <div
                            className={"artifact-content full-height {0}".format(isArtifactWithoutSimilarandSkillsTags ? "artifact-without-similar" : "")}>
                            {!isArticle ? this.renderArtifactInfo() : (null)}
                            {this.state.artifactAISummary?.aiGeneratedSummary && this.renderAISummary()}
                            <div
                                className={"article {0} {1} {2}".format(this.state.artifact.source, "{0}-content".format(isArticle ? "" : moduleData.artifactType), ratioCls)}
                                ref={"artifactcontent"}>
                                {artifactHead}
                                {isArticle ? this.renderArtifactInfo() : (null)}
                                {this.renderArtifactContent()}
                            </div>
                            {this.renderRatings()}
                            {this.renderComments()}
                        </div>
                        {tagsSkillsWithRelatedArtifacts}
                    </div>
                </Scrollbars>
            </div>
            {this.renderCommentBox()}
            {this.state.showReportContent === true && (
                <ReportContent toggleShowReportContent={this.toggleShowReportContent}
                    entityId={this.state.artifact.moduleId}
                    entityType={Skilltron.model.Journey.LearningItemType.ARTIFACTS}
                    toggleShowToast={this.toggleShowToast}
                    onSubmit={this.onSubmitReport}
                />
            )}
            {this.shouldShowMarkAsCompletePopup() && <MarkAsCompletePopup onAcknowledge={this.acknowledgeMarkAsCompletePopup} content={S.getLocaleText(`artifactViewer.mandatoryCompletionMessage.${this.state.artifact.getArtifactType()}`)} />}
            {this.state.showEarlyCompletionWarning && this.renderEarlyCompletionWarningPopup()}
            {this.state.showToast === true && (
                <Toast
                    toastId={new Date().valueOf()}
                    message={S.getLocaleText("nsfwReportContent.miscellaneous.toastSuccess")}
                    autoDismiss={true}
                    autoDismissTime={2000}
                    type={Toast.Type.SUCCESS}
                    position={Toast.Position.BOTTOM_LEFT}
                    showTitle={false}
                    onClose={this.toggleShowToast}
                />
            )}
        </div>);
    }
});
