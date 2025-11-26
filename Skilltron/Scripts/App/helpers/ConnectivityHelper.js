Utils.namespace("Skilltron.app");

Skilltron.app.ConnectivityHelper = (function () {


    var _checkIfUrlIsReachable = function () {
        return Promise.resolve();
    };

    var _checkServerAccess = function (accessibleCallback, notAccessibleCallback) {
        _checkIfUrlIsReachable().then(()=> accessibleCallback());
    };

    var _notifyUserAboutNetworkDisconnect = function () {
        var message = Skilltron.app.NativeAppHelper.isNativeApp() ?
            S.getLocaleText("connectivityHelper.operationNotAvailableOffline") :
            S.getLocaleText("connectivityHelper.operationCannotBePerformedNonNativeApp");
        Skilltron.app.AppHelper.showUserAlert({
            messageText: message
        });
    };

    var _notifyUserAboutAjaxFailure = function (ajaxOperation, statusCode, statusText, responseText) {
        var _autoLogoutForUnauthorizedOperation = function () {
            setTimeout(function () {
                Skilltron.app.AppHelper.hideUserAlert();
                Skilltron.app.AppHelper.hideToast();
                Skilltron.app.AppHelper.checkAndForceLogoutUser();
            }, 5000);
        };
        var correlationId = "";
        var message = "";
        var stacktrace = "";
        var errorCode ="";
        try {
            var response = JSON.parse(responseText);
            correlationId = response !== null ? response.correlationId : "";
            message = response.message;
            stacktrace = response.stacktrace;
            errorCode =  response ? response.errorCode :""
        }
        catch (e) {
            //donothing
        }
        
        var logInfo = {
            dbPointer: Skilltron.app.StaticDataHelper.getDataFromCache("dbPointer"),
            userId: Skilltron.app.StaticDataHelper.getDataFromCache("userId"),
            correlationId: correlationId,
            httpStatusCode: statusCode,
            additionalData: {
                serviceUrl: ajaxOperation.serviceUrl,
                errorMessage: message,
                stacktrace: stacktrace,
                payload: ajaxOperation.parameterString || ''
            }
        };
        Logger.logError(logInfo);
        switch (statusCode) {
            case -1:
                _notifyUserAboutNetworkDisconnect();
                break;
            case 401:
                var message = null;
                try {
                    message = JSON.parse(responseText)
                } catch (e) {
                    message = null;
                }
                if (message && message.prohibitedIpAccess) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.ipNotSupportedForDownload", true) || message.message
                    });
                    Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                } else {
                    var text = S.getLocaleText("connectivityHelper.unauthorizedOperation");
                    if (message) {
                        if(message.errorCode === "USER_TOKEN_MISSING" && Heuristix.BrowserDetect.isSafari()){
                            var msg = (
                                <div>
                                    {S.getLocaleText("connectivityHelper.safariCookieSettingsMsg")}
                                    <a target="_blank"
                                       href={Skilltron.model.PlatformHelpVideoLinks.SAFARI_COOKIE_SETTING_HELP_LINK}> {S.getLocaleText("common.here")}.</a>
                                </div>);
                            text = (
                                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                                    <SkilltronUI.util.CorporateUserConfirmationAlert
                                        messageText={msg}
                                        yesButtonText={"common.okayButton"}
                                        displayNoButton={false}
                                        onSubmit={function () {
                                            Skilltron.app.AppHelper.hideUserAlert();
                                            Skilltron.app.AppHelper.checkAndForceLogoutUser();
                                        }}>
                                    </SkilltronUI.util.CorporateUserConfirmationAlert>
                                </SkilltronUI.util.LocalizedOverlay>
                            );
                        }
                        else{
                            switch(message.errorCode){
                                case "USER_TOKEN_EXPIRED":
                                    text = S.getLocaleText("connectivityHelper.sessionTimeOut");
                                    _autoLogoutForUnauthorizedOperation();
                                    break;
                                case "ACTION_PROFILE_UPDATE":
                                    text = S.getLocaleText("connectivityHelper.profileUpdateMessage");
                                    _autoLogoutForUnauthorizedOperation();
                                    break;
                                case "USER_PASSWORD_UPDATE_RESTRICTED":
                                    text = (
                                        <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                                            <SkilltronUI.util.CorporateUserConfirmationAlert
                                                messageText={S.getLocaleText("admin.userAdministration.userManipulationScreen.passwordUpdateRestrictedErrorMsg")}
                                                yesButtonText={"common.okayButton"}
                                                displayNoButton={false}
                                                onSubmit={function () {
                                                    Skilltron.app.AppHelper.hideUserAlert();
                                                    Skilltron.app.AppHelper.checkAndForceLogoutUser();
                                                }}>
                                            </SkilltronUI.util.CorporateUserConfirmationAlert>
                                        </SkilltronUI.util.LocalizedOverlay>
                                    );
                                    break;
                                case "USER_BASIC_PROFILE_INFO_UPDATE_RESTRICTED":
                                    text = (
                                        <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                                            <SkilltronUI.util.CorporateUserConfirmationAlert
                                                messageText={S.getLocaleText("admin.userAdministration.userManipulationScreen.profileUpdateRestrictedErrorMsg")}
                                                yesButtonText={"common.okayButton"}
                                                displayNoButton={false}
                                                onSubmit={function () {
                                                    Skilltron.app.AppHelper.hideUserAlert();
                                                    Skilltron.app.AppHelper.checkAndForceLogoutUser();
                                                }}>
                                            </SkilltronUI.util.CorporateUserConfirmationAlert>
                                        </SkilltronUI.util.LocalizedOverlay>
                                    );
                                    break;
                                case "USER_UDF_UPDATE_RESTRICTED":
                                    text = (
                                        <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                                            <SkilltronUI.util.CorporateUserConfirmationAlert
                                                messageText={S.getLocaleText("admin.userAdministration.userManipulationScreen.udfUpdateRestrictedErrorMsg")}
                                                yesButtonText={"common.okayButton"}
                                                displayNoButton={false}
                                                onSubmit={function () {
                                                    Skilltron.app.AppHelper.hideUserAlert();
                                                    Skilltron.app.AppHelper.checkAndForceLogoutUser();
                                                }}>
                                            </SkilltronUI.util.CorporateUserConfirmationAlert>
                                        </SkilltronUI.util.LocalizedOverlay>
                                    );
                                    break;
                                default:
                                    _autoLogoutForUnauthorizedOperation();
                                    break;
                            }
                        }
                    }
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: text,
                        okButtonClickHandler: function () {
                            Skilltron.app.AppHelper.checkAndForceLogoutUser();
                        }
                    });
                }
                break;
            
            case 403:
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("connectivityHelper.forbidden")
                });
                break;
            case 417: //Servers expectation failed
                var message = JSON.parse(responseText);
                if(errorCode != "BATCH_CAPACITY_FULL"){//This is handled in AjaxCaller errorHandler in ClassroomBatchUsersView and ModuleExplorationDetailedView
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: message.message
                    });
                }
                break;
            case 429:
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("connectivityHelper.rateLimitExceeded")
                });
                break;
            case 502:
            case 503:
                var errorMessage = "Uh oh! Your request could not be fulfilled. Please try again in a while.";
                Skilltron.app.AppHelper.showToast({
                    toastText: S.getLocaleText("connectivityHelper.serviceUnavailable")
                });               
                break;
            case 400:
                if (errorCode == "INVALID_HTML_CONTENT"){
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("connectivityHelper.htmlValidation"),
                        canHideLoadingMask: true
                    });
                }
                else if(errorCode.toLowerCase() == "notifications_disabled"){
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("skillDetailedView.creation.nominationInviteNotificationAlert")
                    }); 
                }
                else{
                    Skilltron.app.AppHelper.showToast({
                        toastText: S.getLocaleText("connectivityHelper.validationFailed")
                    });
                } 
                break;
            case 500:
                console.warn("Error when attempting " + ajaxOperation.serviceUrl);
                var errorMessage = null;
                try {
                    errorMessage = JSON.parse(responseText)
                } catch (e) {
                    errorMessage = "Something went wrong";
                }
                Skilltron.app.AppHelper.showToast({
                    toastText: S.getLocaleText("connectivityHelper.somethingSeemsToBeAmiss")
                });
                break;
            default:
                break;
        }
    };
    var _getFileUploadErrorMessage = function (response) {      
        
        if (response?.isSuspiciousFile) {
            return S.getLocaleText("fileProcessor.suspiciousFileDetected").format(response?.filename);
        } else if (response?.error) {
            return response?.error;
        } else {
            return S.getLocaleText("common.genericErrorMessage");
        }      
    };

    return {
        checkServerAccess: _checkServerAccess,
        notifyUserAboutNetworkDisconnect: _notifyUserAboutNetworkDisconnect,
        notifyUserAboutAjaxFailure: _notifyUserAboutAjaxFailure,
        getFileUploadErrorMessage: _getFileUploadErrorMessage
    };

})();

Heuristix.observable.mixin(Skilltron.app.ConnectivityHelper);
// Add any connectivity related events here
Skilltron.app.ConnectivityHelper.addEvent("liveclass:started"); // Fires with lessonId of live session
Skilltron.app.ConnectivityHelper.addEvent("liveclass:ended"); // Fires with lessonId of live session

module.exports = Skilltron.app.ConnectivityHelper;
