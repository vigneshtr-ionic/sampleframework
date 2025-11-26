Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ILTCustomValidationMixin = {

    getInitialState: function () {
        return {
            showValidationAlert: false,
            customValidationErrorObject: {}
        };
    },

    renderValidationConfirmationAlert: function () {
        var alert = "", alertCls = "";
        if (this.state.showValidationAlert) {
            var messageText = <div className={"alert-message"}>
                {this.state.customValidationErrorObject.errorMessage}
            </div>;
            var remainingOfOverlaps = (this.state.learnersToAdd.length - this.state.customValidationErrorObject.bannedUserIds.length);
            alertCls = (remainingOfOverlaps > 0) ? " three-button" : "";
            var remainingText = (remainingOfOverlaps > 0) ? S.getLocaleText("skillDetailedView.creation.enrollremaining").format(remainingOfOverlaps) : "";
            var learnerText = (this.state.customValidationErrorObject.bannedUserIds.length === 1) ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners");
            var yesBtnTxt = S.getLocaleText("skillDetailedView.creation.downloadcustomErrorMessage").format(this.state.customValidationErrorObject.bannedUserIds.length, learnerText);

            alert = <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay batch-overlap-overlay"}>
                <SkilltronUI.util.UserConfirmationAlert ctrCls={"batch-operation-confirmation " + alertCls}
                                                        messageText={messageText}
                                                        noButtonText={remainingText}
                                                        displayIcon={false}
                                                        yesButtonText={yesBtnTxt}
                                                        displayAbortButton={true}
                                                        displayNoButton={remainingOfOverlaps > 0}
                                                        abortButtonText={S.getLocaleText("common.cancelButton")}
                                                        onAbort={this.hideValidationConfirmation}
                                                        onCancel={this.removeUnApprovedUsersAndEnroll}
                                                        onSubmit={this.downloadValidationExcel}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return alert;
    },

    hideValidationConfirmation: function () {
        this.setState({
            showValidationAlert: false,
            validationRecords: []
        });
    },

    downloadValidationExcel: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingInProgress")
        });

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(this.state.customValidationErrorObject.excelDto)),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("Schedule-validation-records", moment().format('YYYY-MM-DD'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.hideValidationConfirmation();
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },
};
