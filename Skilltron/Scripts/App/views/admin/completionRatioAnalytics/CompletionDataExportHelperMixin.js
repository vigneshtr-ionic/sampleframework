/**
 * Created by ragu on 14-02-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin.admin");

SkilltronUI.mixin.admin.CompletionDataExportHelperMixin = {

    getInitialState: function () {
        return {
            isDownloading: false
        };
    },

    exportFeedbackDetails: function (columns, rows, sortBycolumn, workSheetName, summary, supportLog, logData, user) {
        this.setState({isDownloading: true});
        Skilltron.app.AppHelper.fire("corporateflow:operationStart", S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingMessage"));
        var tableRows = [], excelColumns = [], completionLevelIndex = null, completionRatioIndex = null;
        columns.forEach(function (column, index) {
            excelColumns.push({
                fieldName: column.key,
                fieldDisplayName: column.name
            });
            if(column.name && column.name.toLowerCase() == "completion level"){
                completionLevelIndex = index;
            }
            if(column.name && column.name.toLowerCase() == "completion ratio"){
                completionRatioIndex = index;
            }
        });
        rows.forEach(function (rowData) {
            rowData[sortBycolumn] = rowData[sortBycolumn] === null ? '' : rowData[sortBycolumn];
        });

        rows.forEach(function (tableRow) {
            var rowData = {};
            Object.keys(tableRow).forEach(function (key) {
                var tableRowData = tableRow[key];
                if ((typeof tableRowData) !== "object") {
                    (rowData[key] = tableRowData)
                    if ((completionLevelIndex && key == excelColumns[completionLevelIndex].fieldName) || (completionRatioIndex && key == excelColumns[completionRatioIndex].fieldName)){
                        rowData[key] = tableRowData + " %";
                        if(!tableRowData){
                            rowData[key] = "0 %";
                        }
                    }
                    if(tableRowData === ""){
                        rowData[key] = "-";
                    }
                }
            });
            tableRows.push(rowData)
        });

        var exportRequest = {
            excelFields: excelColumns,
            data: tableRows.sort(function (field1, field2) {
                var nameA = field1[sortBycolumn].toUpperCase();
                var nameB = field2[sortBycolumn].toUpperCase();
                if (nameA < nameB) {
                    return -1;
                }
                if (nameA > nameB) {
                    return 1;
                }
                return 0;
            }),
            workSheetName: workSheetName,
            summary:summary
        };
        this.exportToExcel(exportRequest, workSheetName, supportLog, logData, user);
    },

    exportToExcel: function (exportRequest, workSheetName, supportLog, logData, user) {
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
                    serviceUrl: "",
                    url: window.location.href,
                    reportLevel: logData.reportLevel,
                    reportPage: logData.reportPage
                }
            })
            var startTime = new Date();
        }
        var me = this, exportFeedbackDetailsRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/user/exportDataToExcel"
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            suppressEvents: true,
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format(
                    workSheetName,
                    Skilltron.app.SimpleFileHelper.getTimestampForFileExport()
                );
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(
                    fileData,
                    fileName,
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                );
                me.setState({isDownloading: false});
                Skilltron.app.AppHelper.fire("corporateflow:operationEnd");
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
                            serviceUrl: "",
                            url: window.location.href,
                            reportLevel: logData.reportLevel,
                            reportPage: logData.reportPage
                        }
                    })
                }
            }
        });

        exportFeedbackDetailsRequest.submitRequest({responseType: "arraybuffer"});
    }

};
