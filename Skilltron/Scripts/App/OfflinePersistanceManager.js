Utils.namespace("Skilltron.app");

Skilltron.app.OfflinePersistanceManager = (function () {
     
    var _persistData = function (username, key, data) {

        Heuristix.CoreConnector.persistDataForUser(username, key, data, "syncdata_" + username);
    };

    var _syncOfflineAnalyticsDataToOnline = function (reload) {
        var offlineData = Skilltron.app.NativeAppHelper.getOfflineSyncData("analyticssyncdata", "syncdata");
        if(offlineData){
            var offlineDataObj = JSON.parse(offlineData);
            var keys = Object.keys(offlineDataObj);
            var interactiveVideoKeys = [];
            var analyticsAjaxCalls = [];
            var interactiveVideoQuestionAjaxCalls = [];
            for(var key in offlineDataObj){
                var keyArray = key.split("_");
                var activityId = keyArray[1];
                var activityType = keyArray[2];
                var analyticsIdServiceUrl = Skilltron.app.AppHelper.getServerUrl(_getApiMethodByActivityType(activityType, activityId));
                analyticsAjaxCalls.push(new Heuristix.AjaxCaller({
                    serviceUrl: analyticsIdServiceUrl,
                    isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    failSilentlyOffline: true
                }));
                if(parseInt(activityType) === Skilltron.model.Activity.ActivityTypes.VIDEO){
                    var interactiveVideoKey = String.format('{0}_{1}_{2}', activityId, activityType,"interactivequestionanswer");
                    interactiveVideoKeys = Object.keys(interactiveVideoKey);
                    var interactiveAnswerStringData = Skilltron.app.NativeAppHelper.getOfflineSyncData(interactiveVideoKey, "syncdata");
                    if(interactiveAnswerStringData){
                        var offlineAnswerData = JSON.parse(interactiveAnswerStringData);
                        for(var questionKey in offlineAnswerData){
                            var questionKeyArray = questionKey.split("_");
                            interactiveVideoQuestionAjaxCalls.push(new Heuristix.AjaxCaller({
                                serviceUrl: questionKeyArray[0],
                                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                                parameterString: offlineAnswerData[questionKey]
                            }));
                        }
                    }
                }
            }

            var totalProgressLength = analyticsAjaxCalls.length + interactiveVideoQuestionAjaxCalls.length;
            var notificationId = parseInt(Math.random() * 100000);
            Skilltron.app.NativeAppHelper.showToast("Syncing offline data to server");
            Skilltron.app.NativeAppHelper.initializeNotificationProgress("Syncing offline data to server", notificationId);
            Utils.executeInSequence(analyticsAjaxCalls, function (i, iterationCallback) {
                var analyticsAjaxCallsToPerform = analyticsAjaxCalls[i];
                analyticsAjaxCallsToPerform.callback = function (data) {
                    var currentKey = keys[i];
                    var serviceUrl = currentKey.split("_")[0];
                    var onlineActivityData = JSON.parse(data);
                    var analyticsData = JSON.parse(offlineDataObj[currentKey]);
                    analyticsData.analyticsId = onlineActivityData.analyticsId;
                    var parameterString = JSON.stringify(analyticsData);
                    var analyticsSyncAjaxHandler = new Heuristix.AjaxCaller({
                        serviceUrl: serviceUrl,
                        parameterString: parameterString,
                        failSilentlyOffline: true
                    });
                    analyticsSyncAjaxHandler.submitRequest({
                        successHandler:function () {
                            Skilltron.app.NativeAppHelper.removeKeyFromFile(currentKey, "syncdata");
                            var splittedCurrentKey = currentKey.split("_");
                            var activityId = parseInt(splittedCurrentKey[1]);
                            var activityType = parseInt(splittedCurrentKey[2]);
                            var analyticsIdServiceUrl = Skilltron.app.AppHelper.getServerUrl(_getApiMethodByActivityType(activityType, activityId));
                            var offlineSyncAnaylitcsData = new Heuristix.AjaxCaller({
                                serviceUrl: analyticsIdServiceUrl,
                                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                                failSilentlyOffline: true,
                                headers: [{name: "For-Offline-Use", value: "true"}],
                                callback:function () {
                                    Skilltron.app.NativeAppHelper.updateNotificationProgress("Syncing offline files to server", parseInt((i/totalProgressLength) * 100), notificationId);
                                    iterationCallback();
                                }
                            });
                            offlineSyncAnaylitcsData.submitRequest();
                        }
                    });
                }
                analyticsAjaxCallsToPerform.submitRequest();
            }, function () {
                if(interactiveVideoQuestionAjaxCalls.length > 0){
                    Utils.executeInSequence(interactiveVideoQuestionAjaxCalls, function (i, iterationCallback) {
                        var interactiveVideoQuestionAjaxRequest = interactiveVideoQuestionAjaxCalls[i];
                        var currentKey = interactiveVideoKeys[i];
                        interactiveVideoQuestionAjaxRequest.submitRequest({
                            successHandler:function () {
                                Skilltron.app.NativeAppHelper.removeKeyFromFile(currentKey, "syncdata");
                                Skilltron.app.NativeAppHelper.updateNotificationProgress("Syncing offline data to server", parseInt((i + analyticsAjaxCalls.length/totalProgressLength) * 100), notificationId);
                                iterationCallback();
                            }
                        })
                    }, function () {
                        Skilltron.app.NativeAppHelper.showToast("Offline files sync completed");
                        Skilltron.app.NativeAppHelper.completeNotificationProgress("Offline files sync completed",notificationId);
                        if(reload){
                            window.location.reload();
                        }

                    });
                }
                else if(reload){
                    Skilltron.app.NativeAppHelper.showToast("Offline files sync completed");
                    Skilltron.app.NativeAppHelper.completeNotificationProgress("Offline files sync completed",notificationId);
                    window.location.reload();
                }
                else{
                    Skilltron.app.NativeAppHelper.showToast("offline sync completed");
                    Skilltron.app.NativeAppHelper.completeNotificationProgress("Offline files sync completed",notificationId);
                }
            });
        }
        else if(reload){
            window.location.reload();
        }
    };

   var _getApiMethodByActivityType = function (activityType, activityId) {
        forceActivityTracking = false;
        switch (activityType) {
            case Skilltron.model.Activity.ActivityTypes.QUIZ:
                return "api/quiz/getQuizForParticipant/{0}".format(activityId);
            case Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD:
                return "api/activity/getDocumentActivityDetails/{0}/{1}".format(activityId, forceActivityTracking);
            case Skilltron.model.Activity.ActivityTypes.VIDEO:
                return "api/activity/getVideoActivityDetails/{0}/{1}?secure=true".format(activityId, forceActivityTracking);
            case Skilltron.model.Activity.ActivityTypes.WEBLINK:
            case Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO:
                return "api/activity/getActivityById/{0}/{1}".format(activityId, forceActivityTracking);
            default:
                return "api/activity/getActivityById/{0}/{1}".format(activityId, forceActivityTracking);
        }
    };
    return {
        persistData:_persistData,
        syncOfflineAnalyticsDataToOnline:_syncOfflineAnalyticsDataToOnline
    };

})();
Skilltron.app.NetworkListener.NetworkStatus ={
    Online:true,
    Offline:false
}

