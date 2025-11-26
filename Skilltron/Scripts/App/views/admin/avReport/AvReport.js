Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.AvReport = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.TimeDurationTabsMixin],

    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            rowsData: [],
            isDownloading: false,
            drilldown: this.DrilldownModes.SKILLLEVEL,
            selectedRowId: 0,
            onlyV1Live: true
        };
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("analyticsView.sessionAnalytics.feedbackReport.searchInProgress"),
            containerCls = "student-analytics-ctr white-bg text-center";
        return (
            <div className="admin-feedback live-class-analytics full-height av-report-view-ctr">
                <div
                    className={"page-header {0}".format(this.state.drilldown === this.DrilldownModes.SKILLLEVEL ? "" : "drilldown-view")}>
                    <div className="time-tabs">
                        {this.renderTimeTabs("time-tabs-ctr", true)}
                    </div>
                    <div className="drilldown-header-info">
                    </div>
                </div>
                {this.getCenteredMessageDisplay(containerCls, message, true)}
            </div>
        );
    },

    showData: function () {
        var exportButtonCls = (Heuristix.support.os.ios || this.state.rowsData.length === 0) ? " hide" : "";

        var drilldownInfo = this.state.rowsData.find(function (row) {
            return row.identifier === this.state.selectedRowId
        }, this);
        var toRender = (
            <div className="admin-feedback live-class-analytics full-height av-report-view-ctr">
                <div
                    className={"page-header {0}".format((this.state.drilldown === this.DrilldownModes.SKILLLEVEL && this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) ? "" : "drilldown-view")}>
                    <div className="time-tabs">
                        {this.renderTimeTabs("time-tabs-ctr", true)}
                        <div className="student-analytics-ctr white-bg text-center av-report-ctr">
                            <SkilltronUI.util.SearchWidget
                                nonSelectable={true}
                                rowsData={this.state.rowsData}
                                columns={this.getColumnsForTheMainTable()}
                                identifierColumn="identifier"
                                ctrCls={"av-report-search-widget col-lg-12 col-xs-12"}
                                editable={false}
                                deletable={false}
                                hideBottomButtons={true}
                                needHorizontalScroll={true}
                                searchable={true}
                                sortColumn="displayName"
                                sortOrder="asc"
                            />
                        </div>
                    </div>
                    <div className="drilldown-header-info">
                        <div className="drilldown-header-info-node">
                            <AppButton
                                buttonLabel="common.goBack"
                                disabled={this.state.isDownloading}
                                clickHandler={this.toggleViewState.bind(null, drilldownInfo)}
                                buttonIconCls="icon-back"
                            />
                            <div className="drilldown-header-info-ctr">
                                <AppIcon iconCls="icon-modules"/>
                                <div>{S.getLocaleText("admin.administrationView.avReport.drillDownHeaderText").format(drilldownInfo.liveClassName === null ? S.getLocaleText("common.empty") : drilldownInfo.liveClassName)}</div>
                            </div>
                            <div className="drilldown-header-info-ctr">
                                <AppIcon iconCls="icon-trainer"/>
                                <div>{S.getLocaleText("admin.administrationView.avReport.trainerNameHeader").format(drilldownInfo.deliveredBy === null ? S.getLocaleText("common.empty") : drilldownInfo.deliveredBy)}</div>
                            </div>
                            <div className="drilldown-header-info-ctr">
                                <AppIcon iconCls="icon-schedule"/>
                                <div>{S.getLocaleText("admin.administrationView.avReport.sessionDateHeader").format(drilldownInfo.launchDate === null ? S.getLocaleText("common.empty") : drilldownInfo.launchDate)}</div>
                            </div>
                            <div className="student-analytics-ctr white-bg text-center av-report-ctr">
                                <SkilltronUI.util.SearchWidget
                                    nonSelectable={true}
                                    key={this.state.selectedRowId}
                                    rowsData={drilldownInfo.streamAnalytics === null ? [] : drilldownInfo.streamAnalytics.participantsVideoStreams}
                                    columns={this.getColumnsForTheDrilldownTable()}
                                    identifierColumn="identifier"
                                    ctrCls={"av-report-search-widget col-lg-12 col-xs-12"}
                                    editable={false}
                                    deletable={false}
                                    hideBottomButtons={true}
                                    needHorizontalScroll={false}
                                    searchable={true}
                                    sortColumn="displayName"
                                    sortOrder="asc"
                                />
                            </div>
                        </div>
                    </div>
                    <div className="buttons-ctr hidden-xs">
                        <AppButton
                            buttonLabel={
                                this.state.isDownloading
                                    ? "common.exporting"
                                    : "common.exportToExcel"
                            }
                            buttonCls={
                                "session-analytics-export-btn float-btm-btn" + exportButtonCls
                            }
                            disabled={this.state.isDownloading}
                            clickHandler={this.exportFeedbackDetails}
                            buttonIconCls="icon-download"
                        />
                    </div>
                </div>
            </div>
        );

        return <div className="full-height">{toRender}</div>;
    },

    showEmptyData: function () {
        var containerCls = "student-analytics-ctr white-bg text-center av-report-view-ctr";
        var message = S.getLocaleText("admin.administrationView.avReport.noSessionAvailableMsg")

        return (
            <div className="admin-feedback live-class-analytics full-height">
                {this.renderTimeTabs("time-tabs-ctr", true)}
                <SkilltronUI.util.EmptyDataView
                    displayMsg={message}
                    iconCls="icon-feedback"
                    ctrCls={containerCls}
                />
            </div>
        );
    },

    componentDidMount: function () {
        this.performSearch();
        var me = this;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            var liveModule = new Skilltron.model.skill.SkillModule({ moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.LIVE });
            var livePartners = allMoocPartners.filter(function (partner) {
                return liveModule.isPartnerApplicableForModule(partner.partnerId);
            });
            var isDisprzLiveV1Enabled = livePartners.some(function (p) {
                return p.partnerId === Skilltron.model.MOOCPartners.Partners.DISPRZ;
            });
            var isExternalProviderEnabled = livePartners.some(function (p) {
                return p.partnerId !== Skilltron.model.MOOCPartners.Partners.DISPRZ;
            });
            me.setState({
                onlyV1Live: isDisprzLiveV1Enabled && !isExternalProviderEnabled
            });
        });
    },

    onTimeSelection: function () {
        this.performSearch();
    },

    performSearch: function () {
        this.setState({
            loadingState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            firstView: false
        });

        var parameters = {
            startDate: moment(this.state.availableFrom).startOf("day"),
            endDate: moment(this.state.availableUntil).hours(23).minutes(59)
        };

        var me = this;
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/course/getLiveClassAnalyticsByCourse"
            ),
            parameterString: JSON.stringify(parameters),
            suppressEvents: true,
            callback: function (data) {
                var response = JSON.parse(data);
                if (response.length > 0) {
                    me.setState({
                        loadingState:
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates
                            .FETCHED_AND_AVAILABLE,
                        columns: me.getColumnsForTheMainTable(response),
                        rowsData: response.map(function (data, index) {
                            data["identifier"] = index;
                            data["numberOfParticipants"] = data.numberOfParticipants;
                            data["participantsReceivedDuration"] = data.streamAnalytics === null ? "-" : me.getCuratedDuration(data.streamAnalytics.participantsReceivedDuration);
                            data["participantsVideoDuration"] = data.streamAnalytics === null ? "-" : me.getCuratedDuration(data.streamAnalytics.participantsVideoDuration);
                            data["instructorVideoDuration"] = data.streamAnalytics === null ? "-" : me.getCuratedDuration(data.streamAnalytics.instructorVideoDuration);
                            data["totalSessionDuration"] = data.streamAnalytics === null ? "-" : me.getCuratedDuration(data.streamAnalytics.totalSessionDuration);
                            data["billedAmount"] = data.streamAnalytics === null ? 0 : data.streamAnalytics.billedAmount;
                            data["launchDate"] = moment(data.launchDate).format("Do MMM, YYYY")
                            data["percentageParticipantsVideoDuration"] = "{0}%".format(data.streamAnalytics === null ? "0" : (data.streamAnalytics.instructorVideoDuration + data.streamAnalytics.participantsVideoDuration === 0 ? 0 : Math.round((data.streamAnalytics.participantsVideoDuration * 100) / (data.streamAnalytics.instructorVideoDuration + data.streamAnalytics.participantsVideoDuration))));
                            data["participantsVideoStreams"] = []

                            if(data.streamAnalytics !== null){
                                data.streamAnalytics.participantsVideoStreams.forEach(function(participantData , index){
                                    if(participantData.publishingDuration !== 0 ){
                                      data.participantsVideoStreams.push(participantData);
                                    }
                                    participantData["identifier"] = index;
                                    var duration = participantData.publishingDuration + participantData.receivingDuration;
                                    participantData["publishingDuration"] = participantData.publishingDuration === 0 ? "-" : (participantData.publishingDuration < 60000 ? "< 1 {0}".format(S.getLocaleText("admin.administrationView.avReport.minLabel.singular")) : "{0} {1}".format((moment.duration(participantData.publishingDuration).minutes() + (moment.duration(participantData.publishingDuration).hours() * 60)), S.getLocaleText("admin.administrationView.avReport.minLabel.plural")));
                                    participantData["duration"] = duration < 60000 ? "< 1 {0}".format(S.getLocaleText("admin.administrationView.avReport.minLabel.singular")) : "{0} {1}".format((moment.duration(duration).minutes() + (moment.duration(duration).hours() * 60)), S.getLocaleText("admin.administrationView.avReport.minLabel.plural"));
                                });
                            }

                            return data
                        })
                    });
                } else {
                    me.setState({
                        loadingState:
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates
                            .FETCHED_BUT_EMPTY,
                        columns: [],
                        rowsData: []
                    });
                }
            }
        });
        getRowData.submitRequest();
    },

    getCuratedDuration: function (durationMs) {
        return Math.round(durationMs / 60000); // This will return the milliseconds to minutes.
    },

    toggleViewState: function (rowData) {
        this.setState({
            selectedRowId: rowData.identifier,
            drilldown: this.state.drilldown === this.DrilldownModes.SKILLLEVEL ? this.DrilldownModes.PARTICIPANTLEVEL : this.DrilldownModes.SKILLLEVEL
        });
    },

    getColumnsForTheMainTable: function () {
        var me = this,
        defaultColumns = [
            {
                key: "courseName",
                name: S.getLocaleText("common.skill"),
                cls: "student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: true,
                searchable: true,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "liveClassName",
                name: this.state.onlyV1Live ? S.getLocaleText("skillDetailedView.moduletypes.live") :
                    S.getLocaleText("admin.administrationView.avReport.liveModuleNameColumn"),
                cls: "student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: true,
                searchable: true,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function(data){
                  return data.liveClassName;
                },
                isClickable: function(data){
                  return data.participantsVideoStreams.length !== 0;
                },
                onClick: me.toggleViewState
            },
            {
                key: "launchDate",
                name: S.getLocaleText("admin.administrationView.avReport.sessionDateLabel"),
                cls: "student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE
            },
            {
                key: "deliveredBy",
                name: S.getLocaleText("admin.administrationView.avReport.instructorNameLabel"),
                cls: "student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: false,
                searchable: false,
                filterable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "numberOfParticipants",
                name: S.getLocaleText("admin.administrationView.avReport.noOfParticipants"),
                cls: "student-name-ctr text-center course-name-ctr row-padding completion-status",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "totalSessionDuration",
                name: S.getLocaleText("admin.administrationView.avReport.presenterPublishedLabel"),
                cls: "student-name-ctr text-center course-name-ctr row-padding half-string-column completion-status",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "participantsReceivedDuration",
                name: S.getLocaleText("admin.administrationView.avReport.learnerRecievedMins"),
                cls: "student-name-ctr text-center course-name-ctr row-padding half-string-column completion-status",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "participantsVideoDuration",
                name:  S.getLocaleText("admin.administrationView.avReport.learnerPublishedMins"),
                cls: "student-name-ctr text-center course-name-ctr row-padding half-string-column completion-status",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },

            {
                key: "percentageParticipantsVideoDuration",
                name:  S.getLocaleText("admin.administrationView.avReport.learnerPublishedPercentage"),
                cls: "student-name-ctr text-center course-name-ctr row-padding half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            }
            /*,{
              key: "billedAmount",
              name: "Billed Amount",
              cls: "student-name-ctr course-name-ctr row-padding",
              sortable: false,
              searchable: false,
              filterable: false,
              type: 3
          }*/
        ];
        return defaultColumns;
    },

  getColumnsForTheDrilldownTable: function() {
    var defaultColumns = [
      {
        key: "fullName",
        name: S.getLocaleText("admin.administrationView.avReport.learnerName"),
        cls: "student-name-ctr course-name-ctr text-left row-padding",
        sortable: true,
        searchable: true,
        filterable: false,
        type: Skilltron.model.ColumnType.STRING
      },
      {
          key: "duration",
          name: S.getLocaleText("admin.administrationView.avReport.learnerDuration"),
          cls: "student-name-ctr course-name-ctr row-padding",
          sortable: false,
          searchable: false,
          filterable: false,
          type: Skilltron.model.ColumnType.STRING
      },
        {
            key: "publishingDuration",
            name: S.getLocaleText("admin.administrationView.avReport.twoWayMinutes"),
            cls: "student-name-ctr course-name-ctr row-padding",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        },
    ];
    return defaultColumns;
  },

    exportFeedbackDetails: function () {
        this.setState({isDownloading: true});
        var excelColumns = [];
        var columnData = this.state.drilldown === this.DrilldownModes.SKILLLEVEL ?
            this.getColumnsForTheMainTable() : this.getColumnsForTheDrilldownTable();
        var columnslength = columnData.length;
        columnData.forEach(function (column, index) {
            if (columnslength !== index) {
                excelColumns.push({ fieldName: column.key, fieldDisplayName: column.name });
            }
        });
        var excelRows = [];
        if (this.state.drilldown === this.DrilldownModes.SKILLLEVEL) {
            var arrCopy = this.state.rowsData.map(function (rowData) {
                return Object.assign({}, rowData);
            });
            arrCopy.forEach(function (data) {
                excelRows.push(data)
            });
        } else {
            var drilldownInfo = this.state.rowsData.find(function (row) {
                return row.identifier === this.state.selectedRowId
            }, this);
            excelRows = drilldownInfo.streamAnalytics.participantsVideoStreams
        }

        if (this.state.drilldown === this.DrilldownModes.SKILLLEVEL) {
            excelRows.forEach(function (row) {
                delete row.streamAnalytics;
                delete row.participantsVideoStreams;
            })
        }

        var me = this;
        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows.sort(function (program1, program2) {
                var nameA = me.state.drilldown === me.DrilldownModes.SKILLLEVEL ? program1.courseName.toUpperCase() : program1.fullName.toUpperCase();
                var nameB = me.state.drilldown === me.DrilldownModes.SKILLLEVEL ? program2.courseName.toUpperCase() : program2.fullName.toUpperCase();
                if (nameA < nameB) {
                    return -1;
                }
                if (nameA > nameB) {
                    return 1;
                }
                return 0;
            }),
            workSheetName: S.getLocaleText("admin.administrationView.avReport.workSheetName")
        };

        var exportFeedbackDetailsRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            suppressEvents: true,
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("AVReport", moment(new Date()).format("MM-DD-YYYY HH:MM"));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(
                    fileData,
                    fileName,
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                );
                me.setState({isDownloading: false});
            }
        });
        exportFeedbackDetailsRequest.submitRequest({responseType: "arraybuffer"});
    },

    DrilldownModes: {
        SKILLLEVEL: 1,
        PARTICIPANTLEVEL: 2
    }
});
