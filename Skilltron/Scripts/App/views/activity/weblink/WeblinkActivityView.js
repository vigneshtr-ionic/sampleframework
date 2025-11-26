Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.weblink");

import DisprzBanner from '../../../components/disprz-components/Banner/DisprzBanner';
import EarlyCompletionWarningPopup from '../../../components/EarlyCompletionWarningPopup';
import FloatingMessageBox from '../../../components/FloatingMessageBox';
import MarkAsCompletePopup from '../../../components/MarkAsCompletePopup';
import { checkActivityEarlyCompletion } from '../../../helpers/CheckActivityEarlyCompletion';

SkilltronUI.view.weblink.WeblinkActivityView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin, SkilltronUI.mixin.InActiveActivityTrackerMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        isNew: React.PropTypes.bool,
        weblinkActivityId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool.isRequired,
        moduleId: React.PropTypes.number,
        onDone: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        activity: React.PropTypes.object,
        forceActivityTracking: React.PropTypes.bool,
        isPersonalized: React.PropTypes.bool,
        isHostedModule:React.PropTypes.bool,
        estimatedDuration: React.PropTypes.number,
        onDoneValidator: React.PropTypes.func,
        durationManipulatorRenderer: React.PropTypes.func,
        moduleType: React.PropTypes.number,
        showMandatoryActivityPopup: React.PropTypes.func 
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDone: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            isHostedModule:false,
            forceActivityTracking: true,
            estimatedDuration: 0,
            onDoneValidator: Utils.emptyFn,
            durationManipulatorRenderer: Utils.emptyFn,
            moduleType: null,
            showMandatoryActivityPopup: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var hideURL = false;
        if (this.props.activity.metaInformation) {
            var metaObject = JSON.parse(this.props.activity.metaInformation);
            hideURL = metaObject.hideURL;
        }
        const estimatedDuration = this.props.activity.getAssessedDuration() * 60;
        return {
            viewState: 1, // 1- Create new weblinkactivity 2- Preview mode 3- Preview after saved 4- For Learner (Not used now) 5- Validating URL 6- Analytics View
            webLinkValue: "",
            urlToLoad: "",
            pageTitle: "",
            hideURL: hideURL,
            iosUrl: "",
            updatedUrl:"",
            androidUrl: "",
            showPreview: false,
            viewAnalytics: false,
            isMandatory: true,
            isSettingsDisplayed: false,
            isPublished: false,
            isPersonalized: this.props.isPersonalized || false, // ONLY FOR EDU FLOW
            showSettings: false,
            showDeleteConfirmation: false,
            estimatedDuration: (estimatedDuration || 10 * 60 ), // for new activity default duration is 10 mins
            activitySettings: {},
            isMarkedAsComplete: false,
            cumulativeTimeSpent: 0.0, //early spent time
            inactivityTimer: null,
            showEarlyCompletionWarning: false,
            showMarkAsCompletePopup: true,
            isClickedNewTabOpen: false,
        }
    },

    getWeblinkMetaInformation: function () {
        return {
            url: this.state.webLinkValue,
            title: this.state.pageTitle,
            hideURL: this.state.hideURL,
            iosUrl: this.state.iosUrl,
            androidUrl: this.state.androidUrl
        };
    },

    componentDidMount: function () {
        // Event to handle close button in Creation
        this._isMounted = true;
        Skilltron.app.AppHelper.bind("corporateflow:activitySettingClicked", this.openSettings);
        if (this.props.isNew) {
            return;
        }
        this.setState({
            viewState: 5
        });
        if (this.state.showPreview) {
            var previewFrame = this.refs.previewFrame;
            previewFrame.addEventListener("error", function () {
                alert("error");
            });
        }
        var me = this;
        var getweblinkActivityDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getActivityById/{0}/{1}/{2}?&moduleId={3}&isHostedModule={4}"
                .format(this.props.weblinkActivityId,
                 this.props.forceActivityTracking,
                  this.props.isLearner,
                   this.props.moduleId,
                   this.props.isHostedModule)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                if (me._isMounted) {
                    var activityData = JSON.parse(data);
                    var metaInformation = JSON.parse(activityData.metaInformation);
                    if (me.props.isLearner || me.props.forceActivityTracking) {
                        if (activityData.analyticsId) {
                            Skilltron.app.AppHelper.fire("corporateflow:activityDetailFetched", true);
                            Skilltron.app.AppHelper.fire("appflow:analyticsIdReceived", activityData.analyticsId);
                        }
                        me.setState({cumulativeTimeSpent: activityData?.cumulativeTimeSpent})
                    }

                    if (metaInformation.url) {
                        me.setState({
                            webLinkValue: metaInformation.url,
                            urlToLoad: me.replaceUrlParameters(metaInformation.url),
                            pageTitle: metaInformation.title,
                            isMandatory: activityData.isMandatory,
                            hideURL: metaInformation.hideURL,
                            iosUrl: metaInformation.iosUrl,
                            androidUrl: metaInformation.androidUrl,
                            isPublished: activityData.isPublished,
                            isPersonalized: activityData.isPersonalized,
                            updatedUrl : metaInformation.url,

                        }, function () {
                            me.validateCrossOrgin(me.replaceUrlParameters(metaInformation.url), me.loadExisting);
                        });
                    }

                }

            }
        });
        getweblinkActivityDetails.submitRequest();

        Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    },

    componentWillUnmount: function () {
        this._isMounted = false;
        Skilltron.app.AppHelper.unbind("corporateflow:activitySettingClicked", this.openSettings);
        Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
        this.cleanupActivityTimeTracker();
    },
    render: function () {
        var appButton = "", newTabButton = "";
        var isTeacherWithoutPermission = this.props.user.canEditActivity({isPersonalized: this.state.isPersonalized}, this.props?.moduleType);
        var isDisabledMarkAsComplete = this.props.isLearner && (this.state.showPreview ? this.props.activity.isCompleted : this.props.activity.isCompleted || !this.state.isClickedNewTabOpen);
       if ((Heuristix.support.os.android && this.state.androidUrl) || (Heuristix.support.os.ios && this.state.iosUrl)) {
            var appUrl = Heuristix.support.os.android ? this.state.androidUrl : this.state.iosUrl;
            appButton = <AppButton buttonLabel={S.getLocaleText("weblinkActivityView.openInAppButtonLabel")}
                                   buttonIconCls="icon-publish" key="11" buttonCls="open-app"
                                   buttonData={appUrl} clickHandler={this.openLinkInApp}/>;
        }
        if (!Heuristix.support.os.iosApp) {
            newTabButton =
                <AppButton buttonLabel={S.getLocaleText("weblinkActivityView.openNewTab")} buttonIconCls="icon-publish"
                           key="12"
                           buttonData={this.state.urlToLoad}
                           disabled={this.state.hideURL && (this.props.isLearner || !isTeacherWithoutPermission)}
                           clickHandler={this.openLinkInNewTab}/>;
        }
        var userInputSection = (
            <div className="col-xs-12 col-md-6 col-md-offset-3 weblink-input-section">
                <SkilltronUI.util.RequiredField ctrCls="weblink-value"
                                                labelItem={S.getLocaleText("weblinkActivityView.weblinkLabel")}>
                    <input type="text" placeholder={S.getLocaleText("weblinkActivityView.weblinkPlaceholder")}
                           onChange={this.requestChange("webLinkValue")}
                           value={this.state.webLinkValue}/>
                </SkilltronUI.util.RequiredField>
                <AppButton buttonCls="weblink-load" disabled={!this.isValidUrl()} buttonIconCls="icon-join"
                           buttonLabel="common.go" clickHandler={this.loadUrl}/>
            </div>);
        var webLinkButtons = [], i = 0;
        var doneBtnText = S.getLocaleText("skillDetailedView.creation.markAsCompleteLabel");
        if (!this.props.isLearner) {
            doneBtnText = S.getLocaleText("common.saveButton");
        }
        if (this.state.viewState === 2) {
            webLinkButtons.push(
                <AppButton buttonLabel="common.saveButton" disabled = {this.toDisableSave()} buttonCls="action" buttonIconCls="icon-okay"
                           clickHandler={this.saveWeblink} key={++i}/>);
        } else if (this.state.viewState === 3 || this.state.viewState === 6) {
            if (this.props.isLearner) {
                userInputSection = "";
            }
            else {
                var urlpath = (this.state.hideURL && (this.props.isLearner || !isTeacherWithoutPermission)) ? "" : "({0})".format(this.state.urlToLoad);
                userInputSection = (
                    <div className="weblink-input-section">
                        <div
                            className="url-title">{this.isTGAGameActivity() ? this.props.activity.name : this.state.pageTitle}</div>
                        <div className="url-label">{urlpath}</div>
                    </div>);
            }

            if (!this.props.isLearner && isTeacherWithoutPermission) {
                webLinkButtons.push(
                    <AppButton buttonLabel="common.change" buttonCls="secondary-button weblink-change-button"
                               buttonIconCls="icon-edit" clickHandler={this.resetWeblink} key={++i}/>);

                if (this.props.user.isMultiContentLanguageEnabled()) {
                    webLinkButtons.push(<AppButton key={++i} buttonLabel="common.delete"
                                                   buttonIconCls="icon-reupload"
                                                   buttonCls="reupload-activity-button hidden-xs hidden-sm hidden-md secondary-button"
                                                   clickHandler={this.showDeleteConfirmation}/>)
                }

            }
            var analyticsBtn;
            if (this.isTGAGameActivity() && !this.props.isLearner) {
                analyticsBtn = <AppButton buttonLabel={this.state.viewAnalytics ? 'Back To Activity' : 'Analytics'}
                                          buttonIconCls="icon-analytics" key="13"
                                          clickHandler={this.toggleGameAnalyticsView}/>;
            }

            if (this.state.showPreview) {
                webLinkButtons.push(newTabButton);
                webLinkButtons.push(appButton);
                webLinkButtons.push(analyticsBtn);
            }

            if (!this.state.isSettingsDisplayed) {
                webLinkButtons.push(
                    <AppButton buttonLabel={doneBtnText} buttonCls="action" buttonIconCls="icon-okay"
                               disabled={isDisabledMarkAsComplete}
                               clickHandler={this.props.isLearner ? this.handleMarkAsComplete :this.onDone} key={++i}/>);
            }
        } else if (this.state.viewState === 4) {
            webLinkButtons.push(
                <AppButton buttonLabel={doneBtnText} buttonCls="action" buttonIconCls="icon-okay"
                           disabled={isDisabledMarkAsComplete}
                           clickHandler={this.props.isLearner ? this.handleMarkAsComplete :this.onDone} key={++i}/>);
        }
        var buttonCtr = "";
        if (webLinkButtons.length > 0) {
            buttonCtr = (
                <div className={`text-center buttons-ctr ${this.props.isLearner ? 'ctr-left' : ''}`}>
                    {this.props.isLearner && <div className='mandatory-msg'>
                         { this.renderBanner() }
                    </div>
                    }
                    {webLinkButtons}
                </div>);
        }

        const isPrivacyControlEnabled = this.props.user.isPrivacyControlEnabled();
        const piiMessageDetails = Skilltron.app.AppHelper.getPIIFloatingMessageDetails();
        const piiAlert = isPrivacyControlEnabled && !this.state.showPreview && (this.state.viewState === 1)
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
                <AppIcon ctrCls="content-icon" iconCls="icon-weblink"/>
                {S.getLocaleText("weblinkActivityView.previewPlaceholder")}
            </div>);
        if (this.state.viewState === 5) {
            previewFrameContent = (
                <div className="text-center center-message">
                    <div className="loading-spinner"/>
                    {S.getLocaleText("weblinkActivityView.loadWeblinkInProgress")}
                </div>);
            userInputSection = "";
        }
        if (this.state.showPreview) {
            previewFrameContent = <div className="preview-content">
                <iframe ref="previewFrame" src={this.state.urlToLoad} className="weblink-preview"/>
            </div>;
        } else if (this.state.viewState === 2 || this.state.viewState === 3) {
            previewFrameContent = (
                <div className="weblink-warning text-center center-message">
                    <div className="text-bold">{S.getLocaleText("weblinkActivityView.restrictedWeblink")}</div>
                    <SkilltronUI.util.SlickImage ctrCls="weblink-warning-image" imageUrl={"Images/Rocket.svg"}/>
                    <div className="text-center buttons-ctr">
                        {newTabButton}
                        {appButton}
                    </div>
                </div>);
        }

        if (this.state.viewState === 6) {
            previewFrameContent = this.renderAnalytics();
        }
        var ctrCls = "col-xs-12 data-input-form weblink-container document-activity-viewer " +
            (this.props.ctrCls || "v-span-viewport-below-top-bar");

        var weblinkSettingsPanel = "";
        if (this.state.isSettingsDisplayed) {
            weblinkSettingsPanel =
                <SkilltronUI.view.weblink.WeblinkSettings weblinkMetaInformation={this.getWeblinkMetaInformation()}
                                                          isMandatory={this.state.isMandatory}
                                                          weblinkActivityId={this.props.weblinkActivityId}
                                                          onCloseSettings={this.closeSettings}/>;
        }

        return (
            <div className={ctrCls}>
                {userInputSection}
                <div
                    className={"section weblink-preview-section {0}".format(this.props.isLearner ? "learner-preview-section" : "")}>
                    {previewFrameContent}
                    {weblinkSettingsPanel}
                </div>
                {piiAlert}
                {buttonCtr}
                {this.checkAndRenderActivitySettings()}
                {this.checkAndRenderDeleteConfirmation()}
                {this.state.showEarlyCompletionWarning && this.checkAndRenderEarlyCompletionWarning()}
                {this.state.showMarkAsCompletePopup 
                  && this.props.isLearner 
                  && !this.props.activity.isCompleted && !this.props.activity?.isInProgress && <MarkAsCompletePopup onAcknowledge={this.acknowledgeMarkAsCompletePopup}
              />}
            </div>);
    },

    onDoneWithValidator: function (e) {
        if (this.props.onDoneValidator()) {
            this.onDone(e);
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
            showSettings: false
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:onActivitySettingClose", this);
        });
    },

    renderAnalytics: function () {
        var analyticsComponent = (
            <div className={"game-analytics-popup-ctr {0}".format(this.state.viewAnalytics ? 'show' : '')}>
                {
                    !this.state.viewAnalytics ? null
                        : <SkilltronUI.view.weblink.GameAnalyticsTabs onClose={this.toggleGameAnalyticsView}
                                                                      activity={this.props.activity}/>
                }
            </div>);
        return analyticsComponent;
    },

    toggleGameAnalyticsView: function () {
        this.setState({
            viewAnalytics: !this.state.viewAnalytics,
            viewState: this.state.viewAnalytics ? 3 : 6
        });
    },

    closeSettings: function (updatedWeblinkMetaInformation, newMandatoryState) {
        this.setState({
            hideURL: updatedWeblinkMetaInformation.hideURL,
            iosUrl: updatedWeblinkMetaInformation.iosUrl,
            androidUrl: updatedWeblinkMetaInformation.androidUrl,
            isMandatory: newMandatoryState,
            isSettingsDisplayed: false
        });
    },

    isTGAGameActivity: function () {
        return this.state.webLinkValue.indexOf('thetrainingarcade') !== -1;
    },

    loadUrl: function () {
        if (this.state.webLinkValue != "") {
            this.setState({
                viewState: 5,
                updatedUrl:this.state.webLinkValue
            }, function () {
                this.validateCrossOrgin(this.formatURL(this.state.webLinkValue), this.loadPreview);
            });
        } else {
            Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("weblinkActivityView.loadUrlAlert")});
        }
    },

    loadPreview: function () {
        this.setState({
            viewState: 2
        });
    },

    loadExisting: function () {
        this.setState({
            viewState: 3
        });
    },

    resetWeblink: function () {
        this.setState({
            viewState: 2
        });
    },

    onCancel: function () {
        this.setState({
            viewState: 2,
            webLinkValue: "",
            urlToLoad: "",
            pageTitle: "",
            showPreview: false
        });
    },

    openLinkInNewTab: function (e, linkToOpen) {
            this.setupActivityTimeTracker();
            this._ignoreVisibilityChange = true;
            this.setState({isClickedNewTabOpen: true});
            var win = window.open(linkToOpen, "_blank");
            win.focus();
    },

    openLinkInApp: function (e, linkToOpenApp) {
        window.open(linkToOpenApp);
    },

    validateMixedContent: function (url) {
        var pattern = /^((https):\/\/)/;
        return pattern.test(url);
    },

    saveWeblink: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("weblinkActivityView.saveInProgress")});

        var me = this;
        var activityDataToSave = new Skilltron.model.Activity({
            activityId: me.props.weblinkActivityId,
            activityType : Skilltron.model.Activity.ActivityTypes.WEBLINK,
            metaInformation: JSON.stringify(this.getWeblinkMetaInformation()),
            volume: 1,
            isValid: true,
            isMandatory: me.props.activity.isMandatory
        });
        var updateActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(activityDataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var updateResult = JSON.parse(data);
                me.setState({
                    viewState: 3
                }, function () {
                    me.onDone();
                });
            }
        });
        updateActivityOperation.submitRequest();
    },

    replaceUrlParameters: function (url) {
        var urlToReturn = url;
        if (this.props.isLearner) {
            urlToReturn = urlToReturn.replace(/{firstName}/, encodeURIComponent(this.props.user.firstName)).replace(/{lastName}/, encodeURIComponent(this.props.user.lastName)).replace(/{userEmail}/, encodeURIComponent(this.props.user.email))
                .replace(/{employeeId}/, encodeURIComponent(this.props.user.userName));
        }
        return urlToReturn.replace(/{dbPointer}/, encodeURIComponent(this.props.user.dbPointer)).replace(/{userId}/, encodeURIComponent(this.props.user.userId)).replace(/{userName}/, encodeURIComponent(this.props.user.userName));
    },

    validateCrossOrgin: function (url, callback) {
        var me = this;
        var parameter = {
            metaInformation: url
        };
        var validationRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/checkHeadersOfUrl"),
            parameterString: JSON.stringify(parameter),
            callback: function (data) {
                var parsedData = JSON.parse(JSON.parse(data));
                var showPreview = !(!me.validateMixedContent(url) && me.validateMixedContent(window.location.href)) && parsedData.xframeHeader === null && parsedData.cspHeader === null;
                var hideURL = me.state.hideURL;
                me.setState({
                    urlToLoad: url,
                    webLinkValue: url,
                    showPreview: showPreview,
                    pageTitle: parsedData.titleValue,
                    hideURL: showPreview && hideURL
                }, callback);
                if(showPreview && me.props.activity?.isInProgress){
                    me.setupActivityTimeTracker();
                }
            }
        });
        validationRequest.submitRequest({
            scope: this,
            offlineNotAvailableHandler: function () {
                this.setState({
                    urlToLoad: url,
                    webLinkValue: url,
                    showPreview: false,
                    hideURL: true,
                    pageTitle: "This Weblink cannot be opened now, as you seem to be offline at the moment!"
                }, callback);
            },
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var messageCode = response.messageCode;
                var errorMessage = "";
                if (messageCode === "WEBLINK_DOMAIN_NOT_WHITELISTED") {
                    errorMessage = "The weblink is not in the list of allowed white-listed domains";
                }
                else if (messageCode === "HTTP_AND_HTTPS_URLS_ALLOWED") {
                    errorMessage = "Only http and https urls allowed";
                }
                else {
                    errorMessage = response.message;
                }
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                this.setState({
                    viewState: 1
                });
            }
        });
    },

    formatURL: function (urlInput) {
        var pattern = /^((http|https|ftp):\/\/)/;
        var url = urlInput;
        if (!pattern.test(url)) {
            url = "http://" + url;
        }
        return url;
    },

    isValidUrl: function () {
        return this.state.webLinkValue && this.isUrl(this.state.webLinkValue.toLowerCase());
    },
    toDisableSave:function(){
       return (!this.isValidUrl() || this.state.updatedUrl !== this.state.webLinkValue)
    },
    isUrl: function (url) {
        var regexp = /(ftp|http|https):\/\/(\w+:{0,1}\w*@)?(\S+)(:[0-9]+)?(\/|\/([\w#!:.?+=&%@!\-\/]))?/;
        return regexp.test(url);
    },

    updateCurrentUsageAnalytics: function (onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;
        var totalTimeSpent = this.handleTimeTrackingOnSubmit();
        onUpdate({
            metaData: "",
            markComplete: this.state.isMarkedAsComplete,
            actualTimeSpent: totalTimeSpent
        });
    },

    handleMarkAsComplete: function () {
            let totalTimeSpent = this.handleTimeTrackingOnSubmit();
            const shouldShowEarlyCompletionWarning = checkActivityEarlyCompletion(this.props.activity.estimatedDuration, this.state.cumulativeTimeSpent, totalTimeSpent); 
            
            if (this.props.isLearner && shouldShowEarlyCompletionWarning) {
            this.setState({showEarlyCompletionWarning: true});
            } else {
                this.setState({isMarkedAsComplete: true}, () => this.onDone());
            }
            
             this._ignoreVisibilityChange = false;
    },

    cancelEarlyCompletion: function() {
        this.setState({
            showEarlyCompletionWarning: false,  
        });
    },

    confirmEarlyCompletion: function() {
        this.setState({
            showEarlyCompletionWarning: false,
            isMarkedAsComplete: true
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

    renderBanner () {
        return (
            <DisprzBanner
                uniqueId={1748947763382}
                content={S.getLocaleText("DocumentViewer.mandatoryCompletionMessage")}
                ctrCls={"mandatoryDefaultBanner"}
            />
        );
    },

    acknowledgeMarkAsCompletePopup: function() {
        this.setState({
            showMarkAsCompletePopup: false
        });
        this.setupActivityTimeTracker();
    },
    
        
    onDone: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.saveInProgress")});
        var me = this;
        setTimeout(function () {
            Skilltron.app.AppHelper.hideLoadingMask();
            me.props.onDone({
                activityVolume: 1, // Interpreting volume as 1 for weblink
                metaInformation: JSON.stringify(me.getWeblinkMetaInformation()),
                estimatedDuration: me.props.estimatedDuration,
                isMandatory: me.state.isMandatory,
                isActivityValid: me.isWeblinkActivityValid()
            });
        }, 2000);
    },

    isWeblinkActivityValid: function () {
        return this.props.user.isK12Segment() || this.isValidUrl();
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

    getEstimatedDurationAsMins: function () {
        var estimatedDuration = this.state.estimatedDuration > 0 ? this.state.estimatedDuration : this.getEstimatedDurationOfActivity();
        return estimatedDuration / 60;
    },

    getEstimatedDurationOfActivity: function () {
        return this.props.activity.getAssessedDuration() * 60;
    },

    checkAndRenderActivitySettings: function () {
        var activitySettings = "";
        if (this.state.showSettings) {
            const estimatedDurationAsMins = this.state.activitySettings.estimatedDuration / 60;
            activitySettings = <div className={"activity-setting-overlay setting-overlay weblink-setting"}>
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
                            className={"control-heading"}>
                            {S.getLocaleText("documentActivityView.learnerAnalyticsView.durationofactivity")}</div>
                        <div className="input-with-units">
                            <input type="number" className="estimated-duration data-input-form"
                                   value={estimatedDurationAsMins} onChange={this.updateEstimatedDuration} min={1}/>
                            <div className="units-text">{S.getLocaleText("common.minutes")}</div>
                        </div>
                        <SkilltronUI.util.Checkbox
                            checkBoxLabel={S.getLocaleText("weblinkActivityView.settings.hideLinkForStudents")}
                            disabled={!this.state.showPreview}
                            onCheckboxChange={this.updateWeblinkVisibilityState}
                            checked={!this.state.showPreview ? this.state.showPreview : this.state.activitySettings.hideURL}
                            cls={"setting-row lock-settings"}/>
                        { !this.state.showPreview ? <div className="not-selectable-reason">{S.getLocaleText("weblinkActivityView.settings.restrictedPreview")}</div>: ""}
                        <SkilltronUI.util.Checkbox
                            checkBoxLabel={S.getLocaleText("common.mandatory")}
                            onCheckboxChange={this.updateMandatoryState}
                            checked={this.state.activitySettings.isMandatory}
                            cls={"setting-row mandatory-setting"}/>
                    </div>
                    <div className={"button-container"}>
                        <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                                   clickHandler={this.hideSettings}/>
                        <AppButton buttonCls={"close-icon"} buttonLabel={"common.saveButton"}
                                   disabled={isNaN(estimatedDurationAsMins) || estimatedDurationAsMins === 0}
                                   clickHandler={this.saveActivitySettings}/>
                    </div>
                </div>
            </div>;
        }
        return activitySettings;
    },

    updateMandatoryState: function (isChecked) {
        const activitySettings = {...this.state.activitySettings};
        activitySettings.isMandatory = !isChecked ;
        this.setState({
            activitySettings
        });
    },

    updateWeblinkVisibilityState: function (newVisibility) {
        const activitySettings = {...this.state.activitySettings};
        activitySettings.hideURL = !newVisibility ;
        this.setState({
            activitySettings
        });
    },

    updateEstimatedDuration: function (e) {
        const activitySettings = {...this.state.activitySettings};
        if (e.target.value < 0) return;
        activitySettings.estimatedDuration = parseInt(e.target.value) * 60;
        this.setState({
            activitySettings
        });
    },

    getEstimatedDurationAsSecs: function (value) {
        return value * 60;
    },

    saveActivitySettings: function () {
        const me = this;
        const activitySettings= this.state.activitySettings;
        var activityDataToUpdate = Utils.extend({}, this.props.activity);
        activityDataToUpdate.isMandatory = activitySettings.isMandatory;
        var settingObject = {
            activityId: this.props.activity.activityId,
            isDownloadable: this.state.isDownloadable,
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
                },()=>{
                    me.saveMetaInformation();
                    me.props.onDone({
                        activityVolume: 1, // Interpreting volume as 1 for weblink
                        metaInformation: JSON.stringify(me.getWeblinkMetaInformation()),
                        estimatedDuration: me.state.estimatedDuration,
                        isMandatory: me.state.isMandatory,
                        isActivityValid: me.isWeblinkActivityValid()
                    });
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

    saveMetaInformation: function () {
        var me = this;
        var activityDataToSave = new Skilltron.model.Activity({
            activityId: this.props.weblinkActivityId,
            activityType: Skilltron.model.Activity.ActivityTypes.WEBLINK,
            metaInformation: JSON.stringify(this.getLatestMeta()),
            volume: 1,
            isMandatory: me.props.activity.isMandatory
        });
        var webLinkSettingsUpdateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(activityDataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.hideSettings();
            }
        });
        webLinkSettingsUpdateOperation.submitRequest();
    },

    getLatestMeta: function () {
        var metaToSave = Utils.extend({}, this.getWeblinkMetaInformation());
        metaToSave.hideURL = this.state.showPreview && this.state.hideURL;
        return metaToSave;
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

    getActivitySettings(){
        return {
            estimatedDuration: this.state.estimatedDuration,
            hideURL: this.state.hideURL,
            isMandatory: this.state.isMandatory
        }
    }

});
