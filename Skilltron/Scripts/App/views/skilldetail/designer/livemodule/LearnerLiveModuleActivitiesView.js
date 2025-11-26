Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");
import { downloadCertificate } from "../../../../helpers/CertificateHelper";

SkilltronUI.util.LearnerLiveModuleActivitiesView = React.createClass({
    mixins:[SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.ActivityAnalyticsCaptureMixin,SkilltronUI.mixin.LiveModuleActiveMixin],
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        liveSessionId: React.PropTypes.number
    },

    getInitialState: function () {
        this.isExternalProvider = false;
        return {
            liveClassUrl: "",
            showPopup: false,
            moduleId: 0,
            selectedActivity: null,
            activityDisplay: false,
            defaultToAnalyticsMode: false,
            activities: [],
            surveySubmitted:false,
            showExitButton:false,
            moduleData: null,
            moduleWithActivities:{}
        }
    },
    componentDidMount: function () {
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LIVE_SESSION_ID);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS);
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_JOINED_CLASS, true);


        this.messageEvent = Utils.bindFunction(this.checkAndInvokeCallback, this);
        Skilltron.app.LiveSessionsHelper.bind("corpFlow:liveClassActivityLaunched", this.showActivityLaunchAlert);
        Skilltron.app.LiveSessionsHelper.bind("corpFlow:liveClassActivityClosed", this.switchToWhiteboard);
        Skilltron.app.LiveSessionsHelper.bind("liveclass:started", this.newLiveClassStarted);
        Skilltron.app.LiveSessionsHelper.bind("liveclass:surveySubmitted", this.surveySubmitted);

        window.addEventListener("message", this.messageEvent, false);
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.listing.joiningLiveClass")});
        var getLiveUrlRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/livemodule/getLiveJoinUrlWithModuleActivityCount?moduleId={0}"
                .format(this.props.liveSessionId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var liveSession = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                if (liveSession.liveClassUrl !== "") {
                    var urlWithLogo = liveSession.liveClassUrl + "&lang={0}&logoIdentifier={1}".format(
                        Skilltron.app.AppHelper.getUserLocale(),
                        LogoLoader.getLogoIdentifier()
                    );
                    me.setState({
                        liveClassUrl: urlWithLogo,
                        moduleId:liveSession.moduleId
                    }, function () {
                        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LIVE_SESSION_ID, me.props.liveSessionId);
                        // if(liveSession.activitiesCount > 0){ // Commenting out this check, as it needs careful handling in other places
                            me.getActivitiesUnderModule(me.state.moduleId);
                        // }
                    })
                }
                else {//rare case
                    Skilltron.app.AppHelper.navigateToUrl("/landingpage/{0}".format(liveSession.moduleId));
                }
            }
        });
        getLiveUrlRequest.submitRequest();

        this.initializeTimer();
    },
    checkAndOpenExternalCourse: function (moduleName) {
        var isOpeningCourseFromEmail = Skilltron.app.AppHelper.getLastPrevHistoryURL() === "";
        if (isOpeningCourseFromEmail) {
            Skilltron.ui.skilldetail.LiveModuleOperationsHelper.showExternalCourseOpenAlert(false, moduleName, this.props.liveSessionId, this.props.user, false, this.isExternalProvider);
        }
        else {
            this.exitClass();
            Skilltron.ui.skilldetail.LiveModuleOperationsHelper.openExternalCourse(true, this.props.liveSessionId, this.props.user, false, this.isExternalProvider);
        }
    },
    componentWillUnmount: function () {
        Skilltron.app.AppHelper.hideUserAlert();//This is for closing activity alert if participant not answered
        Skilltron.app.LiveSessionsHelper.unbind("corpFlow:liveClassActivityLaunched", this.showActivityLaunchAlert);
        Skilltron.app.LiveSessionsHelper.unbind("corpFlow:liveClassActivityClosed", this.switchToWhiteboard);
        Skilltron.app.LiveSessionsHelper.unbind("liveclass:started", this.newLiveClassStarted);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LIVE_SESSION_ID);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_JOINED_CLASS);
        window.removeEventListener("message", this.messageEvent, false);

        if (this.updateAnalyticsTimer) {
            this.updateAnalyticsTimer.kill();
        }
    },
    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view"
                                               iconCls="icon-module2"
                                               displayMsg={S.getLocaleText("skillDetailedView.activitiesView.emptyMessage")}
                                               displayAddBtn={false}/>;
    },
    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar data-input-form module-details-input-form  live-module-creation",
            S.getLocaleText("skillDetailedView.liveModuleItem.fetchingInProgress"), true);
    },
    showData: function () {
        // provide displayType or displayMsg
        if (!this.state.liveClassUrl) {
            return (null);
        }
        var activitiesDisplay = [], downloadCertificateBtn="";
        var showPopupCls = this.state.showPopup ? "showpopup" : "hidepopup";
        var iframeHideCls = this.state.activityDisplay ? "activity-open" : "", activityDetailView = "";
        var expandHandleCls = this.state.showPopup ? "up" : "down";
        var certificatePreference = this.props.user.getModuleCertificateConfiguration();
        if(this.state.moduleWithActivities.isCertificateDownloadAllowed(certificatePreference) && this.state.moduleWithActivities.isComplete){
            downloadCertificateBtn = <AppButton key={5} buttonCls="close-alert-button"
                                                buttonIconCls="" buttonLabel={"common.downloadCertificate"}
                                                clickHandler={downloadCertificate.bind(this,Skilltron.model.UserCertificate.CertificateTypes.INTERNAL, this.state.moduleWithActivities.moduleId)}/>;
        }
        if (this.state.activityDisplay) {
            activityDetailView = <SkilltronUI.view.ActivityViewHelper ctrCls="full-height"
                                                                      onDone={this.proceedToCloseActivity}
                                                                      user={this.props.user}
                                                                      liveSessionId={this.props.liveSessionId}
                                                                      defaultToAnalyticsMode={this.state.defaultToAnalyticsMode}
                                                                      onCancel={this.switchToWhiteboard}
                                                                      subjectId={this.state.selectedActivity ? null : this.state.moduleData.skillId}
                                                                      activityData={this.state.selectedActivity ? this.state.selectedActivity : new Skilltron.model.LearnerActivity(this.state.moduleData.activityData)}
                                                                      moduleId={this.state.selectedActivity ? this.state.moduleId : this.state.moduleData.moduleId}
                                                                      userContext={Skilltron.app.AppHelper.UserContexts.LEARNER}/>
        }
        var whiteboardActivity = (<div className={"activities-display"} onClick={this.switchToWhiteboard}>
            <div className={"circle-view"}><AppIcon ctrCls="activity-type-icon" iconCls="icon-live-interaction"/></div>
            <div className={"activity-display-view"}>
                <div className={"activity-type"}>{this.state.moduleWithActivities.name}</div>
            </div>
        </div>);
        this.state.activities.forEach(function (item) {
            if (item.isCompleted) {//diplaying only completed activities for student
                var activityDisplayMeta = item.getActivityTypeDisplayMeta();
                var duration = activityDisplayMeta.estimatedTime > 0 ? activityDisplayMeta.estimatedTime : 0;
                activitiesDisplay.push(
                    <div className={"activities-display"} onClick={this.viewActivity.bind(this, item)}>
                        <div className={"circle-view"}>
                            <AppIcon ctrCls="activity-type-icon" iconCls={activityDisplayMeta.iconCls}/>
                        </div>
                        <div className={"activity-display-view"}>
                            <div className={"activity-type"}>{item.name}</div>
                            <div className={"timing-wrapper"}>
                                <span className={""}>{activityDisplayMeta.volume} {activityDisplayMeta.unit}</span> |
                                <span> {activityDisplayMeta.estimatedTime} min</span>
                            </div>
                        </div>
                    </div>
                )
            }
        }, this);
        var toRender = "", title = this.state.selectedActivity ? this.state.selectedActivity.name : this.state.moduleData ? this.state.moduleData.activityData.name : this.state.moduleWithActivities.name;
        var exitClassButton = this.state.showExitButton && Skilltron.app.AppHelper.learnerInsideLiveClass() ? <AppButton buttonCls="action hidden-xs text-uppercase"
                                                                                                                         buttonLabel={"Exit Class"}
                                                                                                                         clickHandler={this.exitClass}/> : "";
        toRender = (<div ref={"moduleActivityView"} className={"module-activities-view learner-view activity-list-container"}>
            <div className={"current-activity"}>
                <div className={"close-button"} onClick={this.exitClass}>
                    <AppIcon ctrCls={"close-icon"} iconCls="icon-exit"/>
                </div>
                <div className={"dropdown-display"}
                     onClick={activitiesDisplay.length > 0 ? this.showPopup : Utils.emptyFn}>
                    <div className={"title"}>
                        <span className={"name"}> {title}</span>
                        <span className={"description"}> {this.state.moduleWithActivities.description}</span>
                    </div>
                    {activitiesDisplay.length > 0 &&
                    <AppIcon ctrCls={"item-handle " + expandHandleCls} iconCls="icon-down-arrow"/>}
                </div>
                <div className={"button-container"}>
                    {downloadCertificateBtn}
                    {exitClassButton}
                </div>
            </div>
            <div className={"activities-container dropdowndisplay popup-display  " + showPopupCls}>
                <div className={"whiteboard-container"}>
                    {whiteboardActivity}
                </div>
                <div className={"other-activities"}>
                    {activitiesDisplay}
                </div>
            </div>
            {this.state.liveClassUrl && <div className={"live-class-view " + iframeHideCls}>
                <iframe allow="microphone; camera; display-capture" className={"live-class-view"} ref={"liveClassIframe"} src={this.state.liveClassUrl} onLoad={this.onIframeLoad}></iframe>
                {activityDetailView}
            </div>}
        </div>);
        return (
            toRender
        );
    },

    surveySubmitted:function(data){
        var moduleInfo = this.state.moduleWithActivities;
        var metaInfo = JSON.parse(moduleInfo.metaInformation);
        if(data.surveyId == metaInfo.surveyId){
            this.setState({
                surveySubmitted:true
            });
        }
    },
    checkAndInvokeCallback: function (e, options) {
        if (this.state.liveClassUrl.indexOf(e.origin) != -1) {
            if (e.data.logout) {
                var moduleInfo = this.state.moduleWithActivities;
                var metaInfo = JSON.parse(moduleInfo.metaInformation);
                if(metaInfo.surveyId && !this.state.surveySubmitted){
                    var audienceMetaData;
                    if (this.state.moduleWithActivities.audienceMeta) {
                        audienceMetaData = JSON.parse(this.state.moduleWithActivities.audienceMeta);
                    }
                    if(!audienceMetaData || !audienceMetaData.webhookResponse){
                        var content = {
                            liveSessionId :moduleInfo.lessonId,
                            message:{
                                surveyId:metaInfo.surveyId,
                                moduleId:moduleInfo.moduleId
                            }
                        };
                        Skilltron.app.LiveSessionsHelper.fire("liveclass:surveyLaunched", content);
                    }
                }
                sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY);
                sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS);
                this.redirectUserToStartPage();
            }
            else if (e.data.login) {
                this.setState({
                    showExitButton:true
                });
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS, true);
            }
            else if(e.data.type == "viewing_class_notes"){
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY,true);
            }
            else if(e.data.type == "viewing_replay"){
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY, true);
                this.refs.moduleActivityView.classList.add("replay-view");
            }
        }

    },
    getActivitiesUnderModule: function (moduleId) {
        var me = this;
        var getActivitiesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getModuleWithActivitiesForLearner/{0}/{1}"
                .format(moduleId, Skilltron.app.AppHelper.UserContexts.LEARNER)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var activities = [], responseData = JSON.parse(data);
                var liveModule = new Skilltron.model.skill.SkillModule(responseData);
                me.isExternalProvider = liveModule.isExternalProvider();
                if (me.isExternalProvider) {
                    me.checkAndOpenExternalCourse(responseData.name);
                }
                responseData.activities.forEach(function (activity) {
                    activities.push(new Skilltron.model.LearnerActivity(activity));
                });
                var learnerModule= new  Skilltron.model.skill.LearnerSkillModule(responseData);
                me.setState({
                    activities: activities,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    moduleWithActivities: learnerModule
                });
            }
        });
        getActivitiesOperation.submitRequest();
    },
    onIframeLoad: function () {
        this.refs.liveClassIframe.setAttribute("allow","microphone;camera;display-capture");
        this.refs.liveClassIframe.contentWindow.postMessage({type: "disprz_live_init"}, "*");
    },
    exitClass: function () {
        if(!Skilltron.app.AppHelper.learnerInsideLiveClass()  && !Skilltron.app.AppHelper.learnerViewingNotesOrReplay()){
            sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY);
            this.redirectUserToStartPage();
        }
        else{
            this.switchToWhiteboard();
            this.refs.liveClassIframe.contentWindow.postMessage({type: "disprz_exit_class"}, "*");
        }
    },
    redirectUserToStartPage:function(){
        if(this.props.user.isGuest()){
            Skilltron.app.AppHelper.fire("corporateflow:guestuserLoggedout");
        }
        else{
            var redirectToUrl = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH);
            if (!redirectToUrl) {
                redirectToUrl = this.props.user.getStartPageForUser(Skilltron.app.AppHelper.UserContexts.LEARNER);
            } else {
                sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH);
            }
            Skilltron.app.AppHelper.navigateToUrl(redirectToUrl);
        }
    },
    showPopup: function () {
        this.setState({
            showPopup: !this.state.showPopup
        })
    },
    proceedToCloseActivity: function (activityInfo) {
        this.stopTracking(S.getLocaleText("moduleDetailedView.listing.closingThisActivity"),
            function (savedActivityAnalyticsData) {
                var activities = this.state.activities;
                activities.forEach(function (item) {
                    if (this.state.moduleData && this.state.moduleData.activityData.activityId == item.activityId) {
                        item.isCompleted = true;
                    }
                }, this);
                this.setState({
                    activities: activities
                }, function () {
                    this.switchToWhiteboard();
                })
            });
    },
    newLiveClassStarted:function(liveSessions){
        if (liveSessions &&  Skilltron.app.AppHelper.learnerViewingNotesOrReplay()){
            var liveSessionIds = liveSessions.map(function (elem) {
                return elem.liveSessionId;
            });
            var firstSession = liveSessionIds[0]; // Showing only 1 session for now
            var joinConfirmationObject = {
                liveSessionId: firstSession,
                isCorporate:true
            };
            var me =this;
            var getLiveNotifications = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getStartedLiveModuleClassesNotificationsByModuleId"),
                parameterString: JSON.stringify([liveSessionIds[0]]),
                callback: function (data) {
                    var notificationsData = JSON.parse(data);
                    var message = S.getLocaleText("courseManagementView.liveClassOperations.liveModuleStarted")
                        .format(notificationsData[0].eventData.moduleName);
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (
                            <SkilltronUI.util.LocalizedOverlay ctrCls="live-class-alert-overlay">
                                <AppButton buttonCls="close-alert-button" buttonIconCls="icon-close-delete"
                                           clickHandler={function () {
                                               Skilltron.app.AppHelper.hideUserAlert();
                                           }} />
                                <div className="user-alert">
                                    <div className="loading-spinner" />
                                    <div className="user-alert-text">{message}</div>
                                    <AppButton buttonIconCls="icon-join"
                                               buttonLabel="skillDetailedView.listing.joinLiveModuleButton"
                                               buttonData={joinConfirmationObject} clickHandler={me.joinNewLiveClass} />
                                </div>
                            </SkilltronUI.util.LocalizedOverlay>)
                    });

                }
            });
            getLiveNotifications.submitRequest();
        }
    },
    joinNewLiveClass:function(e, joinConfirmationObject){
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_IN_LIVE_CLASS_NOTESORREPLAY);
        var homeUrl = Skilltron.app.LiveSessionsHelper.getAppUser().getStartPageForUser(Skilltron.app.AppHelper.UserContexts.LEARNER, true);
        Skilltron.app.AppHelper.navigateToUrl(homeUrl);
        setTimeout(function () {
            Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(joinConfirmationObject.liveSessionId);
            Skilltron.app.AppHelper.hideUserAlert();
        },500)
    },
    showActivityLaunchAlert: function (moduleData) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText:
                (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                                                         displayNoButton={false}
                                                         yesButtonText={"common.okayButton"}
                                                         onSubmit={this.navigateToActivityToAnswer.bind(this, moduleData)}
                                                         onCancel={function () {
                                                             Skilltron.app.AppHelper.hideUserAlert()
                                                         }}
                                                         messageText={S.getLocaleText("activityLaunchAlert.message").format(moduleData.activityData.activityTypeName, moduleData.activityData.name)}/>
                </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    navigateToActivityToAnswer: function (activityData) {
         Skilltron.app.AppHelper.hideUserAlert();
        this.refs.liveClassIframe.contentWindow.postMessage({type: "activity_launched", value:true}, "*");
        this.setState({
            moduleData: activityData,
            selectedActivity: null,
            activityDisplay: true
        });
    },
    viewActivity: function (activityData) {
        this.refs.liveClassIframe.contentWindow.postMessage({type: "activity_launched", value:true}, "*");
        this.setState({
            selectedActivity: activityData,
            defaultToAnalyticsMode: false,
            showPopup: !this.state.showPopup,
            activityDisplay: true
        });
    },
    switchToWhiteboard: function () {
         Skilltron.app.AppHelper.hideUserAlert();
        this.refs.liveClassIframe.contentWindow.postMessage({type: "activity_launched", value:false}, "*");
        this.setState({
            selectedActivity: null,
            moduleData:null,
            activityDisplay: false,
            defaultToAnalyticsMode: false,
            showPopup: false
        });
    }

});
