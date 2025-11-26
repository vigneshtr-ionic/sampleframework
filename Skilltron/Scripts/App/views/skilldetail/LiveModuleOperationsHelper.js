Utils.namespace("Skilltron.ui.skilldetail");

module.exports = Skilltron.ui.skilldetail.LiveModuleOperationsHelper = (function () {
    var _prepareForLiveClass = function (lessonId, callback) {
        _startActivityForSkillMaster({ liveSessionId: lessonId, urlType: "prepare", callback:callback });
    };

    var _startLiveClass = function (lessonId, callback) {
        _startActivityForSkillMaster({ liveSessionId: lessonId, urlType: "start", callback:callback });
    };
    var _continueLiveClass = function (lessonId, callback, isExternalProvider) {
        _startActivityForSkillMaster({ liveSessionId: lessonId, urlType: "start", callback:callback, isExternalProvider: isExternalProvider });
    };
    var _viewCompletedClass = function (lessonId, callback, isExternalProvider) {
        _startActivityForSkillMaster({ liveSessionId: lessonId, urlType: "replay", callback:callback, isExternalProvider: isExternalProvider });
    };

    var _joinLiveClass = function (moduleId, user, config, moderator, isExternalProvider) {//for moderators no need to open new live module experience
        if(!moderator && Skilltron.app.LiveSessionsHelper.getAppUser().newLiveModuleExperience() && !isExternalProvider){
            Skilltron.app.AppHelper.navigateToUrl("/l/module/join/livesession/{0}".format(moduleId));
        }
        else if(moderator && isExternalProvider) {
            _startActivityForSkillMaster({ liveSessionId: moduleId, urlType: "start", isExternalProvider: isExternalProvider });
        }
        else{
            var classWindow = null;
            if (!Skilltron.app.NativeAppHelper.isNativeApp()) {
                classWindow = window.open("about:blank", "_blank");
            }
            var getLiveUrlRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getJoinUrlByModuleId?moduleId={0}"
                    .format(moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                  var liveSession = JSON.parse(data);
                    if (liveSession.liveClassUrl !== "") {
                        Skilltron.app.AppHelper.openClassUrl(liveSession.liveClassUrl, classWindow, true); //passing true for corporate flow, since we have migrated to use Learntron API
                    }
                    else {
                        if (classWindow !== null) {
                            classWindow.close();
                        }
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("skillDetailedView.listing.liveModuleNotAvailable")
                        });
                    }
                }
            });
            getLiveUrlRequest.submitRequest();
            return;
        }
    };

    var _viewLiveClass = function (options) {
        return _joinLiveClass(options);
    };

    var _getLiveSessionDetails = function (forSkillMaster, modules, callback) {
        callback = callback || Utils.emptyFn;
        var attendanceRequest = [], liveModules = [], otherModules = [];
        modules.forEach(function(module){
            if (module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE) {
                liveModules.push(module);
            }
            else {
                otherModules.push(module);
            }
        });
        if (liveModules.length > 0) {
            liveModules.forEach(function (liveModule) {
                attendanceRequest.push({
                    moduleId: liveModule.moduleId,
                    lessonId: liveModule.lessonId
                });
            });

            var methodName = forSkillMaster ? "api/module/getLiveSessionDetails" : "api/module/getLearnerAttendanceStatus";
            var getSessionDetailsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(methodName),
                parameterString: JSON.stringify(attendanceRequest),
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                failSilentlyOffline: true,
                callback: function (data) {
                    var sessionDetailsResponse = JSON.parse(data);
                    liveModules.forEach(function (liveModule, i) {
                        var individualSessionRecord = sessionDetailsResponse[i];
                        if (!forSkillMaster) {
                            liveModule.setLiveModuleAttendanceStatus(individualSessionRecord.isAttended ?
                                Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ATTENDED :
                                Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ABSENT
                            );
                        }
                        liveModule.setActualSessionDuration(individualSessionRecord.duration);
                    });
                    var allModules = liveModules.concat(otherModules);
                    callback(allModules);
                }
            });
            getSessionDetailsOperation.submitRequest();
        }
        else {
            callback(modules);
        }
    };
    var _startActivityForSkillMaster = function (config) {
        config = config || {};
        var classWindow = null;
        var isExternalReplayType = config.urlType === "replay" && config.isExternalProvider;
        if (!Skilltron.app.NativeAppHelper.isNativeApp() && !config.callback && !isExternalReplayType) {
            classWindow = window.open("about:blank", "_blank");
        } 
        var getLiveUrlRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLiveSessionUrl?moduleId={0}"
                .format(config.liveSessionId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var urltoOpen = "";
                var liveSession = JSON.parse(data);
                if (liveSession.sessionId !== -1) {
                    switch (config.urlType) {
                        case "prepare":
                            urltoOpen = liveSession.prepareUrl;
                            break;
                        case "start":
                            urltoOpen = liveSession.presentUrl;
                            break;
                        case "replay":
                            urltoOpen = liveSession.replayUrl;
                            break;
                    }
                    var extraInfo = "&lang={0}&logoIdentifier={1}".format(
                        Skilltron.app.AppHelper.getUserLocale(),
                        LogoLoader.getLogoIdentifier()
                    );
                    if (config.isExternalProvider) {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        if (isExternalReplayType && urltoOpen === "") {
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: S.getLocaleText("skillDetailedView.liveModuleItem.recordingBeingProcessedMsg")
                            });
                        }
                        else {
                            Skilltron.app.AppHelper.openClassUrl(urltoOpen, classWindow, true);
                        }
                        return;
                    }
                    if(config.callback){
                        config.callback(urltoOpen + extraInfo);
                        return;
                    }
                   // Passing true for corporate flow, since we have migrated to use Learntron API
                    Skilltron.app.AppHelper.openClassUrl(urltoOpen + extraInfo, classWindow, true);
                }
                else {
                     if (classWindow !== null) {
                        classWindow.close();
                    }
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("skillDetailedView.listing.liveModuleNotAvailable")
                    });
                }
            }
        });
        getLiveUrlRequest.submitRequest();
        return;
    };
    var _showExternalCourseOpenAlert = function (isOpeningLocally, moduleName, moduleId, user, isModerator, isExternalProvider) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("skillDetailedView.liveModuleItem.openSessionInNewTabMsg").format(moduleName),
            okButtonClickHandler: function () {
                _openExternalCourse(isOpeningLocally, moduleId, user, isModerator, isExternalProvider)
            }
        });
    };
    var _openExternalCourse = function (isOpeningLocally, moduleId, user, isModerator, isExternalProvider) {
        if(isOpeningLocally !== true) {
            Skilltron.app.AppHelper.fire("corporateflow:goToHome", true);
        }
        _joinLiveClass(moduleId, user, null, isModerator, isExternalProvider);
    };
    return {
        prepareForLiveClass: _prepareForLiveClass,
        startLiveClass: _startLiveClass,
        continueLiveClass: _continueLiveClass,
        viewCompletedClass: _viewCompletedClass,
        joinLiveClass: _joinLiveClass,
        viewLiveClass: _viewLiveClass,
        getLiveSessionDetails: _getLiveSessionDetails,
        showExternalCourseOpenAlert: _showExternalCourseOpenAlert,
        openExternalCourse: _openExternalCourse
    };
})();
