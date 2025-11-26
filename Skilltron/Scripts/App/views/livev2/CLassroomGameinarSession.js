import {connect} from "react-redux";
import {commonDataload, endSession, gameinarReceiveActions, loadAllData, maximizeGaminarsession, minimizeSession, muteAndunmutegamenar, storeLaunchedActivityId, translationReceived } from "./GameinarActions";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.live");
//This component is specifically to the gameinar widget joining experience as it will have info related to classroom and also minimal api calls considering normal
// gameinar joining session component
const ClassroomGameinarSession = React.createClass({
    mixins: [SkilltronUI.mixin.LiveModuleActiveMixin, SkilltronUI.mixin.LiveModuleValidationMixin],
    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        mode: React.PropTypes.string,
        entityId: React.PropTypes.number,
        entityType: React.PropTypes.number,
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
            guestUrl: null,
            sessionName: null,
            isJoinedInBrowser: false,
            loadingState: SkilltronUI.view.live.GameinarSession.loadingStates.LOADING,
            moduleInfo: null,
            appLaunchLink: null,
            userUdfFields: null,
            isExternalCompnentLoaded: false,
            displayTransientCopiedMessage: false,
            sessionConfig: {},
            unloadMicroApp: function () {
            },
            handleItemClick: function () {
            },
            handleTurnOnAv: function () {
            },
        };
    },
    componentDidMount: function () {
        let gameinarSession = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA);

        if (gameinarSession) {
            let gameinarData = JSON.parse(gameinarSession)
            if (gameinarData.isMinimized) {
                document.body.classList.add('minimize');
                // setTimeout(() => {
                //     console.log("in");
                //     // document.querySelector(".disprz-live-view.gameinar-app.dark")?.style.setProperty("display", `none`, "important");
                //   //  document.querySelector(".disprz-live-view.gameinar-app.dark").style.setProperty("transform", `translate(100%, 100%)`, "important");

                // }, 10000);
            }
            this.props.loadAllData(gameinarData)

        }
    },

    componentDidUpdate: function (prevProps) {
        if (this.props.gameinarSessionId !== prevProps.gameinarSessionId) {
            if (this.props.isJoined) {
                document.body.classList.add('live-v2');
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_JOINED_CLASS, true);
                this.joinSession()
            }
        }
    },
    joinSession: function () {
        var me = this;
        if (this.props.gameinarToken) {
            var user = this.props.user;
            user.isInstructor = false;
            this.setState({
                loadingState: SkilltronUI.view.live.GameinarSession.loadingStates.FETCHED,
                appLaunchLink: me.props.externalAppUrl ? decodeURIComponent(me.props.externalAppUrl) : "",
                sessionConfig: {
                    token: this.props.gameinarToken
                }
            }, function () {
                me.joinFromWeb();
            });
        } else {
            this.getJoinUrl(function (data) {
                var gameinarInfo = JSON.parse(data);
                var user = me.props.user;
                user.isInstructor = me.props.isInstructor;
                me.setState({
                    skillId: gameinarInfo.skillId,
                    sessionName: gameinarInfo.sessionName,
                    guestUrl: gameinarInfo.urlInfo.guestUrl,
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
    getUdfObject: function (udfValues) {
        var udfObject = {};
        udfValues.forEach(function (udf) {
            udfObject[this.camelize(udf.fieldName)] = udf.fieldValue
        }, this);
        return udfObject;
    },
    camelize: function (str) {
        return str.replace(/(?:^\w|[A-Z]|\b\w)/g, function (word, index) {
            return index === 0 ? word.toLowerCase() : word.toUpperCase();
        }).replace(/\s+/g, '');
    },
    componentWillUnmount: function () {
        document.body.classList.remove('live-v2');
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_JOINED_CLASS);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_SESSION_ID);
        if (this.updateAnalyticsTimer) {
            this.updateAnalyticsTimer.kill();
        }
        this.props.endSession();
        this.state.unloadMicroApp();
    },

    render: function () {
        var logoConfig = LogoLoader.getLogoConfig();
        var minizeCls = this.props.isMinimized ? "minimize" : "";
        if (!this.props.isJoined) {
            return null
        }
        if (this.state.isJoinedInBrowser) {
            return (
                <div className={`disprz-live-view gameinar-app dark ${minizeCls}`} ref={"liveEngagement"}>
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
        if (this.props.batchId > 0) {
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
        } else {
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
        var me = this;
        if (this.props.mode === SkilltronUI.view.live.DisprzLiveV2.Modes.PREPARE) {
            apiUrl = "api/liveModule/prepareGameinarSession?moduleId={0}&batchId={1}&batchSessionId={2}&entityType={3}&gameinarSessionId={4}".format(this.props.moduleId, this.props.batchId,
                this.props.entityId, this.props.entityType, this.props.gameinarSessionId);
        } else {
            if (this.props.isInstructor) {
                apiUrl = "api/liveModule/startGameinarSession?moduleId={0}&batchId={1}&batchSessionId={2}&entityType={3}&gameinarSessionId={4}".format(this.props.moduleId, this.props.batchId,
                    this.props.entityId, this.props.entityType, this.props.gameinarSessionId);
            } else {
                apiUrl = "api/liveModule/joinGameinarSession?gameinarSessionId={0}".format(this.props.gameinarSessionId);
            }
        }

        var getLiveUrlRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
                    parameterString: JSON.stringify([me.props.user.userId]),
                    callback: function (response) {
                        var udfFields = JSON.parse(response);

                        me.setState({
                            userUdfFields: me.getUdfObject(udfFields[0].userDefinedFields)
                        }, function () {
                            callback && callback(data);
                        });
                    }
                });
                getUserDefinedFieldsOfUsersOperation.submitRequest();

            }
        });
        getLiveUrlRequest.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = response?.message || S.getLocaleText("common.genericErrorMessage");
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: errorMessage,
                    okButtonClickHandler: () => {
                        me.closeModule()
                        window.history.back();
                    }
                });
                me.setState({
                    loadingState: SkilltronUI.view.live.GameinarSession.loadingStates.FETCHED
                })
            }
        });
    },

    redirectUserToStartPage: function () {
        if (this.props.user.isGuest()) {
            Skilltron.app.AppHelper.fire("corporateflow:guestuserLoggedout");
        } else {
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
        this.props.endSession()
        this.props.translationReceived([]);
        document.body.classList.remove('live-v2');
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_JOINED_CLASS);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_SESSION_ID);
        if (this.updateAnalyticsTimer) {
            this.updateAnalyticsTimer.kill();
        }
        this.state.unloadMicroApp();
        if (!this.props.isInstructor) {
            if (this.props.isGuest) {
                this.props.onClose();
            } else {
                this.redirectUserToStartPage();
            }
        }
    },
    minimizeSession: function (data) {
        // document.querySelector(".disprz-live-view.gameinar-app.dark").style.setProperty("display", `none`, "important");
        //document.querySelector(".disprz-live-view.gameinar-app.dark").style.setProperty("transform", `translate(100%, 100%)`, "important");

        let gameinarSession = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA)
        if (gameinarSession) {
            let gameinarData = JSON.parse(gameinarSession);
            gameinarData.isMinimized = true;
            gameinarData.isLearner = data.isLearner;
            gameinarData.isJoinWithoutAv = data.isJoinWithoutAv;
            gameinarData.mic = data.mic;
            gameinarData.isTranslationEnabled = data.isTranslationEnabled;
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA, JSON.stringify(gameinarData));
        }
        document.body.classList.add('minimize');

        this.props.minimizeSession(data)
    },
    handlePostGameinarJoined: function (data) {
        let sessionId=sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_SESSION_ID)
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_SESSION_ID, data.sessionId)
        this.setState({
            handleItemClick: data.handleItemClick.bind(this,"mic"),
            handleTurnOnAv: data.handleItemClick.bind(this,"reconnectaudio")
        })
        if(this.props.isInstructor&&!sessionId) {
            window.history.back();
        }
        else if(!sessionId){
           var redirectToUrl = this.props.user.getStartPageForUser(this.props.userContext);
           Skilltron.app.AppHelper.navigateToUrl(redirectToUrl);

            let gameinarSession = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA)
            if (gameinarSession) {
                let gameinarData = JSON.parse(gameinarSession);
                gameinarData.isLearner = true;
                gameinarData.mic = data.mic;
                gameinarData.isJoinWithoutAv = data.isJoinWithoutAv;
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA, JSON.stringify(gameinarData));
            }
            document.body.classList.add('minimize');
            if (gameinarSession.activityId) {
                this.props.minimizeSession(data)
            }
        }
    },
    handleSkilltronActivityLaunched: function (value) {
        this.minimizeSession({isLearner: true,mic: value.mic,
            isJoinWithoutAv: value.isJoinWithoutAv,isTranslationEnabled:value.isTranslationEnabled})
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={S.getLocaleText(this.props.isInstructor ? "skillDetailedView.creation.classRoomModuleSessionAlreadyLaunch" : "skillDetailedView.creation.classRoomModuleTrainerLaunch").format(value.activityName)}
                    yesButtonText={"skillDetailedView.creation.classRoomModuleSessionOk"}

                    onSubmit={ () =>{
                        this.launchActivityConfirm(value)
                    }}
                    displayNoButton={false}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    launchActivityConfirm: function (value) {
        let gameinarSession = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA)
        if (gameinarSession) {
            let gameinarData = JSON.parse(gameinarSession);
            gameinarData.activityId = value.activityId;
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA, JSON.stringify(gameinarData));
        }
        this.props.storeLaunchedActivityId({
            moduleId: value.moduleId, activityId: value.activityId,mic: value.mic,
            isJoinWithoutAv: value.isJoinWithoutAv,
        })
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.navigateToUrl(`/module/${value.moduleId}`);
    },
    maximizeSession: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionBacktoGameinar")}
                    yesButtonText={"skillDetailedView.creation.classRoomModuleSessionOk"}

                    onSubmit={

                        this.openGameinar
                    }
                    displayNoButton={false}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });

    },
    speechTranslation:function(speechtext){
       this.props.translationReceived(speechtext);
    },
    handleMicButtonClick: function (value) {
        let data = {
            mic: value
        }
        this.props.muteAndunmutegamenar(data)

    },
    openGameinar: function () {
        let gameinarSession = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA)
        if (gameinarSession) {
            let gameinarData = JSON.parse(gameinarSession);
            gameinarData.isMinimized = false
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA, JSON.stringify(gameinarData))
        }
        console.log(this.props);
        this.props.maximizeGaminarsession(true)
        // document.querySelector(".disprz-live-view.gameinar-app.dark").style.setProperty("display", `block`, "important");
        document.querySelector(".disprz-live-view.gameinar-app.dark").style.setProperty("transform", ``, "important");

        Skilltron.app.AppHelper.hideUserAlert();
    },
    isChangeHappendinGameinar: function () {
        this.props.gameinarReceiveActions({changesHappendinGameinar: true})
    },
    onTrainerTurnOffAV:function(){
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={S.getLocaleText("skillDetailedView.creation.trainerTurnOffAV")}
                    yesButtonText={"skillDetailedView.creation.classRoomModuleSessionOk"}
                    onSubmit={Skilltron.app.AppHelper.hideUserAlert}
                    displayNoButton={false}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    onTrainerTurnOnAV:function(){
        var me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={S.getLocaleText("skillDetailedView.creation.trainerTurnOnAV")}
                    yesButtonText={"skillDetailedView.creation.classRoomModuleSessionOk"}
                    onSubmit={()=>{
                        me.openGameinar();
                        me.state.handleTurnOnAv();
                        Skilltron.app.AppHelper.hideUserAlert();
                    }}
                    onCancel={Skilltron.app.AppHelper.hideUserAlert}
                    displayNoButton={true}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });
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
                    var loggedInUser = {
                        userName: me.props.user.userName,
                        userId: me.props.user.userId,
                        firstName: me.props.user.firstName,
                        email: me.props.user.email,
                        lastName: me.props.user.lastName
                    }
                    props.guestUrl = me.state.guestUrl;
                    props.loggedInUser = loggedInUser;
                    props.language = Skilltron.app.AppHelper.retrieveUserLanguage(),
                        props.externalData = me.state.userUdfFields;
                    props.externalMeetingNumber = me.props.entityId;
                    props.entityType = me.props.entityType;
                    props.onCloseSession = function () {
                        me.closeModule();
                    }
                    props.minimizeSession = function (data) {
                        me.minimizeSession(data)
                    }
                    props.maximizeSession = function (data) {
                        me.maximizeSession(data)
                    }
                    props.speechTranslation = function (data) {
                        me.speechTranslation(data)
                    }
                    props.onJoinedGameinarSession = function (data) {
                        me.handlePostGameinarJoined(data)
                    }
                    props.onSkilltronActivityLaunched = function (data) {
                        me.handleSkilltronActivityLaunched(data)
                    }
                    props.onMicButtonClick = function (data) {
                        me.handleMicButtonClick(data)
                    }
                    props.isChangeHappendinGameinar = function () {
                        me.isChangeHappendinGameinar()
                    }
                    props.onTrainerTurnOffAV = function () {
                        me.onTrainerTurnOffAV()
                    }
                    props.onTrainerTurnOnAV = function () {
                        me.onTrainerTurnOnAV()
                    }
                    props.loadGameinarCommonData = function (data){
                        me.props.commonDataload(data)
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

const mapStateToProps = (state) => {
    return {
        ...state.GameinarReducer,
    }
}
const mapDispatchToProps = (dispatch) => {

    return {
        endSession: () =>dispatch(endSession()),
        minimizeSession: (data) => dispatch(minimizeSession(data)),
        maximizeGaminarsession: (data) =>dispatch(maximizeGaminarsession(data)),
        loadAllData: (payload) => dispatch(loadAllData(payload)),
        muteAndunmutegamenar: (payload) => dispatch(muteAndunmutegamenar(payload)),
        storeLaunchedActivityId: (payload) => dispatch(storeLaunchedActivityId(payload)),
        gameinarReceiveActions: (payload) => dispatch(gameinarReceiveActions(payload)),
        translationReceived: (payload) => dispatch(translationReceived(payload)),
        commonDataload: (payload) => dispatch(commonDataload(payload)),
    }
}

SkilltronUI.view.live.ClassroomGameinarSession = connect(mapStateToProps, mapDispatchToProps,null,{withRef:true})(ClassroomGameinarSession)
