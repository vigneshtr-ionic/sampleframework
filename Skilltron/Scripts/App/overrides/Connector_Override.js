Heuristix.CoreConnector.getStateID = function () {
    return Skilltron.app.StaticDataHelper.getDataFromCache("sid");
};

Heuristix.CoreConnector.checkServerAccess = Skilltron.app.ConnectivityHelper.checkServerAccess;

Heuristix.CoreConnector.retrievePersistedDataForUser = function (userName, key, fileName) {
    var data = null;
    if (!Skilltron.app.NativeAppHelper.isNativeApp()) {
        var appDataString = localStorage.getItem(S.BrowserStorageItems.LOCAL_STORAGE);
        if (appDataString && appDataString.length > 0) {
            var appData = JSON.parse(appDataString);
            data = appData[userName] ? appData[userName][key] : null;
        }
    } else {
        data = Skilltron.app.NativeAppHelper.getOfflineData(userName, key, fileName);
    }
    return data;
};

Heuristix.CoreConnector.persistDataForUser = function (userName, key, value, fileName) {
    if (!Skilltron.app.NativeAppHelper.isNativeApp()) {
        var appDataString = localStorage.getItem(S.BrowserStorageItems.LOCAL_STORAGE);
        var appData = (appDataString && appDataString.length > 0) ? JSON.parse(appDataString) : {};
        appData[userName] = appData[userName] || {};
        appData[userName][key] = value;
        localStorage.setItem(S.BrowserStorageItems.LOCAL_STORAGE, JSON.stringify(appData));
    } else {
        Skilltron.app.NativeAppHelper.writeOfflineData(userName, key, value, fileName);
    }
};

Heuristix.CoreConnector.logData = function (jsonData) {
    if (typeof window.Logger === "object") {
        window.Logger.logInfo(jsonData);
    }
};
