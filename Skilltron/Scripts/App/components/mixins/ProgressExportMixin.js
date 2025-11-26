Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ProgressExportMixin = {

    getExcelExport: function (methodName, request) {
        var me = this;
        this.setState({
            isDownloading: true
        });
        Skilltron.app.AppHelper.fire("corporateflow:operationStart", S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingMessage"));
        var param = {
            methodName: methodName,
            request:JSON.stringify(request)
        }
        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl:  Skilltron.app.AppHelper.getServerUrl("api/process/initiateProcess"),
            parameterString:JSON.stringify(param),
            callback: function (uploadResponse) {
                var result = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var parsedResult = JSON.parse(result);
                if (parsedResult.exceptionMessage) {
                    me.setState({isDownloading: false});
                    Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.errorOnDownload")
                    });
                }
                else{
                    var exportResponse = JSON.parse(parsedResult),
                        exportProcessResponse = new Skilltron.model.ExportProcessResponse(exportResponse);
                    me.checkAndTrackExportStatus(exportProcessResponse);
                    setTimeout(me.checkExportProgress.bind(me, exportResponse), 2000);
                }
            }
        });
        getExcelReport.submitRequest();
    },

    checkAndTrackExportStatus:function (exportProcessResponse) {
        switch (exportProcessResponse.exportStatus){
            case Skilltron.model.ExportProcessResponse.ConversionStatus.COMPLETED:
                this.setState({isDownloading: false});
                Skilltron.app.SimpleFileHelper.downloadUrlAsFile(exportProcessResponse.fileUrl);
                Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                break;
            case Skilltron.model.ExportProcessResponse.ConversionStatus.INPROGRESS:
                setTimeout(this.checkExportProgress.bind(this, exportProcessResponse), 2000);
                Skilltron.app.AppHelper.fire("corporateflow:operationStart", S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingInProgress"));
                break;
            case Skilltron.model.ExportProcessResponse.ConversionStatus.ERROR:
                const isOutOfRangeError = exportProcessResponse.errorMessage.toLowerCase() === 'row out of range';
                const errorMessage = isOutOfRangeError ? 
                    S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.errorOnOutOfRange") :
                    S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.errorOnDownload");
                this.setState({isDownloading: false});
                Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: errorMessage,
                });
                break;
            case Skilltron.model.ExportProcessResponse.ConversionStatus.OUTOFRANGE:
                this.setState({isDownloading: false});
                Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.errorOnOutOfRange")
                });
                break;
        }
    },

    checkExportProgress: function (conversionStatusRequest) {
        var me =this;
        var getExportStatusOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/process/getStatus"),
            parameterString: JSON.stringify(conversionStatusRequest),
            callback: function (fileResponseMessage) {
                var responseMessage = JSON.parse(fileResponseMessage);
                var exportResponse = new Skilltron.model.ExportProcessResponse(JSON.parse(fileResponseMessage));
                if (exportResponse.exportStatus === 3 && exportResponse.fileUrl === "") {
                    me.setState({isDownloading: false});
                    Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: responseMessage.statusMessage !== null ? responseMessage.statusMessage : S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.errorOnDownload")
                    });
                }
                else {
                    me.checkAndTrackExportStatus(exportResponse);
                }
            }
        });
        getExportStatusOperation.submitRequest();
    }
};
