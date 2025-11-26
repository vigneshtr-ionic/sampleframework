Utils.namespace("Skilltron.app");

Skilltron.app.NetworkListener = (function () {
    var _isNetworkAvailable = false;

    var _setNetworkStatus = function (status, reload) {
        _setAndProcessNetworkStatus(status, reload);
    };
    var _setAndProcessNetworkStatus = function (status, reload) {
        if(status){
            Skilltron.app.ConnectivityHelper.checkServerAccess(function () {
                _isNetworkAvailable = true;
                Skilltron.app.OfflinePersistanceManager.syncOfflineAnalyticsDataToOnline(reload === undefined ? true : reload);
            }, function () {
                _isNetworkAvailable = false;
            })
        }
        else{
            _isNetworkAvailable = false;
        }
    };

    var _getNetworkStatus = function () {
        return _isNetworkAvailable;
    }

    return {
        getNetworkStatus: _getNetworkStatus,
        setNetworkStatus: _setNetworkStatus,
        setAndProcessNetworkStatus:_setAndProcessNetworkStatus
    };

})();
Skilltron.app.NetworkListener.NetworkStatus ={
    Online:true,
    Offline:false
};

