Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.LogglyMixin = {

    getInitialState: function () {
        return {
            logInfo: null,
            startTime: 0
        }
    },

    getDefaultLogInfo: function () {
        return {
            host: window.location.host,
            level: "INFO",
            userAgentString: navigator.userAgent
        }
    },

    logInitialTime: function (user, additionalLogInfo, isAddLog, additionalData) {
        isAddLog = !!isAddLog;
        var logInfo = Object.assign(this.getDefaultLogInfo(), {
            dbPointer: user.dbPointer,
            userName: user.userName,
        });
        logInfo = Object.assign(logInfo, additionalLogInfo);
        if (additionalData) {
            logInfo.additionalData = Object.assign(logInfo.additionalData || {}, additionalData)
        }
        this.setState({
            logInfo: logInfo,
            startTime: new Date()
        }, function () {
            isAddLog && this.addLog(this.state.logInfo);
        });
    },

    logLoadedTime: function (additionalLogInfo, additionalData) {
        if (this.state.logInfo) {
            var logInfo = Object.assign(this.state.logInfo, additionalLogInfo);
            logInfo.timeTaken = Math.round(((new Date() - this.state.startTime) / 1000) % 60 * 10) / 10;
            if (additionalData) {
                logInfo.additionalData = Object.assign(logInfo.additionalData || {}, additionalData)
            }
            this.addLog(this.state.logInfo);
            this.setState({
                logInfo: this.getDefaultLogInfo(),
                startTime: 0
            });
        }
    },

    addLog: function (logInfo) {
        Logger.logInfo(logInfo);
    }
};

