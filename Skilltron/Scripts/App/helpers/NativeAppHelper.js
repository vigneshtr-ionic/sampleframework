/**
 * Created by ragu on 31-01-2017.
 */
Utils.namespace("Skilltron.app");

Skilltron.app.NativeAppHelper = (function () {
    var _iOSiframe = null;

    var _isiOSApp = function () {
        var iosUser = false;
        var iosUserAgent = localStorage.getItem("UserAgent");
        if (iosUserAgent !== null) {
            iosUser = iosUserAgent.indexOf("iosWebview") !== -1;
        }
        return iosUser || (/iosWebview/.test(navigator.userAgent));
    };

    var _isAndroidApp = function () {
        return _isNativeApp() && !_isiOSApp();
    };

    var _init = function () {
        if (_isiOSApp() && _iOSiframe === null) {
            _iOSiframe = document.createElement("iframe");
            _iOSiframe.id = "ios-agent-iframe";
            _iOSiframe.style.display = "none";
            document.documentElement.appendChild(_iOSiframe);
        }
    };

    var _isNativeApp = function () {
        var nativeAppFlag = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.NATIVE_APP_FLAG);
        return (nativeAppFlag == "true");
    };

    var _updateFileDownloadProgress = function (progressText) {
        Skilltron.app.AppHelper.showLoadingMask({text: progressText});
    };

    var _signalLessonDownloadCompletion = function (value) {
        Skilltron.app.AppHelper.fire("eduflow:lessonContentDownloaded", value);
    };

    var _signalLessonDownloadFailure = function (value) {
        Skilltron.app.AppHelper.fire("eduflow:lessonContentDownloadFailed", value);
    };

    var _signalModuleDownloadCompletion = function (value) {
        Skilltron.app.AppHelper.fire("corporateflow:moduleContentDownloaded", value);
    };

    var _signalModuleDownloadFailure = function (value) {
        Skilltron.app.AppHelper.fire("corporateflow:moduleContentDownloadFailed", value);
    };
    //Parameters: id = Lesson Id or Module Id, downloadItemName = name of the lesson or module
    var _persistFilesToDevice = function (id, filesList, downloadItemName, cumulativeFileSize, successCallback, failureCallback) {
        if (typeof NativePlatformAdapter !== "undefined") {
            if (_isiOSApp()) {
                // Add code for iOS - makeModuleOffline
            } else {
                NativePlatformAdapter.makeModuleOffline(id, JSON.stringify(filesList), downloadItemName, parseFloat(cumulativeFileSize),
                    successCallback, failureCallback, true);
            }
        }
    };

    var _getOfflineData = function (userName, key) {
        if (typeof NativePlatformAdapter !== "undefined") {
            if (_isiOSApp()) {
                // Add code for iOS - getOfflineData
            } else {
                return NativePlatformAdapter.getOfflineData(userName, key);
            }
        }
    };
    var _getOfflineSyncData = function (key, fileName) {
        if (typeof NativePlatformAdapter !== "undefined") {
            if (_isiOSApp()) {
                // Add code for iOS - getOfflineData
            } else {
                return NativePlatformAdapter.getOfflineSyncData("", key, fileName);
            }
        }
    };
    var _removeKeyFromFile = function (key, fileName) {
        if (typeof NativePlatformAdapter !== "undefined") {
            if (_isiOSApp()) {
                // Add code for iOS - getOfflineData
            } else {
                return NativePlatformAdapter.removeKeyFromFileAfterSyncToOnline("", key, fileName);
            }
        }
    };
    var _writeOfflineData = function (userName, key, String, fileName) {
        if (typeof NativePlatformAdapter !== "undefined") {
            if (_isiOSApp()) {
                // Add code for iOS - storeOfflineData
            } else {
                if (fileName) {
                    NativePlatformAdapter.storeOfflineData(userName, key, String, fileName);
                }
                else {
                    NativePlatformAdapter.storeOfflineData(userName, key, String);
                }
            }
        }
    };

    var _showToast = function (message) {
        if (_isiOSApp()) {

        }
        else {
            NativePlatformAdapter.showToast(message);
        }
    };
    var _initializeNotificationProgress = function (message, id) {
        if (_isiOSApp()) {

        }
        else {
            NativePlatformAdapter.intializeNotificationProgress(message, id);
        }
    };
    var _updateNotificationProgress = function (message, value, id) {
        if (_isiOSApp()) {

        }
        else {
            NativePlatformAdapter.updateNotificationProgress(message, value, id);
        }
    };
    var _completeNotificationProgress = function (message, id) {
        if (_isiOSApp()) {

        }
        else {
            NativePlatformAdapter.completeNotificationProgress(message, id);
        }
    };
    var _openUrl = function (url, isK12Segment) {
        var liveObject = {"liveURL": url};
        if (_isiOSApp()) {
            callSwift("openLiveURL", liveObject);
            //_iOSiframe.setAttribute("src", "skilltron://openLiveURL?"+ serialize(liveObject));
        } else {
            if (isK12Segment) {
                NativePlatformAdapter.loadLiveSessionUrl(url);
            }
            else {
                window.open(url, '_blank');
            }
        }
    };

    var _downloadResourceContent = function (resourceUrl,fileName) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: "Downloading.. Please wait..!"
        });
        var obj;
        if (_isiOS11()) {
            if(typeof fileName !== "undefined" && fileName !== "")
            {
                obj = {resourceUrl: resourceUrl,fileName:fileName};
                callSwift("downloadBlobResource", obj);
            }
            else {
                obj = {resourceUrl: resourceUrl};
                callSwift("downloadResource", obj);
            }
        }
        else if (Heuristix.support.os.android) {
            window.open(resourceUrl);
        }
    };


    var callSwift = function (methodName, parameterMap) {
        var url = "skilltron://" + methodName + "?" + serialize(parameterMap);
        if (_iOSiframe !== null) {
            _iOSiframe.setAttribute("src", url);
        }
    };


    var _signalUserAuthToNativePlatform = function (authenticatedUser) {
        var obj = {
            userName: authenticatedUser.userName,
            password: authenticatedUser.password
        };
        var userRef = Skilltron.app.AppHelper.encodeTo64(JSON.stringify(obj));
        if (_isNativeApp()) {
            if (_isiOSApp()) {
                var message = {
                    userRef: userRef
                };
                callSwift("storeUserInfo", message);
            }
            else {
                if (typeof NativePlatformAdapter !== "undefined" &&
                    typeof NativePlatformAdapter.storeAuthenticatedUserReference === "function") {
                    NativePlatformAdapter.storeAuthenticatedUserReference(userRef);
                }
            }
        }
    };

    var _signalUserLogoutToNativePlatform = function (authenticatedUser) {
        if (_isNativeApp()) {
            if (_isiOSApp()) {
                callSwift("removeUserInfo", "");
            }
            else {
                if (typeof NativePlatformAdapter !== "undefined" &&
                    typeof NativePlatformAdapter.removeAuthenticatedUserReference === "function") {
                    NativePlatformAdapter.removeAuthenticatedUserReference();
                }
            }
        }
    };

    var _setNetworkStatus = function (isNetworkConnected) {
        Skilltron.app.NetworkListener.setNetworkStatus(isNetworkConnected);
    };
    var serialize = function (obj) {
        var str = [];
        for (var p in obj) {
            if (obj.hasOwnProperty(p)) {
                str.push(encodeURIComponent(p) + "=" + encodeURIComponent(obj[p]));
            }
        }
        return str.join("&");
    };

    var _resetServerUrl = function (serverUrl) {
        if (_isiOSApp()) {
            var instanceURL = {"productInstance": serverUrl};
            callSwift("resetProductInstance", instanceURL);
        } else {
            if (typeof NativePlatformAdapter !== "undefined") {
                NativePlatformAdapter.resetServerUrl(serverUrl);
            }
        }
    };

    var _showAppPreferencesMenu = function () {
        if (!_isiOSApp()) {
            if (typeof NativePlatformAdapter !== "undefined") {
                NativePlatformAdapter.showAppPreferencesMenu();
            }
        }
    };


    var _isiOS11 = function () {
        if (_isiOSApp()) {
            var userAgentDetect = livedetect.parse(navigator.userAgent);
            if (userAgentDetect.os.major >= 11) {
                return true;
            }
        }
        return false;
    };

    return {
        init: _init,
        iOSiframe: _iOSiframe,
        isNativeApp: _isNativeApp,
        isiOSApp: _isiOSApp,
        isiOS11: _isiOS11,
        resetServerUrl: _resetServerUrl,
        showAppPreferencesMenu: _showAppPreferencesMenu,
        persistFilesToDevice: _persistFilesToDevice,
        updateFileDownloadProgress: _updateFileDownloadProgress,
        getOfflineData: _getOfflineData,
        writeOfflineData: _writeOfflineData,
        showToast: _showToast,
        openUrl: _openUrl,
        isAndroidApp: _isAndroidApp,
        setNetworkStatus: _setNetworkStatus,
        downloadResourceContent: _downloadResourceContent,
        signalLessonDownloadCompletion: _signalLessonDownloadCompletion,
        signalLessonDownloadFailure: _signalLessonDownloadFailure,
        signalModuleDownloadCompletion: _signalModuleDownloadCompletion,
        signalModuleDownloadFailure: _signalModuleDownloadFailure,
        signalUserAuthToNativePlatform: _signalUserAuthToNativePlatform,
        getOfflineSyncData: _getOfflineSyncData,
        removeKeyFromFile: _removeKeyFromFile,
        signalUserLogoutToNativePlatform: _signalUserLogoutToNativePlatform,
        initializeNotificationProgress: _initializeNotificationProgress,
        updateNotificationProgress: _updateNotificationProgress,
        completeNotificationProgress: _completeNotificationProgress
    };
})();

module.exports = Skilltron.app.NativeAppHelper;