import React, {Component} from "react";

const withExportExcel = (WrapperComponent) => {

    class ExportExcel extends Component {

        constructor(props) {
            super(props);
            this.state = {
                isDownloading: false
            }
        }

        showExportProgress = () => {
            Skilltron.app.AppHelper.fire("corporateflow:operationStart", S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingMessage"));
        };

        hideExportProgress = () => {
            Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
        }

        onDownloadFailed = (statusMessage = null) => {
            this.setState({isDownloading: false});
            this.hideExportProgress();
            Skilltron.app.AppHelper.showUserAlert({
                messageText: statusMessage || S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.errorOnDownload")
            });
        }

        downloadExcelReport = (methodName, request) => {
            this.setState({
                isDownloading: true
            }, () => {
                this.showExportProgress();
                const params = {
                    methodName: methodName,
                    request: JSON.stringify(request)
                }
                this.initiateExcelDownload(params);
            })
        }

        initiateExcelDownload = (params) => {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/process/initiateProcess"),
                parameterString: JSON.stringify(params),
                callback: (uploadResponse) => {
                    const result = uploadResponse?.target?.responseText || uploadResponse;
                    const parsedResult = JSON.parse(result);
                    if (parsedResult?.exceptionMessage) {
                        this.onDownloadFailed();
                    } else {
                        const exportResponse = JSON.parse(parsedResult);
                        const exportProcessResponse = new Skilltron.model.ExportProcessResponse(exportResponse);
                        this.checkAndTrackExportStatus(exportProcessResponse);
                        setTimeout(() => {
                            this.checkExportProgress(exportResponse)
                        }, 2000);
                    }
                }
            }).submitRequest();
        }

        checkAndTrackExportStatus = (exportProcessResponse) => {
            switch (exportProcessResponse.exportStatus) {
                case Skilltron.model.ExportProcessResponse.ConversionStatus.COMPLETED: {
                    this.setState({
                        isDownloading: false
                    }, () => {
                        Skilltron.app.SimpleFileHelper.downloadUrlAsFile(exportProcessResponse.fileUrl);
                        this.hideExportProgress();
                    });
                    break;
                }
                case Skilltron.model.ExportProcessResponse.ConversionStatus.INPROGRESS: {
                    this.showExportProgress();
                    setTimeout(() => {
                        this.checkExportProgress(exportProcessResponse)
                    }, 2000);
                    break;
                }
                case Skilltron.model.ExportProcessResponse.ConversionStatus.ERROR: {
                    this.onDownloadFailed();
                    break;
                }
            }
        }

        checkExportProgress = (conversionStatusRequest) => {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/process/getStatus"),
                parameterString: JSON.stringify(conversionStatusRequest),
                callback: (fileResponseMessage) => {
                    const responseMessage = JSON.parse(fileResponseMessage);
                    const exportResponse = new Skilltron.model.ExportProcessResponse(JSON.parse(fileResponseMessage));
                    if (exportResponse.exportStatus === 3 && exportResponse.fileUrl === "") {
                        this.onDownloadFailed(responseMessage.statusMessage);
                    } else {
                        this.checkAndTrackExportStatus(exportResponse);
                    }
                }
            }).submitRequest();
        }

        render() {
            return <WrapperComponent
                {...this.props}
                isDownloading={this.state.isDownloading}
                downloadExcelReport={this.downloadExcelReport}/>
        }
    }

    return ExportExcel;
}

export default withExportExcel;
