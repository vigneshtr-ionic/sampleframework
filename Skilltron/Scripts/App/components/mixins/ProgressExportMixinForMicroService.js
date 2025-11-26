Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ProgressExportMixinForMicroService = {

    notStartedCount : 0,
    getExcelExport: function (request, supportLog, logData, user,exportTokenUrl = null) {
        var me = this;
        me.notStartedCount = 0;
        this.setState({
            isDownloading: true
        });
        if (supportLog === true) {
            Logger.logInfo({
                dbPointer: user.dbPointer,
                logText: "Export Starting",
                host: window.location.host,
                level: "INFO",
                logSender: logData.logSender,
                userAgentString: navigator.userAgent,
                userName: user.userName,
                additionalData: {
                    serviceUrl: request.urlWithParams,
                    url: window.location.href,
                    reportLevel: logData.reportLevel,
                    reportPage: logData.reportPage
                }
            })
        }
        var startTime = new Date();
        Skilltron.app.AppHelper.fire("corporateflow:operationStart", S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingMessage"));
        var param = request.bodyParams;
        var getExcelReport = new Heuristix.AjaxCaller({
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            serviceUrl: request.urlWithParams,
            parameterString: JSON.stringify(param),
            callback: function (uploadResponse) {
                var result = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var parsedResult = JSON.parse(result);
                var errorMessage = parsedResult.errorMessage;
                if (errorMessage) {
                    me.setState({ isDownloading: false });
                    if (supportLog === true) {
                        var endTime = new Date();
                        Logger.logError({
                            dbPointer: user.dbPointer,
                            logText: "Export Error",
                            host: window.location.host,
                            level: JSON.stringify(parsedResult.errorMessage),
                            logSender: logData.logSender,
                            userAgentString: navigator.userAgent,
                            userName: user.userName,
                            timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                            additionalData: {                                
                                serviceUrl: request.urlWithParams,
                                url: window.location.href,
                                reportLevel: logData.reportLevel,
                                reportPage: logData.reportPage
                            }
                        })
                    }
                    Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.errorOnDownload")
                    });
                }
                else {
                    var exportProcessResponse = new Skilltron.model.ExportProcessResponse(parsedResult);
                    me.checkAndTrackExportStatus(exportProcessResponse, request.urlWithParams, supportLog, logData, user, startTime,exportTokenUrl);
                    if(!me.ProgressTimer)
                    {
                        me.ProgressTimer =  setTimeout(me.checkExportProgress.bind(me, parsedResult, request.urlWithParams, supportLog, logData, user, startTime,exportTokenUrl), 2000);
                    }
                }
            }
        });
        getExcelReport.submitRequest();
    },

    checkAndTrackExportStatus: function (exportProcessResponse, urlWithParams, supportLog, logData, user, startTime,exportTokenUrl) {
        switch (exportProcessResponse.exportStatus) {
            case Skilltron.model.ExportProcessResponse.ConversionStatus.COMPLETED:
                this.setState({ isDownloading: false });
                clearTimeout(this.ProgressTimer);
                this.ProgressTimer = null;
                if (supportLog === true) {
                    var endTime = new Date();
                    Logger.logInfo({
                        dbPointer: user.dbPointer,
                        logText: "Export Completed",
                        host: window.location.host,
                        level: "INFO",
                        logSender: logData.logSender,
                        userAgentString: navigator.userAgent,
                        userName: user.userName,
                        timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                        additionalData: {                            
                            serviceUrl: urlWithParams,
                            url: window.location.href,
                            reportLevel: logData.reportLevel,
                            reportPage: logData.reportPage
                        }
                    })
                }
                Skilltron.app.SimpleFileHelper.downloadUrlAsFile(exportProcessResponse.fileUrl);
                Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                break;
            case Skilltron.model.ExportProcessResponse.ConversionStatus.NOTSTARTED:
            case Skilltron.model.ExportProcessResponse.ConversionStatus.INPROGRESS:
                this.ProgressTimer = setTimeout(this.checkExportProgress.bind(this, exportProcessResponse, urlWithParams, supportLog, logData, user, startTime, exportTokenUrl), 2000);
                Skilltron.app.AppHelper.fire("corporateflow:operationStart", 
                    exportProcessResponse.exportStatus === Skilltron.model.ExportProcessResponse.ConversionStatus.NOTSTARTED 
                    ? S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.notStarted") 
                    : S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingInProgress"));
                break;
            case Skilltron.model.ExportProcessResponse.ConversionStatus.ERROR:
                var isExceedsOutOfRangeError = (exportProcessResponse.errorMessage === "Array dimensions exceeded supported range.") || (exportProcessResponse.errorMessage === "Row out of range") || (exportProcessResponse.errorMessage === "Insufficient memory to continue the execution of the program.");
                var errorMsg = isExceedsOutOfRangeError ? S.getLocaleText("common.rowOutOfRangeErrorMsg") : S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.errorOnDownload");
                this.setState({ isDownloading: false });
                Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: errorMsg
                });
                if (supportLog === true) {
                    var endTime = new Date();
                    Logger.logError({
                        dbPointer: user.dbPointer,
                        logText: exportProcessResponse.errorMessage,
                        host: window.location.host,
                        level: "INFO",
                        logSender: logData.logSender,
                        userAgentString: navigator.userAgent,
                        userName: user.userName,
                        timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                        additionalData: {
                            serviceUrl: urlWithParams,
                            url: window.location.href,
                            reportLevel: logData.reportLevel,
                            reportPage: logData.reportPage
                        }
                    })
                }
                break;
        }
    },

    checkExportProgress: function (conversionStatusRequest, urlWithParams, supportLog, logData, user, startTime,exportTokenUrl) {
        var me = this;
        const maxNoOfRetry = 5;
        
        var exportToken = "exportToken={0}".format(conversionStatusRequest.exportToken);
        var serviceUrl = "{0}?{1}".format(exportTokenUrl ? exportTokenUrl : Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getExportTokenStatus"), exportToken);
        var getExportStatusOperation = new Heuristix.AjaxCaller({
            serviceUrl: serviceUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify(conversionStatusRequest),
            callback: function (fileResponseMessage) {
                var responseMessage = JSON.parse(fileResponseMessage);
                var exportResponse = new Skilltron.model.ExportProcessResponse(JSON.parse(fileResponseMessage));

                if (exportResponse.exportStatus === Skilltron.model.ExportProcessResponse.ConversionStatus.NOTSTARTED) {
                    me.notStartedCount++;
                    //if consecutively we are getting not started means some unhandled error might have occured preventing inprogress 
                    if (me.notStartedCount >= maxNoOfRetry) {
                        me.setState({ isDownloading: false });
                        clearTimeout(me.ProgressTimer);
                        me.ProgressTimer = null;
                        Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportFailedToStart")
                        });
                        return;
                    }
                } else {
                    me.notStartedCount = 0;
                }
    
                if (exportResponse.exportStatus === 3 && exportResponse.fileUrl === "") {
                    me.setState({ isDownloading: false });
                    Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: responseMessage.statusMessage !== null ? responseMessage.statusMessage : S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.errorOnDownload")
                    });
                }
                else {
                    me.checkAndTrackExportStatus(exportResponse, urlWithParams, supportLog, logData, user, startTime);
                }
            }
        });
        getExportStatusOperation.submitRequest();
    }
};
