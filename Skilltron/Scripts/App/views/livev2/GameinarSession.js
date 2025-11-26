Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.live");
//This component is specifically to the gameinar widget joining experience as it will have info related to classroom and also minimal api calls considering normal
// gameinar joining session component
SkilltronUI.view.live.GameinarSession = React.createClass({
    mixins: [SkilltronUI.mixin.LiveModuleActiveMixin, SkilltronUI.mixin.LiveModuleValidationMixin],
    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        mode: React.PropTypes.string,
        batchId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        gameinarSessionId: React.PropTypes.string,
        moduleMetaData: React.PropTypes.any,
        externalAppUrl: React.PropTypes.string,
        gameinarToken: React.PropTypes.string,
        isInstructor: React.PropTypes.bool,
        isGuest: React.PropTypes.bool,
        onClose: React.PropTypes.any
    },
    getInitialState: function () {
        return {
            sessionId: null, //unique meeting session id generated for curr user
            skillId: null,
            isJoinedInBrowser: false,
            loadingState: SkilltronUI.view.live.GameinarSession.loadingStates.LOADING,
            moduleInfo: null,
            appLaunchLink: null,
            isExternalCompnentLoaded: false,
            displayTransientCopiedMessage:false,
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
        this.props.isGuest ? this.moduleCallback({moduleMeta: JSON.parse(this.props.moduleMetaData)}) : this.getModuleMetaData(function (moduleMetaData) {
            me.moduleCallback(JSON.parse(moduleMetaData))
        });

    },
    moduleCallback: function (moduleMetaData) {
        var moduleInfo = new Skilltron.model.skill.DisprzLiveV2ModuleInfo(moduleMetaData);
        var me = this;
        if (this.props.gameinarToken) {
            var user = this.props.user;
            user.isInstructor = false;
            this.setState({
                moduleInfo: moduleInfo,
                loadingState: SkilltronUI.view.live.GameinarSession.loadingStates.FETCHED,
                appLaunchLink: me.props.externalAppUrl ? decodeURIComponent(me.props.externalAppUrl) : "",
                sessionConfig: {
                    token: this.props.gameinarToken
                }
            },function (){
                me.joinFromWeb();
            });
        }
        else {
            this.getJoinUrl(function (data) {
                var gameinarInfo = JSON.parse(data);
                var user = me.props.user;
                user.isInstructor = me.props.isInstructor;
                me.setState({
                    skillId: gameinarInfo.skillId,
                    moduleInfo: moduleInfo,
                    loadingState: SkilltronUI.view.live.GameinarSession.loadingStates.FETCHED,
                    sessionConfig: {
                        token: me.isLiveMode() ? gameinarInfo.urlInfo.presentUrl : gameinarInfo.urlInfo.prepareUrl
                    }
                }, function () {
                    me.joinFromWeb();
                });
            })
            this.initializeTimer();
        }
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
                                    <div className={"spinner"}/>
                                    <span>{S.getLocaleText("common.loading")}</span>
                                </div>
                            )
                            : (null)
                    }
                </div>
            )
        }
        var toRender = "";
        if (this.state.loadingState === SkilltronUI.view.live.GameinarSession.loadingStates.LOADING) {
            toRender = (<div className={"loading-container"}>
                <div className={"spinner"}></div>
                <span>{S.getLocaleText("skillDetailedView.listing.liveModuleOperations.loadingMeeting")}</span>
            </div>);
        }
        else if (this.state.loadingState === SkilltronUI.view.live.GameinarSession.loadingStates.FETCHED) {
            toRender = (<div className={"app-launch-container msteams"}>
                <div
                    className={"title"}>  {this.props.isInstructor ? S.getLocaleText("skillDetailedView.listing.liveModuleOperations.gameinarFacilitation") :
                    S.getLocaleText("skillDetailedView.listing.liveModuleOperations.gameinarFacilitationLearner")}</div>
                <div className={"join-wrapper"}>
                    <div className={"top-pane"}>
                        <div className={"left-pane"}>
                            <img className={"join-image"} src={"Images/illustrations/joinscreen.svg"} alt={""}/>
                        </div>
                        <div className={"right-pane"}>
                            <div className={"app-item"}>
                                <span
                                    className={"team-title"}>{S.getLocaleText("skillDetailedView.listing.liveModuleOperations.teamsApp")}</span>
                                <span
                                    className={"sub-title"}>{S.getLocaleText("skillDetailedView.listing.liveModuleOperations.teamsAppSubTitle")}</span>
                                <a href={this.state.appLaunchLink} target={"_blank"}
                                    className={"link"}>{S.getLocaleText("skillDetailedView.listing.liveModuleOperations.launch")}</a>
                            </div>
                            <div className={"app-item"}>
                                <span
                                    className={"team-title"}>{S.getLocaleText("skillDetailedView.listing.liveModuleOperations.continueBrowser")}</span>
                                <span
                                    className={"sub-title"}>{S.getLocaleText("skillDetailedView.listing.liveModuleOperations.continueBrowserSubTitle")}</span>
                                <span onClick={this.joinFromWeb}
                                    className={"link"}>{S.getLocaleText("learningTeams.listing.joinNowButton")}</span>
                            </div>
                        </div>
                    </div>
                    <div className={"bottom-pane"}>
                        <div className={"app-item"}>
                            <div
                                className={"session-label"}>{S.getLocaleText("skillDetailedView.listing.liveModuleOperations.sessionIdLabel")}</div>
                            <div className={"copy-wrapper"} onClick={this.copySessionId}>
                                <div className={"session id"}>{this.state.moduleInfo.getGameinarSessionId()}</div>
                                <AppButton  buttonCls={"copy-icon"}
                                           buttonIconCls="corp-icon-clone"/>
                                {this.state.displayTransientCopiedMessage && <div
                                    className="copied-transient-message">{S.getLocaleText("skillDetailedView.listing.liveModuleOperations.copySuccessMessage")}</div>}
                            </div>
                        </div>
                    </div>
                </div>
            </div>);
        }
        return (
            <div className={"disprz-live-view"}>
                <SkilltronUI.util.BackNavigationControl ref={"backNavigationRef"} onBack={this.closeModule}/>
                <div className={"disprz-live-container"}>
                    {toRender}
                </div>
                <img className={"disprz-logo"} src={logoConfig.toplogo}/>
            </div>
        );
    },
    copySessionId: function () {
        copyToClipboard(this.state.moduleInfo.getGameinarSessionId());
        this.setState({
            displayTransientCopiedMessage: true
        }, function () {
            var me = this;
            setTimeout(function () {
                me.setState({
                    displayTransientCopiedMessage: false
                });
            }, 3000);
        });
    },
    isLiveMode: function () {
        return (this.props.mode === SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE)
    },
    getModuleMetaData: function (callback) {
        if(this.props.batchId > 0){
            var me = this;
            var getModuleMetaRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleBatchInfo?moduleId={0}&batchId={1}"
                    .format(this.props.moduleId, this.props.batchId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                callback: function (data) {
                    callback && callback(data);
                }
            });
            getModuleMetaRequest.submitRequest();
        }
        else{
            var me = this;
            var getModuleMetaRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getDisprzLiveV2BasicModuleInfo?moduleId={0}&forTrainer={1}"
                    .format(this.props.moduleId, (this.props.isInstructor || false))),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                callback: function (data) {
                    callback && callback(data);
                }
            });
            getModuleMetaRequest.submitRequest();
        }

    },
    getJoinUrl: function (callback) {
        var apiUrl = "";
        if (this.props.mode === SkilltronUI.view.live.DisprzLiveV2.Modes.PREPARE) {
            apiUrl = "api/module/prepareGameinarSession?moduleId={0}&batchId={1}&gameinarSessionId={2}".format(this.props.moduleId, this.props.batchId, this.props.gameinarSessionId);
        }
        else {
            if (this.props.isInstructor) {
                apiUrl = "api/module/startGameinarSession?moduleId={0}&batchId={1}&gameinarSessionId={2}".format(this.props.moduleId, this.props.batchId, this.props.gameinarSessionId);
            }
            else {
                apiUrl = "api/module/joinGameinarSession?moduleId={0}&batchId={1}&gameinarSessionId={2}".format(this.props.moduleId, this.props.batchId, this.props.gameinarSessionId);
            }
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

    redirectUserToStartPage: function () {
        if (this.props.user.isGuest()) {
            Skilltron.app.AppHelper.fire("corporateflow:guestuserLoggedout");
        }
        else {
            var redirectToUrl = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH);
            if (!redirectToUrl) {
                redirectToUrl = this.props.user.getStartPageForUser(this.props.userContext);
            } else {
                sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH);
            }
            Skilltron.app.AppHelper.navigateToUrl(redirectToUrl);
        }
    },
    closeModule: function () {
        if (this.props.isInstructor) {
            window.history.back();
        }
        else {
            if (this.props.isGuest) {
                this.props.onClose();
            }
            else {
                this.redirectUserToStartPage();
            }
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
                    props.guestUrl = me.state.moduleInfo.getJoinUrl();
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
SkilltronUI.view.live.DisprzLiveV2.Modes = {
    TEST: "test",
    PREPARE: "prepare",
    LIVE: "live",
    REPLAY: "replay"
}
SkilltronUI.view.live.GameinarSession.loadingStates = {
    LOADING: 1,
    FETCHED: 2
}
