import DisprzBanner from "../../../components/disprz-components/Banner/DisprzBanner";
import EarlyCompletionWarningPopup from "../../../components/EarlyCompletionWarningPopup";
import MarkAsCompletePopup from "../../../components/MarkAsCompletePopup";
import { checkActivityEarlyCompletion } from "../../../helpers/CheckActivityEarlyCompletion";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.interactive")

SkilltronUI.view.interactive.InteractiveViewer = React.createClass({
    mixins: [SkilltronUI.mixin.InActiveActivityTrackerMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        interactiveActivity: React.PropTypes.object.isRequired,
        onReUpload: React.PropTypes.func,
        onStartPointSelection: React.PropTypes.func,
        onDone: React.PropTypes.func,
        canEdit: React.PropTypes.bool,
        activity: React.PropTypes.object,
        canEditSettings: React.PropTypes.bool,
        isLearner: React.PropTypes.bool,
        user: React.PropTypes.object.isRequired,
        saveAnalytics: React.PropTypes.func,
        defaultToAnalyticsMode: React.PropTypes.bool,
        totalUserCount: React.PropTypes.number,
        isOldScorm: React.PropTypes.bool,
        isGoOneModule: React.PropTypes.bool,
        estimatedDuration: React.PropTypes.number,
        onDoneValidator: React.PropTypes.func,
        durationManipulatorRenderer: React.PropTypes.func,
        isReopened: React.PropTypes.bool,
        moduleType: React.PropTypes.number,
        batchNames: React.PropTypes.array,
        showMandatoryActivityPopup: React.PropTypes.func,
        reUpload: React.PropTypes.bool
    },

    fetchingLatestState: false,
    timeoutId: null,

    getDefaultProps: function () {
        return {
            ctrCls: "",
            canEdit: false,
            canEditSettings: false,
            onReUpload: Utils.emptyFn,
            onStartPointSelection: Utils.emptyFn,
            onDone: Utils.emptyFn,
            saveAnalytics: Utils.emptyFn,
            defaultToAnalyticsMode: false,
            isGoOneModule: false,
            estimatedDuration: 0,
            onDoneValidator: Utils.emptyFn,
            durationManipulatorRenderer: Utils.emptyFn,
            isReopened: false,
            showMandatoryActivityPopup: Utils.emptyFn,
            reUpload: false
        };
    },

    getInitialState: function () {
        var activity = this.props.activity;
        return {
            playableFileIndex: 0, // State variable to facilitate changing of playable files within the Interactive activity
            usageAnalyticsModel: new Skilltron.activity.model.ActivityInteractiveUsageAnalyticsModel({
                userId: this.props.user.userName,
                userName: "{0} {1}".format(this.props.user.firstName, this.props.user.lastName),
                isScrom: this.props.interactiveActivity.isScrom,
                isAnimatedPpt: this.props.interactiveActivity.isAnimatedPpt,
                previousUsageAnalytics: this.props.interactiveActivity.usageAnalytics
            }),
            estimatedDuration: activity.getAssessedDuration() * 60,
            isFullScreen: false,
            viewState: 1,
            showSettings: false,
            isMandatory: this.props.interactiveActivity.isMandatory,
            showDeleteConfirmation: false,
            showReuploadConfirmation:false,
            reUploadStatus: SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.HIDE,
            activitySettings: {},
            showEarlyCompletionWarning: false,
            showMarkAsCompletePopup: true,
            isMarkAsCompleted: false,
            isMarkAsCompleteBtnEnable: false,
            renderIframeAfterAcknowledge: false,
        };
    },

    componentDidMount: function () {
         if (this.state.usageAnalyticsModel.isUsageComplete()) {
            this.setState({isMarkAsCompleteBtnEnable: true})
         }
        
        this.receiveScormStatementsFn = this.receiveScormStatements.bind(this);
        Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
        Skilltron.app.AppHelper.bind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.bind("corporateflow:activityAnalyticsClicked", this.showActivityAnalytics);
        window.addEventListener("message", this.receiveScormStatementsFn, false);
        this.setState({
            viewState: this.props.defaultToAnalyticsMode ? 2 : this.state.viewState
        });
        if(this.props.activity?.isInProgress && !this.props.interactiveActivity.isScrom) {
          this.setupActivityTimeTracker();
          this.setState({renderIframeAfterAcknowledge : true});
        }
        if(this.props.interactiveActivity.isScrom && this.props.isLearner){
            this._handleVisibilityChangeBound = (e) => this.handleVisibilityChangeOnScrom(e, 'isScrom');
            document.addEventListener('visibilitychange', this._handleVisibilityChangeBound);
        }
    },

    componentWillReceiveProps: function (nextProps) {
        if (nextProps.defaultToAnalyticsMode) {
            this.showActivityAnalytics();
        }
    },

    showActivityAnalytics: function () {
        this.setState({
            viewState: 2
        });
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
        window.removeEventListener("message", this.receiveScormStatementsFn, false);
        Skilltron.app.AppHelper.unbind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.unbind("corporateflow:activityAnalyticsClicked", this.showActivityAnalytics);
        if (this._handleVisibilityChangeBound) {
             document.removeEventListener('visibilitychange', this._handleVisibilityChangeBound);
        }
        this.clearTimer();
    },
    handleVisibilityChangeOnScrom: function (e, visibilityChangeName = null) {
        if (document.hidden && visibilityChangeName == 'isScrom') { 
            this.handleRedirectOnVisibilityChange();
        }
        else{
            this.clearTimer();
        }
    },

    handleRedirectOnVisibilityChange: function() {
        const threshold = this.props.user.getPlatformModuleConfiguration().getInteractiveTabSwitchThreshold();
        this.clearTimer();
        this.startTimer(threshold);
    },

    startTimer: function (timeoutSec = 0) {
        this.clearTimer();
        this.timeoutId = setTimeout(() => {
            this.onDone();
        }, timeoutSec * 1000);
    },

    clearTimer: function () {
        if (this.timeoutId) {
        clearTimeout(this.timeoutId);
        this.timeoutId = null;
        }
    },

    receiveScormStatements: function (event) {
        var origin = event.origin || event.originalEvent.origin; // For Chrome, the origin property is in the event.originalEvent object.
        var dataObj = typeof (event.data) === "string" ? JSON.parse(event.data) : event.data;
        if (event.data && dataObj.type) {
            try {
                var dataObj = typeof (event.data) === "string" ? JSON.parse(event.data) : event.data;
                if (dataObj.type && dataObj.type === "disprz_scromInit") {
                    var studentData = this.state.usageAnalyticsModel.getCurrentUsageAnalytics();
                    var data = JSON.stringify({
                        type: "disprz_studentData",
                        data: studentData,
                        suppressLaunchScreen: this.props.isGoOneModule
                    });
                    document.getElementById("scromFrame").contentWindow.postMessage(data, '*');
                } else if (dataObj.type && dataObj.type === "disprz_scromClose") {
                    if (this.fetchingLatestState && !!!dataObj.force) {
                        this.fetchingLatestState = false;
                    }else
                    {
                    this.props.onDone();
                    }
                } else if(dataObj.type && dataObj.type === "disprz_scromupdate") {
                    //console.log(JSON.parse(event.data));
                    var usageAnalyticsModel = this.state.usageAnalyticsModel;
                    var isActivityCompleted = usageAnalyticsModel.updatecurrentUsageAnalytics(dataObj);            
                    if (this.fetchingLatestState) {
                        this.checkAndCloseActivity();
                    }
                    if (isActivityCompleted) {
                        this.setState({isMarkAsCompleteBtnEnable: true});
                    }
                    this.props.saveAnalytics();
                    this.setState({
                        usageAnalyticsModel: usageAnalyticsModel
                    },()=>{
                        if (this.fetchingLatestState) {

                            this.checkAndCloseActivity();
                        }
                    });
                }
                else if(dataObj.type && dataObj.type === "disprz_scromLaunched"){
                    this.setupActivityTimeTracker();
                }
            }
            catch (e) {
                console.log("error on parsing data");
            }
        }
    },

    openSettings: function () {
        this.setState({
            showSettings: true,
            activitySettings: this.getActivitySettings()
        });
    },

    hideSettings: function () {
        this.setState({
            showSettings: false,
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivitySettingClose", this);
        });
    },

    checkAndCloseActivity: function () {
        this.closeActivity();
    },

    makeFullScreen: function () {
        var element = this.refs.interactiveContent;
        if (screenfull.enabled) {
            screenfull.request(element);
            this.setState({
                isFullScreen: true
            });
        }

    },

    exitFullScreen: function () {
        if (screenfull.enabled) {
            screenfull.exit();
            this.setState({
                isFullScreen: false
            });
        }
    },

    renderBanner: function () {
        return (
            <DisprzBanner
                uniqueId={1755844410837}
                content={S.getLocaleText("interactivityViewer.mandatoryCompletionMessage")}
                ctrCls={"mandatoryDefaultBanner"}
            />
        );
    },

    acknowledgeMarkAsCompletePopup: function() {
        this.setState({
            showMarkAsCompletePopup: false
        });
        if(!this.props.interactiveActivity.isScrom) {
            this.setupActivityTimeTracker();
            this.setState({renderIframeAfterAcknowledge : true});
        }
    },

    render: function () {
        const {isAnimatedPpt} = this.props.interactiveActivity;
        var extraCls = this.props.ctrCls + " include-embed-buttons", playableFileSelector = "";
        var doneBtnLabel = this.props.isLearner ? S.getLocaleText("skillDetailedView.creation.markAsCompleteLabel") : S.getLocaleText("common.saveButton");
        var isDisabled = this.props.isLearner ? this.props.interactiveActivity.isComplete ||
        !this.state.usageAnalyticsModel.isUsageComplete() ||
        (this.props.interactiveActivity.isScrom && !this.state.isMarkAsCompleteBtnEnable) : false;
        var actionButton = <AppButton buttonLabel={doneBtnLabel} buttonIconCls="icon-okay" uniqueId={1756100830499}
                                    disabled={isDisabled}  
                                    clickHandler={this.props.isLearner ? this.handleMarkAsComplete : this.onDone}/>;

        var reuploadButton = null, analyticsBtn = null, deleteBtn = "";
        var fullScreenButton = screenfull.enabled ? (
            <AppButton buttonLabel="common.fullscreen" buttonIconCls="icon-importnexport"
                       buttonCls="secondary-button"
                       clickHandler={this.makeFullScreen} uniqueId={1756100175656}/>) : "";
        if(this.props.isReopened && this.props.activity.isConsumed){
            reuploadButton = (
                <AppButton buttonLabel="common.reupload" buttonIconCls="icon-reupload"
                           buttonCls="reupload-activity-button hidden-xs hidden-sm hidden-md secondary-button"
                           clickHandler={this.toggleReuploadConfirmation} uniqueId={1756100508877}/>);
        }
        if (this.props.canEdit) {
            if (!this.props.interactiveActivity.isEmbedded) {
                actionButton =
                    <AppButton buttonLabel={S.getLocaleText("weblinkActivityView.interactiveViewer.startPoint")}
                               buttonCls="action"
                               buttonIconCls="icon-embed" clickHandler={this.setAsStartingPoint} uniqueId={1756100542315}/>;
            }
            if(!this.props.activity.isConsumed){
                reuploadButton = (
                    <AppButton buttonLabel="common.reupload" buttonIconCls="icon-reupload"
                               buttonCls="reupload-activity-button hidden-xs hidden-sm hidden-md secondary-button"
                               clickHandler={this.props.onReUpload} uniqueId={1756100569593}/>);
            }
            if (this.props.user.isMultiContentLanguageEnabled()) {
                deleteBtn = <AppButton buttonLabel="common.delete"
                                       buttonIconCls="icon-reupload"
                                       buttonCls="secondary-button reupload-activity-button hidden-xs hidden-sm shidden-md secondary-button"
                                       clickHandler={this.showDeleteConfirmation} uniqueId={1756100589294}/>
            }

            var pagesInfo = this.props.interactiveActivity.convertedPagesInfo;
            if (pagesInfo.length > 1) {
                var playableFiles = pagesInfo.map(function (pageInfo) {
                    return pageInfo.pageUrl;
                }, this);
                playableFiles = this.trimFilePaths(playableFiles);

                playableFileSelector =
                    <div className="playable-file-selector">
                        <SkilltronUI.util.Dropdown items={playableFiles} onSelect={this.changePlayableFile}/>
                    </div>;
                extraCls += " position-relative";
            }
        }

        var pageInfo = this.props.interactiveActivity.convertedPagesInfo[this.state.playableFileIndex];
        var iframeString = '<iframe   id="scromFrame" src="{0}" allow="autoplay *; microphone *; fullscreen *; camera *; display-capture *" frameBorder="0" allowfullscreen></iframe>'.format(pageInfo.pageUrl);

        var isOpenIntractiveInNewTab = this.props.isLearner && this.props.interactiveActivity.isXAPI && this.props.interactiveActivity.opensInNewTab();

        return (
            <div className={`document-activity-viewer interactive-type ${this.props.interactiveActivity.isScrom && 'isScrom'} ${extraCls}`}>
                {playableFileSelector}
                <div className={"interactive-activity-content"}
                    ref="interactiveContent">
                    {this.state.isFullScreen && screenfull.enabled ?
                        <AppButton clickHandler={this.exitFullScreen} buttonIconCls="icon-close-delete" uniqueId={1756100624550}
                                buttonCls="fullscreen-close-btn"/> : ""}
                    { isOpenIntractiveInNewTab ?
                        this.getIntractiveInNewTab(pageInfo.pageUrl) :
                    this.state.showMarkAsCompletePopup 
                    && this.props.isLearner 
                    && !this.props.interactiveActivity.isComplete && !this.props.activity?.isInProgress && !this.props.interactiveActivity.isScrom ?
                      null  : <div className={"iframe-wrapper"} dangerouslySetInnerHTML={{__html: iframeString}}/>}

                </div>

                <div className={`text-center buttons-ctr ${this.props.isLearner ? 'ctr-left interactive-content-height' : ''}`}>
                    {this.props.isLearner && <div className='mandatory-msg'data-dz-unique-id={`interactive-activity-mandatory-msg-1753938629050`}>
                            {this.renderBanner()}
                        </div>
                    }
                    {this.state.viewState === 1 && !this.props.reUpload ? reuploadButton : null}
                    {this.state.viewState === 1 && !isOpenIntractiveInNewTab ? fullScreenButton : null}
                    {this.state.viewState === 1 ? actionButton : null}
                    {this.state.viewState === 1 ? deleteBtn : null}
                </div>
                {this.checkAndRenderActivitySettings()}
                {this.checkAndRenderActivityAnalytics()}
                {this.checkAndRenderDeleteConfirmation()}
                {SkilltronUI.view.ActivityAssetReuploadHelper.renderReuploadConfirmation(this.state.showReuploadConfirmation,this.toggleReuploadConfirmation,this.props.onReUpload)}
                {!this.state.reUploadStatus
                    && this.props.isUploadCompleted
                    && SkilltronUI.view.ActivityAssetReuploadHelper.activityStatusAlert(SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.SUCCESS,this.onClosePopup,S.getLocaleText("common.file"))}
                {this.state.showEarlyCompletionWarning && this.checkAndRenderEarlyCompletionWarning()}
                {this.state.showMarkAsCompletePopup 
                    && this.props.isLearner 
                    && !this.props.interactiveActivity.isComplete && !this.props.activity?.isInProgress &&  <MarkAsCompletePopup onAcknowledge={this.acknowledgeMarkAsCompletePopup} content={S.getLocaleText("interactivityViewer.mandatoryCompletionMessage")}
                />}
            </div>
        );
    },

    getIntractiveInNewTab: function(url){
        var previewFrameContent = (
            <div className="intractive-new-tab-content text-center center-message">
                <div className="text-bold">{S.getLocaleText("weblinkActivityView.restrictedWeblink")}</div>
                <SkilltronUI.util.SlickImage ctrCls="rocket-image" imageUrl={"Images/Rocket.svg"}/>
                <AppButton buttonLabel={S.getLocaleText("weblinkActivityView.openNewTab")}
                            buttonIconCls="icon-publish"
                            buttonCls="secondary-button"
                            buttonData={url}
                            clickHandler={this.openLinkInNewTab} uniqueId={1756100686719}/>
            </div>);

        return previewFrameContent;
    },

    openLinkInNewTab: function (e, linkToOpen) {
        var win = window.open(linkToOpen, "_blank");
        win.focus();
    },

    toggleFullScreen: function () {
        var isFullScreen = !this.state.isFullScreen;
        this.setState({
            isFullScreen: isFullScreen
        })
    },

    checkAndRenderActivityAnalytics: function () {
        var analyticsPopUp = "";
        if (this.state.viewState === 2) {
            analyticsPopUp = <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay analytics-overlay scorm-overlay {0}".format(this.state.isFullScreen ? "fullscreen-overlay" : "")}>
                <div className={"overlay-container"}>
                    <div className={"overlay-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("interactiveActivityView.analyticsheading")}
                        </div>
                        <div className={"btn-container"}>
                            <AppButton
                                buttonCls={"toggle-fullscreen-btn"}
                                buttonIconCls={this.state.isFullScreen ? "icon-exit-fullscreen-transparent" : "icon-fullscreen-transparent"}
                                clickHandler={this.toggleFullScreen} uniqueId={1756100709199}/>
                            <AppButton
                                buttonCls={"close-btn"}
                                buttonIconCls={"corp-close-icon"}
                                isNewIcon={true}
                                clickHandler={this.hideAnalyticsView} uniqueId={1756100723231}/>
                        </div>
                    </div>
                    <div className={"overlay-body"}>
                        <SkilltronUI.view.interactive.InteractiveActivityAnalyticsTabs
                            activityId={this.props.interactiveActivity.activityId} user={this.props.user}
                            moduleType={this.props.moduleType}
                            batchNames={this.props.batchNames}
                            totalUserCount={this.props.totalUserCount}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>;
        }
        return analyticsPopUp;
    },

    getEstimatedDurationAsMins: function () {
        var estimatedDuration = this.state.estimatedDuration > 0 ? this.state.estimatedDuration : this.getEstimatedDurationOfActivity();
        return estimatedDuration / 60;
    },

    getEstimatedDurationOfActivity: function () {
        return this.props.activity.getAssessedDuration() * 60;
    },

    getEstimatedDurationAsSecs: function (value) {
        return value * 60;
    },

    checkAndRenderActivitySettings: function () {
        var activitySettings = "";
        if (this.state.showSettings) {
            const estimatedDurationAsMins = this.state.activitySettings.estimatedDuration / 60;
            activitySettings = <div className={"activity-setting-overlay document-setting setting-overlay"}>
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
                        <div className={"control-heading"}>
                            {S.getLocaleText("documentActivityView.learnerAnalyticsView.durationofactivity")}</div>
                        <div className="input-with-units">
                            <input type="number" className="estimated-duration data-input-form"
                                   value={estimatedDurationAsMins} onChange={this.updateEstimatedDuration} min={1}/>
                            <div className="units-text">{S.getLocaleText("common.minutes")}</div>
                        </div>
                        <SkilltronUI.util.Checkbox
                            checkBoxLabel={S.getLocaleText("common.mandatory")}
                            onCheckboxChange={this.updateMandatoryState}
                            disabled={!this.props.canEditSettings}
                            checked={this.state.activitySettings.isMandatory}
                            cls={"setting-row mandatory-setting"}/>
                    </div>
                    <div className={"button-container"}>
                        <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                                   clickHandler={this.hideSettings} uniqueId={1756100755552}/>
                        <AppButton buttonCls={"close-icon"} buttonLabel={"common.saveButton"}
                                   disabled={!this.props.canEditSettings || isNaN(estimatedDurationAsMins) || estimatedDurationAsMins === 0}
                                   clickHandler={this.saveActivitySettings} uniqueId={1756100775172}/>
                    </div>
                </div>
            </div>;
        }
        return activitySettings;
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
                    <SkilltronUI.util.CorporateUserConfirmationAlert onSubmit={this.deleteCurrentLanguageActivity}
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

    deleteCurrentLanguageActivity: function () {
        var me = this;
        this.setState({
            showDeleteConfirmation: true
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivityDelete", me);
        });
    },

    updateEstimatedDuration: function (e) {
        if (e.target.value < 0) return;
        const activitySettings = {...this.state.activitySettings};
        activitySettings.estimatedDuration = parseInt(e.target.value) * 60;
        this.setState({
            activitySettings
        });
    },

    saveActivitySettings: function () {
        const me = this;
        const activitySettings= this.state.activitySettings;
        var activityDataToUpdate = Utils.extend({}, this.props.activity);
        activityDataToUpdate.isMandatory = activitySettings.isMandatory;
        var settingObject = {
            activityId: this.props.activity.activityId,
            isMandatory: activitySettings.isMandatory,
            estimatedDuration: activitySettings.estimatedDuration
        };
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("videoActivityView.flowPlayerViewer.updateSettingsInProgress")});
        var saveActivitySettingsRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivitySettings"),
            parameterString: JSON.stringify(settingObject),
            callback: function () {
                Skilltron.app.AppHelper.fire("corporateflow:onSelectedActivityUpdate", activityDataToUpdate);
                me.setState({
                    ...activitySettings
                },() => {
                    me.props.onDone(me.state.estimatedDuration, me.state.isMandatory);
                    setTimeout(() => {
                        me.hideSettings();
                        Skilltron.app.AppHelper.hideLoadingMask();
                    }, 2000);
                });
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
                        activitySettings: {
                            estimatedDuration: activity.estimatedDuration,
                            isMandatory: activity.isMandatory
                        }
                    })
                    showMandatoryActivityPopup();
                }
            }
        });
    },

    hideAnalyticsView: function () {
        this.setState({
            viewState: 1
        });
    },

    setAsStartingPoint: function () {
        this.props.onStartPointSelection(this.props.interactiveActivity.convertedPagesInfo[this.state.playableFileIndex]);
    },

    closeActivity: function () {
        document.getElementById("scromFrame").contentWindow.postMessage(JSON.stringify({type: "disprz_finish"}), '*');
    },

    onDone: function () {
        if ((this.props.interactiveActivity.isScrom || this.props.interactiveActivity.isAnimatedPpt) && this.props.isLearner) {
            if (this.props.interactiveActivity.isScrom) {
                Skilltron.app.AppHelper.showLoadingMask({
                    text: S.getLocaleText("common.processInProgress")
                });
                this.postMessageAndGetLatestStatus();
            } else {
                if (this.state.usageAnalyticsModel.isUsageComplete()) {
                    Skilltron.app.AppHelper.showLoadingMask({
                        text: S.getLocaleText("common.processInProgress")
                    });
                }
                this.checkAndCloseActivity();
            }
        } else {
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.saveInProgress")});
            me.props.onDone(me.state.estimatedDuration, me.state.isMandatory);
            setTimeout(function () {
                Skilltron.app.AppHelper.hideLoadingMask();
            }, 2000);
        }
    },
  
    onPauseTrackingInterActive: function(visibilityChangeName) {
        if(visibilityChangeName != 'inactive'){
            this.handleRedirectOnVisibilityChange();
        }
    },

    onResumeTracking: function () {
        this.clearTimer();
    },

    handleMarkAsComplete: function () {
        let totalTimeSpent = this.handleTimeTrackingOnSubmit(); 
        const shouldShowEarlyCompletionWarning = checkActivityEarlyCompletion(this.state.estimatedDuration, this.props.interactiveActivity?.cumulativeTimeSpent, totalTimeSpent); 
        if (this.props.isLearner && shouldShowEarlyCompletionWarning) {
            this.setState({showEarlyCompletionWarning: true});
        } else {
            this.setState({isMarkAsCompleted: true}, () => this.onDone());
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

    postMessageAndGetLatestStatus: function () {
        this.fetchingLatestState = true;
        document.getElementById("scromFrame").contentWindow.postMessage(JSON.stringify({type: "disprz_commit"}), '*');
    },

    trimFilePaths: function (filePaths) {
        var checkAllMatches = function (endIndex) {
            var allMatches = true, stringToCheck = filePaths[0].substring(0, endIndex);
            for (var i = 0; i < filePaths.length; i++) {
                if (filePaths[i].indexOf(stringToCheck) !== 0) {
                    allMatches = false;
                    break;
                }
            }
            return allMatches;
        };
        var lastSlashIndex = filePaths[0].lastIndexOf("/"), commonLastIndex = lastSlashIndex;
        while (checkAllMatches(lastSlashIndex) !== true) {
            lastSlashIndex = filePaths[0].lastIndexOf("/", lastSlashIndex - 1);
            commonLastIndex = lastSlashIndex;
            if (lastSlashIndex <= 0) {
                break;
            }
        }
        var trimmedUrls = filePaths.map(function (playableFile) {
            return playableFile.substring(commonLastIndex + 1).split("?")[0]; // + 1 to exclude the "/" at commonLastIndex // removeing query string.
        }, this);
        return trimmedUrls;
    },

    changePlayableFile: function (playableFile, data, itemIndex) {
        if (this.state.playableFileIndex !== itemIndex) {
            this.setState({
                playableFileIndex: itemIndex
            });
        }
    },

    updateCurrentUsageAnalytics: function (onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;
                                                     
        // Trigger the callback with usage analytics data
        var usageAnalyticsModel = this.state.usageAnalyticsModel;

        var totalTimeSpent = this.handleTimeTrackingOnSubmit();

        onUpdate({
            metaData: JSON.stringify(usageAnalyticsModel.getCurrentUsageAnalytics()),
            markComplete: !this.props.interactiveActivity.isComplete && usageAnalyticsModel.isUsageComplete() && this.state.isMarkAsCompleted,
            isXAPI: this.props.interactiveActivity.isXAPI,
            lrsConfig: this.props.interactiveActivity.lrsConfig,
            actualTimeSpent: totalTimeSpent
        });
    },

    updateMandatoryState: function (isChecked) {
        const activitySettings = {...this.state.activitySettings};
        activitySettings.isMandatory = !isChecked ;
        this.setState({
            activitySettings
        });
    },

    toggleReuploadConfirmation() {
        if(this.props.isReopened && this.props.activity.isConsumed){
            this.setState({
                showReuploadConfirmation: !this.state.showReuploadConfirmation
            })
        }
        else{
            this.props.onReUpload();
        }
    },

    onClosePopup(){
        this.setState({
            reUploadStatus:true
        })
    },

    getActivitySettings(){
        return {
            estimatedDuration: this.state.estimatedDuration,
            isMandatory: this.state.isMandatory
        }
    }
});
