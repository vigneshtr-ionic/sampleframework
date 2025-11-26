Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.live");

SkilltronUI.view.live.DisprzLiveV2 = React.createClass({
    mixins:[SkilltronUI.mixin.LiveModuleActiveMixin,SkilltronUI.mixin.LiveModuleValidationMixin],
    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        mode: React.PropTypes.string,
        moduleId: React.PropTypes.number
    },
    getInitialState: function () {
        return {
            sessionId: null, //unique meeting session id generated for curr user
            skillId:null,
            /**
             * Processing covers 3 stages
             * 1. Generating the sessionId for the user
             * 2. Invoking the electron app
             * 3. Checking if app was launched
             * 4. Triggering auto download of exe and displaying session id
             */
            isProcessing: true,
            isAppLaunched: false,
            isJoinedInBrowser: false,
            isExternalCompnentLoaded: false,
            sessionConfig: {},
            unloadMicroApp: function () {
            }
        };
    },

    componentDidMount: function () {
        document.body.classList.add('live-v2');
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_JOINED_CLASS, true);
        //generate sessionId
        var me = this;
        this.getModuleMetaData(function (moduleMetaData) {
            var moduleInfo = new Skilltron.model.skill.DisprzLiveV2ModuleInfo(JSON.parse(moduleMetaData));
            me.setState({
                skillId:moduleInfo.skillId
            },function () {
                me.getSurveyDetail(moduleInfo.moduleMeta.surveyId, function (surveyData) {
                    me.startLiveModule(moduleInfo,function () {
                        me.getJoinUrl(function (data) {
                            var urls = JSON.parse(data);
                            var user = me.props.user;
                            user.isInstructor = me.props.isInstructor;
                            me.setState({
                                sessionConfig: {
                                    surveyId: moduleInfo.moduleMeta.surveyId,
                                    isSurveyAnswered:moduleInfo.isSurveyAnswered,
                                    guestUrl: moduleInfo.moduleMeta.guestUrl,
                                    surveyUrl:surveyData && surveyData.previewUrl,
                                    token: me.isLiveMode() ? urls.presentUrl : urls.prepareUrl
                                }
                            }, function () {
                                me.joinFromWeb();
                            });
                        })
                    })
                })
            })
        })
        this.initializeTimer();
    },

    componentWillUnmount: function () {
        document.body.classList.remove('live-v2');
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_JOINED_CLASS);
        if (this.updateAnalyticsTimer) {
            this.updateAnalyticsTimer.kill();
        }
        this.state.unloadMicroApp();
    },

    render: function () {
        var logoConfig = LogoLoader.getLogoConfig();
        if (this.state.isJoinedInBrowser) {
            return (
                <div className={"disprz-live-view"} ref={"liveEngagement"}>
                    {
                        !this.state.isExternalCompnentLoaded
                            ? (
                                <div className={"loading-container"}>
                                    <div className={"spinner"}></div>
                                    <span>{S.getLocaleText("common.loading")}</span>
                                </div>
                            )
                            : (null)
                    }
                </div>
            )
        }
        return (
            <div className={"disprz-live-view"}>
                <SkilltronUI.util.BackNavigationControl ref={"backNavigationRef"} onBack={this.closeModule}/>
                <div className={"disprz-live-container"}>
                    <div className={"title"}>{S.getLocaleText("liveV2View.title")}</div>
                    {
                        //Todo: Once we completed the electron app process the below text should move to resource files
                        !this.state.isProcessing
                            ? (
                                <div className={"app-launch-container"}>
                                    {
                                        this.state.isAppLaunched
                                            ? (null)
                                            : (<span className={"autodownload-message"}>Your app download will start any second.</span>)
                                    }
                                    <div className={"session-id-container"}>
                                        <span>Use the below Session ID for joining the meeting:</span>
                                        <div className={"session-id-display"}>
                                            <input id={"meeting-session-id"} type={"text"} readOnly={true}
                                                   value={this.state.sessionId}/>
                                            <AppButton clickHandler={this.copySessionId} buttonIconCls="corp-icon-clone"/>
                                        </div>
                                    </div>
                                    <div className={"app-manual-dowload"}>
                                        <span>If you have already installed the app? <a className={"app-launch-link"}
                                                                                        href={this.getLaunchLink()}>{S.getLocaleText("skillDetailedView.listing.liveModuleOperations.launchLiveModule")}</a></span>
                                        <span>Don't have desktop app? <a className={"app-download-link"}
                                                                         href={this.getDownloadLink()}>Download it now</a></span>
                                    </div>
                                    <div className={"join-from-browser"}>
                                        Having trouble opening the desktop app?
                                        <span onClick={this.joinFromWeb}>Join from your browser</span>
                                    </div>
                                </div>
                            )
                            : (
                                <div className={"loading-container"}>
                                    <div className={"spinner"}></div>
                                    <span>{S.getLocaleText("liveV2View.fetchingMessage")}</span>
                                </div>
                            )
                    }
                </div>
                <img className={"disprz-logo"} src={logoConfig.toplogo}/>
            </div>
        );
    },
    isLiveMode:function () {
       return (this.props.mode === SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE)
    },

    getJoinUrl: function (callback) {
        var apiUrl = "";
        if (this.props.mode === SkilltronUI.view.live.DisprzLiveV2.Modes.TEST) {
            apiUrl = "api/module/getLiveSessionTestUrl?moduleId={0}".format(this.props.moduleId);
        }
        else if(this.props.mode === SkilltronUI.view.live.DisprzLiveV2.Modes.PREPARE){
            apiUrl = "api/module/getLiveSessionPrepareUrl?moduleId={0}".format(this.props.moduleId);
        }
        else if(this.props.mode === SkilltronUI.view.live.DisprzLiveV2.Modes.REPLAY){
            apiUrl = "api/module/getLiveSessionReplayUrl?moduleId={0}".format(this.props.moduleId);
        }
        else{
            apiUrl = "api/module/getLiveSessionUrl?moduleId={0}".format(this.props.moduleId);
        }

        var getLiveUrlRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                callback && callback(data);
            }
        });
        getLiveUrlRequest.submitRequest();
    },
    startLiveModule: function (moduleInfo,callback) {
        if (this.isLiveMode() && this.props.isInstructor) {
            if(moduleInfo.isDraft()){
                if (this.isStartingPastSession(moduleInfo.getScheduledDate())) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("liveModuleCreation.alertMessage").format(S.getLocaleText("skillDetailedView.moduletypes.live")),
                        okButtonClickHandler:this.closeModule
                    });
                }
                else if (this.isStartingFutureSession(moduleInfo.getScheduledDate())) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("liveModuleCreation.alertMessageFuture").format(S.getLocaleText("skillDetailedView.moduletypes.live")),
                        okButtonClickHandler:this.closeModule
                    });
                }
                else{
                    this.proceedToStartModule("api/module/startLiveModule/{0}".format(this.props.moduleId), callback)
                }
            }
            else{
                if (this.isSessionContinueWithinAllowedDelay(moduleInfo.getScheduledDate(),moduleInfo.getSessionDuration(),moduleInfo.getLiveSessionEndTime())) {
                    this.proceedToStartModule("api/module/continueLiveModule/{0}".format(this.props.moduleId), callback)
                }
                else{
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("liveModuleCreation.alertMessage").format(S.getLocaleText("skillDetailedView.moduletypes.live")),
                        okButtonClickHandler:this.closeModule
                    });
                }
            }
        }
        else {
            callback && callback();
        }
    },
    proceedToStartModule:function (apiUrl, callback) {
        var startLiveModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                callback && callback(data);
            }
        });
        startLiveModuleOperation.submitRequest();
    },
    getModuleMetaData: function (callback) {
        var me = this;
        var getModuleMetaRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getDisprzLiveV2BasicModuleInfo?moduleId={0}&forTrainer={1}"
                .format(this.props.moduleId, (this.props.isInstructor || false))),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            suppressEvents: true,
            callback: function (data) {
                callback && callback(data);
            }
        });
        getModuleMetaRequest.submitRequest({
            errorHandler: ()=> {
                Skilltron.app.AppHelper.navigateToUrl("/landingpage/{0}".format(this.props.moduleId));
            }
        });
    },
    getSurveyDetail: function (surveyId, callback) {
        if (!this.props.isInstructor &&  surveyId) {
            var getSurveyUrl = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLearnerySurveyTemplate/{0}/{1}".format(this.props.moduleId, surveyId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var surveys = JSON.parse(data);
                    callback && callback(surveys[0]);
                }
            });
            getSurveyUrl.submitRequest();
        }
        else {
            callback && callback();
        }
    },
    redirectUserToStartPage:function(){
        if(this.props.user.isGuest()){
            Skilltron.app.AppHelper.fire("corporateflow:guestuserLoggedout");
        }
        else{
            var redirectToUrl = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH);
            if (!redirectToUrl) {
                redirectToUrl = this.props.user.getStartPageForUser(this.props.userContext);
            } else {
                sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH);
            }
            Skilltron.app.AppHelper.navigateToUrl(redirectToUrl);
        }
    },
    closeModule:function () {
        if(Skilltron.model.User.isTeacher(this.props.userContext)){
            Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.state.skillId, this.props.moduleId));
        }
        else {
            this.redirectUserToStartPage();
        }
    },
    joinFromWeb: function () {
        var me = this;
        this.setState({
            isJoinedInBrowser: true
        }, function () {
            Skilltron.app.AppImportHelper
                .importApp("disprz-live-engagement")
                .then(function (lib) {
                    var props = me.state.sessionConfig;
                    props.language = Skilltron.app.AppHelper.retrieveUserLanguage(),
                    props.onCloseSession = function () {
                        me.closeModule();

                    }
                    //micro app default method is CreateApp which accepts
                    //node and props as parameters
                    var unloadMicroApp = lib.default(me.refs.liveEngagement, props);
                    me.setState({
                        isExternalCompnentLoaded: true,
                        unloadMicroApp: unloadMicroApp
                    })
                })
                .catch(function (err) {
                    console.error(err);
                    throw 'Error while rendering micro app';
                });
        });
    }
});
SkilltronUI.view.live.DisprzLiveV2.Modes={
    TEST:"test",
    PREPARE:"prepare",
    LIVE:"live",
    REPLAY:"replay"
}
