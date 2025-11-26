Utils.namespace("Skilltron.view");

Skilltron.view.LiveClassOperations = (function () {
    var _liveClassWindow = null;
    var _renderClassAlert = function (liveSessions, isCorporate) {
        if (!liveSessions || liveSessions.length === 0) {
            return;
        }
        var firstSession = liveSessions[0]; // Showing only 1 session for now
        var getJoinUrlRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getLiveClassJoiningDetails/{0}/{1}"
                .format(firstSession.liveSessionId, false)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var joiningInfo = JSON.parse(data);

                if (joiningInfo.canJoinLiveClass === false) {
                    // This means user does not have permission to join the class
                    return;
                }

                var message = S.getLocaleText("courseManagementView.liveClassOperations.startedMessage")
                    .format(joiningInfo.topicName, joiningInfo.courseName);
                var extraInfo = "&lang={0}&logoIdentifier={1}".format(
                    Skilltron.app.AppHelper.getUserLocale(), LogoLoader.getLogoIdentifier());
                var joinConfirmationObject = {
                    liveSessionId: firstSession.liveSessionId,
                    liveClassUrl: joiningInfo.liveClassUrl + extraInfo
                };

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
                                           buttonData={joinConfirmationObject} clickHandler={_openLiveClassWindow} />
                            </div>
                        </SkilltronUI.util.LocalizedOverlay>)
                });

                Heuristix.CoreConnector.logData({
                    userName: Skilltron.app.LiveSessionsHelper.getAppUser().userName,
                    liveSessionId: joinConfirmationObject.liveSessionId,
                    event:'Join now popup shown'
                });
            }
        });
        getJoinUrlRequest.submitRequest();
    };

    var _renderLiveClassAlertForCorp = function (liveSessions) {
        if (!liveSessions || liveSessions.length === 0 || Skilltron.app.AppHelper.learnerJoinedLiveClass()) {
            return;
        }
        var liveSessionIds = liveSessions.map(function (elem) {
            return elem;
        });
        var firstSession = liveSessionIds[0];
        if(firstSession.entityType ){
            var message = S.getLocaleText("courseManagementView.liveClassOperations.liveModuleStarted")
                .format(firstSession.sessionName);
            _showJoinNowPopupAlert(message, firstSession);
            return;
        }
        var joinConfirmationObject = {
            isCorporate:true,
            isLiveV2:firstSession.isLiveV2
        };
        var getLiveNotifications = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getStartedLiveModuleClassesNotificationsByModuleId"),
            parameterString: JSON.stringify([firstSession.liveSessionId]),
            callback: function (data) {
                var notificationsData = JSON.parse(data);
                var message = S.getLocaleText("courseManagementView.liveClassOperations.liveModuleStarted")
                    .format(notificationsData[0].eventData.moduleName);
                joinConfirmationObject.liveSessionId = notificationsData[0].eventData.moduleId;
                _showJoinNowPopupAlert(message, joinConfirmationObject);
            }
        });
        getLiveNotifications.submitRequest();

    }
    var _showJoinNowPopupAlert = function (message,joinConfirmationObject ){
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay live-class-alert-overlay">
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={message}
                        ctrCls={"join-popup-alert"}
                        displayNoButton={true}
                        noButtonText={S.getLocaleText("courseManagementView.liveClassOperations.skipBtnLabel")}
                        yesButtonText={S.getLocaleText("skillDetailedView.listing.joinLiveModuleButton")}
                        displayIllustrationUrl={"Images/illustrations/lobby-view.svg"}
                        toIncludeCloseButton={true}
                        onCancel={function () {
                            Skilltron.app.AppHelper.hideUserAlert();
                        }}
                        onSubmit={function (e) {
                            _openLiveClassWindow(e, joinConfirmationObject)
                        }}/>
                </SkilltronUI.util.LocalizedOverlay>)
        });
    }
    var _activityLaunched = function (activityData) {
        if(Skilltron.app.LiveSessionsHelper.getAppUser().toOpenLiveClassInIframe() && Skilltron.view.LiveClassOperations.isInLiveClass()){
            Skilltron.app.AppHelper.showUserAlert({
                messageText:
                    (<SkilltronUI.util.LocalizedOverlay ctrCls="activity-launch-alert-overlay">
                        <div className="user-alert activity-launch">
                            <AppIcon iconCls="icon-notifications" ctrCls="alert-notification-icon not-themed"/>
                            <div
                                className="notification-text text-center">{S.getLocaleText("activityLaunchAlert.message").format(activityData.metaData.typeName, activityData.launchIdentifier.topicItem.topicItemObject.name)}</div>
                            <AppButton buttonIconCls="icon-okay" buttonLabel= "activityLaunchAlert.open"
                                       buttonCls="action" buttonData={activityData} clickHandler={_switchToLiveClassActivity}/>
                            <AppButton buttonIconCls="icon-close-delete"
                                       buttonLabel="activityLaunchAlert.ignore"
                                       buttonCls="secondary-button" clickHandler={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                            }}/>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>)
            });
        }
    };

    var _switchToLiveClassActivity =function (e,activityData) {
        if(activityData){
            Skilltron.app.AppHelper.hideUserAlert();
            Skilltron.app.AppHelper.fire("eduflow:activityOpened");
            Skilltron.view.LiveClassOperations.openActivity(e,activityData);
        }
    };

    var _openLiveClassInIframe = function (classUrl) {
        _liveClassWindow = new Skilltron.util.LiveClassIframe({
            url:classUrl
        });
    };

    var _checkAndHideClassAlert = function () {
        Skilltron.app.AppHelper.hideUserAlert();
    };
    var _checkAndOpenLiveClassWindow = function () {
        if(_liveClassWindow){
            _liveClassWindow.openWindow();
        }
    };


  var _openActivity =function (e,activityData) {
        Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}/{2}".format(activityData.courseData.courseId, activityData.lessonId,activityData.launchIdentifier.topicItem.topicItemId));
        _liveClassWindow.hideWindow();
    };


    var _switchToLiveClass =function (value) {//move these to live helperclass methods
        if(_liveClassWindow) {
            _liveClassWindow.openWindow(value);
        }
    };
    var _switchToActivity =function (value) {
        if(_liveClassWindow) {
            _liveClassWindow.hideWindow(value);
        }
    };
    var _isInLiveClass = function () {
        return _liveClassWindow != null;
    };

    var _destroyLiveClassWindow = function () {
        _liveClassWindow = null;
    };

    var _openLiveClassWindow = function (e, joinConfirmationObject) {
        e.stopPropagation();
        if(joinConfirmationObject.isCorporate){
            if(joinConfirmationObject.entityType && joinConfirmationObject.entityType === Skilltron.model.skill.SkillModule.LiveEntityType.ILT){
                Skilltron.app.AppHelper.navigateToUrl("/l/classroom/gameinar/join/{0}".format(joinConfirmationObject.liveSessionId), true);
            }
            else{
                if (joinConfirmationObject.isLiveV2) {
                    Skilltron.app.AppHelper.navigateToUrl("/module/disprzlive/join/{0}".format(joinConfirmationObject.liveSessionId), true);
                }
                else{
                    Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(joinConfirmationObject.liveSessionId);
                }
            }

            Skilltron.app.AppHelper.hideUserAlert();
        }
        else{

            var confirmParticipantJoin = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/joinClass/{0}"
                    .format(joinConfirmationObject.liveSessionId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var result = JSON.parse(data);
                    console.log("Class joining confirmed for live session id: " + joinConfirmationObject.liveSessionId);
                    Skilltron.app.AppHelper.hideUserAlert();
                }
            });
            confirmParticipantJoin.submitRequest();

            var liveClassUrl = joinConfirmationObject.liveClassUrl;
            Skilltron.app.AppHelper.openClassUrl(liveClassUrl, null, true); //true for passing to open url in file protocol for education flow
            Heuristix.CoreConnector.logData({
                userName: Skilltron.app.LiveSessionsHelper.getAppUser().userName,
                liveSessionId: joinConfirmationObject.liveSessionId,
                event:'Join now popup clicked'
            });
        }
    };

    var _showHideBlankAllAlert = function (toBlankAll) {
        if (toBlankAll === true) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls="live-class-alert-overlay blank-all-alert open-blank-all-screen">
                        <div className="user-alert">
                            <div className="animated-smilies-container smiley-screen-opacity">
                                <div className="smiley left-smiley animate-left-smiley">
                                    <AppIcon ctrCls="not-themed" iconCls="icon-eye-contact-smiley" />
                                </div>
                                <div className="smiley right-smiley animate-right-smiley">
                                    <AppIcon ctrCls="not-themed" iconCls="icon-eye-contact-smiley" />
                                </div>
                            </div>
                            <div className="instruction-container smiley-screen-opacity">
                                <div className="user-alert-text animate-instrunction-text">{S.getLocaleText("courseManagementView.liveClassOperation.eyeContact")}</div>
                                <div className="user-alert-text note animate-instrunction-text">{S.getLocaleText("courseManagementView.liveClassOperations.resumeAction")}
                                </div>
                            </div>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>)
            });
        } else {
            Skilltron.app.AppHelper.hideUserAlert();
        }
    };

    var _showLackOfPermissionForLiveClass = function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: "Sorry...! You do not have the permission to attend live classes. You may check back later to view the class' replay or notes."
        });
    };


    return {
        renderClassAlert: _renderClassAlert,
        renderClassAlertForCorp: _renderLiveClassAlertForCorp,
        checkAndHideClassAlert: _checkAndHideClassAlert,
        showHideBlankAllAlert: _showHideBlankAllAlert,
        activityLaunched: _activityLaunched,
        openLiveClassInIframe:_openLiveClassInIframe,
        switchToLiveClass:_switchToLiveClass,
        checkAndOpenLiveClassWindow:_checkAndOpenLiveClassWindow,
        destroyLiveClassWindow:_destroyLiveClassWindow,
        isInLiveClass:_isInLiveClass,
        switchToActivity: _switchToActivity,
        openActivity: _openActivity,
        showLackOfPermissionForLiveClass: _showLackOfPermissionForLiveClass
    };

})();

Heuristix.observable.mixin(Skilltron.view.LiveClassOperations);
// Add any connectivity related events here

module.exports = Skilltron.view.LiveClassOperations;
