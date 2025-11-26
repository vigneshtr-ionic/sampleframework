Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ClassroomBatchoverlapMixin = {

    getInitialState: function () {
        return {
            showOverlapConfirmation: false,
            overlapRecords: []
        };
    },

    renderOverlapConfirmationAlert: function () {
        var alert = "";
        if (this.state.showOverlapConfirmation) {
            var uniqueUsers = [];
            this.state.overlapRecords.forEach(function (record) {
                if (!uniqueUsers.contains(record.userId)) {
                    uniqueUsers.push(record.userId);
                }
            });
            var messageText = <div className={"alert-message"}>
                {S.getLocaleText("skillDetailedView.creation.batchoverlapalertmessage").format(uniqueUsers.length)}
                <a onClick={this.downloadOverlapExcel}>{S.getLocaleText("common.here")}</a>
                {S.getLocaleText("skillDetailedView.creation.overlapconfirmation")}
            </div>;
            var remainingOfOverlaps = (this.state.learnersToAdd.length - uniqueUsers.length);
            var remainingText = (remainingOfOverlaps > 0) ? S.getLocaleText("skillDetailedView.creation.enrollremaining").format(remainingOfOverlaps) : "";

            alert = <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay batch-overlap-overlay"}>
                <SkilltronUI.util.UserConfirmationAlert ctrCls={"batch-operation-confirmation"}
                                                        messageText={messageText}
                                                        noButtonText={remainingText}
                                                        displayIcon={false}
                                                        yesButtonText={S.getLocaleText("skillDetailedView.creation.enrollall")}
                                                        displayAbortButton={true}
                                                        displayNoButton={remainingOfOverlaps > 0}
                                                        abortButtonText={S.getLocaleText("common.cancelButton")}
                                                        onAbort={this.hideOverlapConfirmation}
                                                        onCancel={this.removeOverlapsAndEnroll}
                                                        onSubmit={this.enrollAll}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return alert;
    },

    hideOverlapConfirmation: function () {
        this.setState({
            showOverlapConfirmation: false,
            overlapRecords: []
        });
    },

    downloadOverlapExcel: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingInProgress")
        });
        var excelColumns = [
            {
                fieldName: 'userName',
                fieldDisplayName: S.getLocaleText("common.userName")
            },
            {
                fieldName: 'userFullName',
                fieldDisplayName: S.getLocaleText("common.userFullName")
            },
            {
                fieldName: 'moduleName',
                fieldDisplayName: S.getLocaleText("analyticsView.completionRatioAnalytics.ModuleName")
            },
            {
                fieldName: 'batchName',
                fieldDisplayName: S.getLocaleText("skillDetailedView.creation.batchNamePlaceholder")
            },
            {
                fieldName: 'batchStartDate',
                fieldDisplayName: S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionStartPlaceHolder")
            },
            {
                fieldName: 'batchEndDate',
                fieldDisplayName: S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionEndPlaceHolder")
            }];

        this.props.user.organizationalMetaDataFields.forEach(function (udfColumn) {
            excelColumns.push({
                fieldName: udfColumn.fieldName,
                fieldDisplayName: udfColumn.fieldName
            });
        });

        var data = this.state.overlapRecords.map(function (item) {
            item.batchStartDate = moment(item.batchStartDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            item.batchEndDate = moment(item.batchEndDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            var userData = {};
            excelColumns.forEach(function (user) {
                userData[user.fieldName] = item[user.fieldName]
            });
            return userData;
        }, this);
        var params = {
            excelFields: excelColumns,
            data: data,
            workSheetName: "Schedule-conflict-records"
        };        

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(params)),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("Schedule-conflict-records", moment().format('YYYY-MM-DD'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },
};