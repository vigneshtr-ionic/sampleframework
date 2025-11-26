Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.ActivityAnalyticsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        moduleId: React.PropTypes.number,
        activityId: React.PropTypes.number,
        activity: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        onBack: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onBack: Utils.emptyFn,
            ctrCls: ""
        }
    },

    getInitialState: function () {
        return {
            analyticsData: null,
            userUdfFields: [],
            isDownloading: false
        };
    },

    componentDidMount: function () {
        this.getActivityAnalytics();
    },

    getActivityAnalytics: function () {
        var me = this;
        var getAnalyticsDataOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getActivityAnalytics/{0}/{1}".format(this.props.moduleId, this.props.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                me.setState({
                    analyticsData: response,
                    loadingState: (response.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                }, function () {
                    me.getUserDefinedFieldsOfUsers();
                });
            }
        });
        getAnalyticsDataOperation.submitRequest();
    },

    getUserDefinedFieldsOfUsers: function () {
        var userIdCollection = this.state.analyticsData.map(function (analytics) {
            return analytics.userId;
        });

        var me = this;
        var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
            parameterString: JSON.stringify(userIdCollection),
            callback: function (response) {
                me.setState({
                    userUdfFields: JSON.parse(response)
                });
            }
        });
        getUserDefinedFieldsOfUsersOperation.submitRequest();
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView
            ctrCls={"flashcard-activity empty-data empty-buzz-ctr " + this.props.ctrCls}
            iconCls="icon-module2"
            displayMsg={"Fething analytics report..."}/>;
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView
            ctrCls={"flashcard-activity empty-data empty-buzz-ctr " + this.props.ctrCls}
            iconCls="icon-module2"
            displayMsg={"No data to show"}/>;
    },

    showData: function () {
        var analyticsData = this.state.analyticsData;
        var completedUsers = analyticsData.filter(function (user) {
            return user.isCompleted;
        });
        var completedReport = "";
        if (completedUsers.length > 0) {
            completedReport = <div className={"report completed"}>
                <div className={"report-title"}>{"Completed Users"}</div>
                {this.renderReportTable(1, completedUsers)}
            </div>
        }
        var startedUsers = analyticsData.filter(function (user) {
            return !user.isCompleted && user.lastAccessed !== "";
        });
        var startedReport = "";
        if (startedUsers.length > 0) {
            startedReport = <div className={"report started"}>
                <div className={"report-title"}>{"Started Users"}</div>
                {this.renderReportTable(2, startedUsers)}
            </div>
        }
        var notStartedUsers = analyticsData.filter(function (user) {
            return user.lastAccessed === "";
        });
        var notStartedReport = "";
        if (notStartedUsers.length > 0) {
            notStartedReport = <div className={"report not-started"}>
                <div className={"report-title"}>{"Not Started Users"}</div>
                {this.renderReportTable(3, notStartedUsers)}
            </div>
        }
        return <div className={"col-xs-8 col-xs-offset-2 flashcard-activity empty-data flashcard-analytics-record"}>
            <div className={"reports"}>
                {completedReport}
                {startedReport}
                {notStartedReport}
            </div>
            <div className={"button-container"}>
                <AppButton buttonCls="secondary-button" buttonIconCls="icon-previous"
                           buttonLabel={S.getLocaleText("common.goBack")}
                           clickHandler={this.props.onBack}/>
                <AppButton buttonCls="action" buttonIconCls="icon-download"
                           buttonLabel={(!this.state.isDownloading) ? S.getLocaleText("common.export") : "Exporting..."}
                           disabled={(this.state.userUdfFields.length === 0 || this.state.isDownloading)}
                           clickHandler={this.exportToExcel}/>
            </div>
        </div>
    },

    renderReportTable: function (reportType, data) {

        var secondsToHoursAndMinutes = function (d) {
            var h = Math.floor(d / 3600);
            var m = Math.floor(d % 3600 / 60);
            var s = Math.floor(d % 3600 % 60);

            var hDisplay = h > 0 ? h + (h === 1 ? " hr : " : " hrs : ") : "";
            var mDisplay = m > 0 ? m + (m === 1 ? " min : " : " mins : ") : "";
            var sDisplay = s > 0 ? s + (s === 1 ? " sec" : " secs") : "";
            return hDisplay + mDisplay + sDisplay;
        };

        var columns = [
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "col-sm-2 col-xs-3",
                sortable: false,
                searchable: false,
                filterable: false
            },
            {
                key: "userFullName",
                name: S.getLocaleText("common.userFullName"),
                cls: "col-sm-4 col-xs-4",
                sortable: false,
                searchable: false,
                filterable: false,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                }
            }];

        if (reportType === 1) {
            columns = columns.concat([
                {
                    key: "completedOn",
                    name: "Completed On",
                    cls: "col-sm-3 col-xs-3",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    renderer: function (data) {
                        return "{0}".format(moment(data.completedOn).format("D MMM, Y"));
                    }
                },
                {
                    key: "timeSpent",
                    name: "Time Spent",
                    cls: "col-sm-2 col-xs-3",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    renderer: function (data) {
                        return secondsToHoursAndMinutes(data.timeSpent);
                    }
                }]);
        }
        else if (reportType === 2) {
            columns = columns.concat([
                {
                    key: "lastAccessed",
                    name: "Last Accessed On",
                    cls: "col-sm-3 col-xs-3",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    renderer: function (data) {
                        return "{0}".format(moment(data.lastAccessed).format("D MMM, Y"));
                    }
                },
                {
                    key: "timeSpent",
                    name: "Time Spent",
                    cls: "col-sm-2 col-xs-3",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    renderer: function (data) {
                        return secondsToHoursAndMinutes(data.timeSpent);
                    }
                }]);
        }

        return <SkilltronUI.util.SearchWidget
            nonSelectable={true}
            rowsData={data}
            columns={columns}
            identifierColumn="userId"
            ctrCls={"av-report-search-widget col-xs-12"}
            editable={false}
            deletable={false}
            hideBottomButtons={true}
            searchable={false}
        />;
    },

    exportToExcel: function () {
        var excelColumns = [
            {
                fieldName: 'userName',
                fieldDisplayName: "User ID"
            },
            {
                fieldName: 'userFullName',
                fieldDisplayName: "User Name"
            },
            {
                fieldName: 'completedOn',
                fieldDisplayName: "Completed/Last Accessed"
            },
            {
                fieldName: 'timeSpent',
                fieldDisplayName: "Time Spent"
            },
            {
                fieldName: 'status',
                fieldDisplayName: "Status"
            }];

        this.getUdfColumns().forEach(function (udfColumn) {
            excelColumns.push({fieldName: udfColumn, fieldDisplayName: udfColumn.replace("_", " ").toUpperCase()});
        });

        var analyticsData = JSON.parse(JSON.stringify(this.state.analyticsData));
        var exportData = [];

        var secondsToHoursAndMinutes = function (d) {
            var h = Math.floor(d / 3600);
            var m = Math.floor(d % 3600 / 60);
            var s = Math.floor(d % 3600 % 60);

            var hDisplay = h > 0 ? h + (h === 1 ? " hr : " : " hrs : ") : "";
            var mDisplay = m > 0 ? m + (m === 1 ? " min : " : " mins : ") : "";
            var sDisplay = s > 0 ? s + (s === 1 ? " sec" : " secs") : "";
            return hDisplay + mDisplay + sDisplay;
        };

        analyticsData.forEach(function (data) {
            data["timeSpent"] = secondsToHoursAndMinutes(data.timeSpent);
            if (data.isCompleted) {
                data["completedOn"] = moment(data.completedOn);
                data["status"] = "Completed";
            }
            else if (!data.isCompleted && data.lastAccessed !== "") {
                data["completedOn"] = moment(data.lastAccessed);
                data["status"] = "In Progress";
            } else if (!data.isCompleted && data.lastAccessed === "") {
                data["completedOn"] = "-";
                data["timeSpent"] = "-";
                data["status"] = "Not started";
            }
            exportData.push(data);
        });

        exportData.forEach(function (record) {
            var userUdfFields = this.state.userUdfFields.find(function (udfField) {
                return parseInt(udfField.userId) === record.userId;
            });
            if (userUdfFields) {
                userUdfFields.userDefinedFields.forEach(function (validUdfField) {
                    record[validUdfField.fieldName] = validUdfField.fieldValue;
                });
            }
        }, this);


        var activityAnalyticsExportData = {
            excelFields: excelColumns,
            data: exportData,
            workSheetName: "Activity-Completion-Report"
        };

        this.setState({
            isDownloading: true
        }, function () {
            var me = this;
            var getExcelReport = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: (JSON.stringify(activityAnalyticsExportData)),
                callback: function (data) {
                    var fileData = [data];
                    var fileName = "{0}-{1}.xlsx".format(me.props.activity.name, moment().format('MM-DD-YYYY HH:MM'));
                    Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                    me.setState({isDownloading: false});
                }
            });
            getExcelReport.submitRequest({responseType: "arraybuffer"});
        });
    },

    getUdfColumns: function () {
        var udfObject = this.state.userUdfFields[0];
        return udfObject.userDefinedFields.map(function (udfValue) {
            return udfValue.fieldName;
        });
    },


});