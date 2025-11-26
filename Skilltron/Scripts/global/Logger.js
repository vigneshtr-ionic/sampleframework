
(function (window) {
    //constructor
    Logger = function (module, defaultInfo) {
        defaultInfo = defaultInfo || {};
        if (!module) {
            throw 'Module is required for logging';
        }

        //set some default settings 
        this.defaultInfo = {
            'module': module,
            'host': window.location.hostname,
            'url': window.location.href,
            'userAgentString': navigator.userAgent
        };
        Utils.extend(this.defaultInfo, defaultInfo);
        try {
            this._LTracker = _LTracker;
        } catch (e1) {
            if (e1.name == "ReferenceError") {
                try {
                    this._LTracker = parent._LTracker;
                } catch (e2) {
                    if (e2.name == "ReferenceError") {
                        try {
                            this._LTracker = top._LTracker;
                        } catch (e3) {
                            console.error('failed to get referrence of loggly..', [e1, e2, e3]);
                        }
                    }
                }
            }
        }
        this._LTracker = this._LTracker || [];
        this._LTracker.push({ 'logglyKey': 'f5fa4456-744d-487f-a919-b6f8d3f7332a' ,'tag' :"disprzweb"});
    };

    //prototype methods
    Logger.prototype = {
        _log: function (jsonLog) {
            return; // Since we are moving to highlight, this is no longer required.
            try {
                jsonLog = jsonLog || {};
                Utils.extendIf(jsonLog, this.defaultInfo);
                var now = new Date();
                jsonLog['timestampUTC'] = now.toUTCString();
                jsonLog['timestampLocal'] = now.toString();
                this._LTracker.push(jsonLog);
                //UnioLogger.logMessage(jsonLog);
            } catch (e) {
                console.error('error posting logs', [jsonLog, e]);
            }
        },

        //public methods

        logInfo: function (jsonLog) {
            jsonLog = jsonLog || {};
            jsonLog['level'] = 'INFO';
            // this._log(jsonLog);
        },
        logWarning: function (jsonLog) {
            jsonLog = jsonLog || {};
            jsonLog['level'] = 'WARNING';
            // this._log(jsonLog);
        },
        logError: function (jsonLog) {
            jsonLog = jsonLog || {};
            jsonLog['level'] = 'ERROR';
            // this._log(jsonLog);
        },
        updateDefaultInfo: function (defaultInfo) {
            defaultInfo = defaultInfo || {};
            Utils.extend(this.defaultInfo, defaultInfo);
        },
        logLoadComplete: function (jsonLog) {
            try {
                jsonLog = jsonLog || {};
                var perf = window.performance;
                var endTime = new Date().getTime();
                var startTime = 0;

                try {
                    startTime = _LPageLoadStartTime;
                } catch (e) {
                    console.warn('Reference of page load start time variable is undefined');
                }

                if (!!perf && !!perf.timing && !!perf.timing.navigationStart) {
                    startTime = perf.timing.navigationStart;
                    endTime = Math.max(perf.timing.loadEventStart, endTime);
                }
                var pageLoadTime = endTime - startTime;
                Utils.extend(jsonLog, {
                    'event': 'loadComplete',
                    'duration': pageLoadTime,
                    'units': 'milliseconds'
                });
                this.logInfo(jsonLog);
            } catch (e) {
                console.error('error logging load complete', e);
            }
        }
    };
    window.Logger = new Logger('ROOT');
})(window);
