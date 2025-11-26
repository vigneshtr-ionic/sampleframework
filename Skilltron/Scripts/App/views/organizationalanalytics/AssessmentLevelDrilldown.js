Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.AssessmentLevelDrilldown = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        managerTypeId: React.PropTypes.number,
        managerId: React.PropTypes.number,
        reporteeType: React.PropTypes.number,
        assessmentUserCount: React.PropTypes.number,
        tabName: React.PropTypes.string
    },

    getInitialState: function () {
      return {
        viewState: 0,
        drilldownActivityName: ''
      }
    },

    componentDidMount: function () {
      this.getRowData(0);
    },

    getRowData: function(activityId , drilldownActivityName, drilldownModuleName, drilldownSkillName){
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
      var me = this,
      parameters = {
        managerTypeId: this.props.managerTypeId,
        managerId: this.props.managerId,
        reporteeType: this.props.reporteeType
      };
        parameters['result'] = me.props.result ? me.props.result : null;
      if(activityId !== 0){
        parameters['activityId'] = activityId;
      }

      var urlWithParams = Skilltron.app.AppHelper.getServerUrl(activityId === 0 ? "api/organisationalanalytics/getOrganisationReportByAssesments" : "api/organisationalanalytics/getOrganisationReportByUserForActivity");

      Logger.logInfo({
        dbPointer: me.props.user.dbPointer,
        logText: "Report loading",
        host: window.location.host,
        level: "INFO",
        logSender: "My People Analytics",
        userAgentString: navigator.userAgent,
        userName: me.props.user.userName,
        additionalData: {
            url: window.location.href,
            serviceUrl: urlWithParams,
            reportDetail: "Assessment Level",
            reportLevel: 1
        }
    })
    var startTime = new Date();

      var getDataForTables = new Heuristix.AjaxCaller({
          serviceUrl: urlWithParams,
          callType: Heuristix.AjaxCaller.MethodTypes.POST,
          parameterString: JSON.stringify(parameters),
          callback: function (data) {
            var endTime = new Date();
            Logger.logInfo({
                dbPointer: me.props.user.dbPointer,
                logText: "Report loaded",
                host: window.location.host,
                level: "INFO",
                logSender: "My People Analytics",
                userAgentString: navigator.userAgent,
                userName: me.props.user.userName,
                timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                additionalData: {
                    url: window.location.href,
                    serviceUrl: urlWithParams,
                    reportDetail: "Assessment Level",
                    reportLevel: 1
                }
            })
              var result = JSON.parse(data);
              console.log(result);
              if(activityId === 0){
                result.forEach(function(data, index){
                  data['id'] = index + 1;
                  data['averageScore'] = "{0}%".format(Math.round(data.averageScore));
                  data['passPercent'] = "{0}%".format(data.passCount === 0 || data.attemptCount === 0 ? 0 :  Math.round((data.passCount * 100)/data.attemptCount));
                });
                me.setState({
                  loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                  rowData : result
                });
              }else{
                result.forEach(function(data, index){
                  data['id'] = index + 1;
                  data['moduleName'] = drilldownModuleName;
                  data['skillName'] = drilldownSkillName;
                  data['assessmentStatus'] = (data.isActivityCompleted ? "Completed" : "Not Completed");
                  data['activityResult'] = (data.activityResult === null ? "-" : data.activityResult);
                  data['activityStartDate'] = data.activityStartDate === null ? "-" : moment(data['activityStartDate']).format("MMMM Do YYYY, h:mm a");
                  data['activityEndDate'] = data.activityEndDate === null ? "-" : moment(data['activityEndDate']).format("MMMM Do YYYY, h:mm a");
                  data['activityScore'] = "{0}%".format(data.activityScore === null ? 0 : Math.round(data.activityScore));
                });
                me.setState({
                  loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                  drilldownActivityName: drilldownActivityName,
                  viewState: 1,
                  drilldownRowData : result
                });
              }
          }
      });
      getDataForTables.submitRequest();
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("orgReport.analytics.loadingDataMsg");
        return (
            <div className="full-height">
                {this.getCenteredMessageDisplay("" , message, true)}
            </div>
        );
    },

    showData: function() {
        var headingText, defaultSortColumn;
        if (this.props.tabName) {
            switch (this.props.tabName) {
                case S.getLocaleText("orgReport.analytics.directReporteeAssessmentsLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeAssessmentsLbl"):
                    defaultSortColumn = this.state.viewState === 0 ? 'passPercent' : 'activityScore';
                    if (this.state.viewState === 1) {
                        headingText = {
                            normal: (S.getLocaleText("orgReport.analytics.learnerDetailUnderActivityLbl")),
                            highlighted: (this.state.drilldownActivityName)
                        };
                    }
                    else if (this.state.viewState >= 2) {
                        headingText = {
                            normal: (S.getLocaleText("orgReport.analytics.activityListLbl")),
                            highlighted: (this.state.drilldownModuleName)
                        };
                    }
                    else {
                        headingText = {
                            normal: (S.getLocaleText("orgReport.analytics.dataForLbl")),
                            highlighted: (S.getLocaleText("orgReport.analytics.assessmetsTxt"))
                        };
                    }
                    break;
                case S.getLocaleText("orgReport.analytics.directReporteesPeoplePassedLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMePeoplePassedLbl"):
                    defaultSortColumn = this.state.viewState === 0 ? 'passPercent' : 'activityScore';
                    if (this.state.viewState === 1) {
                        headingText = {
                            normal: (S.getLocaleText("orgReport.analytics.peoplePassedLearnerDetailsTxt")),
                            highlighted: (this.state.drilldownActivityName)
                        };
                    }
                    else if (this.state.viewState >= 2) {
                        headingText = {
                            normal: (S.getLocaleText("orgReport.analytics.activityListOfPeoplePassedLbl")),
                            highlighted: (this.state.drilldownModuleName)
                        };
                    }
                    else {
                        headingText = {
                            normal: (S.getLocaleText("orgReport.analytics.dataForLbl")),
                            highlighted: (S.getLocaleText("orgReport.analytics.peoplePassedLabel"))
                        };
                    }
                    break;
                case S.getLocaleText("orgReport.analytics.directReporteesAvgScoreLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeAvgScoreLbl"):
                    defaultSortColumn = this.state.viewState === 0 ? 'averageScore' : 'activityScore';
                    if (this.state.viewState === 1) {
                        headingText = {
                            normal: (S.getLocaleText("orgReport.analytics.avgScoreOfLearnerLbl")),
                            highlighted: (this.state.drilldownActivityName)
                        };
                    }
                    else if (this.state.viewState >= 2) {
                        headingText = {
                            normal: (S.getLocaleText("orgReport.analytics.activityListOfAvgScoreLbl")),
                            highlighted: (this.state.drilldownModuleName)
                        };
                    }
                    else {
                        headingText = {
                            normal: (S.getLocaleText("orgReport.analytics.dataForLbl")),
                            highlighted: (S.getLocaleText("orgReport.analytics.averageScoreLabel"))
                        };
                    }
                    break;
                default:
                    defaultSortColumn = this.state.viewState === 0 ? 'passPercent' : 'activityScore';
                    break;
            }
        }
      return (
        <div className="tab-table-ctr">
          <div className="heading-ctr">
            <div className="heading-and-back-ctr">
              {this.state.viewState === 0 ? null : <AppButton buttonIconCls="icon-back" clickHandler={this.toggleViewState.bind(null , 0)}/>}
              <div>{headingText.normal} <b><i>{headingText.highlighted}</i></b></div>
            </div>
            <AppButton buttonLabel="common.exportToExcel" buttonIconCls="icon-download" disabled={this.state.isDownloading} clickHandler={this.exportToExcel}/>
          </div>
          <SkilltronUI.util.SearchWidget
              nonSelectable={true}
              key={this.state.viewState}
              rowsData={this.state.viewState === 1 ? this.state.drilldownRowData : this.state.rowData}
              columns={this.getcolumnData()}
              identifierColumn={this.state.viewState === 0 ? "activityId" : "userId"}
              needHorizontalScroll={true}
              ctrCls={""}
              editable={false}
              deletable={false}
              searchable={false}
              isPagingNeeded={true}
              pageSize={25}
              sortColumn={defaultSortColumn}
              sortOrder={Skilltron.model.SortOrder.DESC}
              hideBottomButtons={true}
          />
        </div>
      );
    },

    getcolumnData: function(){
        var me = this;

        var drilldownColumnConfig = [{
            key: "id",
            name: S.getLocaleText("orgReport.analytics.serialNumberLabel"),
            cls: "col-sm-4 col-xs-4 row-padding name-column invisible",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER
          },
          {
              key: "userName",
              name: S.getLocaleText("common.userName"),
              cls: "half-string-column row-padding name-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
          },
          {
              key: "userFullName",
              name: S.getLocaleText("common.userFullName"),
              cls: "half-string-column row-padding name-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING,
              renderer: function (data) {
                return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
            }
          },
          {
              key: "moduleName",
              name: S.getLocaleText("orgReport.analytics.moduleNameLabel"),
              cls: "col-sm-2 col-xs-2 row-padding name-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
          },
          {
              key: "skillName",
              name: S.getLocaleText("orgReport.analytics.skillNameLabel"),
              cls: "col-sm-2 col-xs-2 row-padding name-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
          },
          {
              key: "activityStartDate",
              name: S.getLocaleText("orgReport.analytics.activityStartDateLbl"),
              cls: "col-sm-2 col-xs-2 row-padding name-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
          },
          {
              key: "activityEndDate",
              name: S.getLocaleText("orgReport.analytics.activityEndDateLbl"),
              cls: "col-sm-2 col-xs-2 row-padding name-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
          },
          {
              key: "activityScore",
              name: S.getLocaleText("orgReport.analytics.activityScorePercentageLbl"),
              cls: "col-sm-2 col-xs-2 row-padding number-expanded-column text-center",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              renderer: function(data){
                  return (
                      <SkilltronUI.util.ProgressDisplayElement
                          height={50} width={50}
                          value={Math.round(Number(data.activityScore.split('%')[0]))}
                          progressElementType="Circle"
                          ctrCls="org-report-percent"
                          setCompletionAccents={true}
                          identifier={"average-score-percent-{0}".format(data["userId"])}
                      />
                  );
              }
          },
          {
            key: "activityResult",
            name: S.getLocaleText("orgReport.analytics.activityResultLbl"),
            cls: "col-sm-2 col-xs-2 row-padding name-column half-string-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
           },
          {
              key: "assessmentStatus",
              name: S.getLocaleText("orgReport.analytics.activityStatusLbl"),
              cls: "col-sm-2 col-xs-2 row-padding name-column half-string-column",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING
          }
        ]

        var columnConfig = [{
            key: "id",
            name: S.getLocaleText("orgReport.analytics.serialNumberLabel"),
            cls: "col-sm-4 col-xs-4 row-padding name-column invisible",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "activityName",
            name: S.getLocaleText("common.activity"),
            cls: "col-sm-4 col-xs-4 row-padding name-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "moduleName",
            name: "{0}".format(S.getLocaleText('common.module')),
            cls: "col-sm-2 col-xs-2 row-padding name-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "skillName",
            name: "{0}".format(S.getLocaleText('common.skill')),
            cls: "col-sm-2 col-xs-2 row-padding name-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "userCount",
            name: S.getLocaleText("orgReport.analytics.totalLearnersLbl"),
            cls: "col-sm-2 col-xs-2 row-padding number-expanded-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER,
            isClickable: function(data){
                return data.userCount === 0 ? false : true;
            },
            onClick: function(data){
                me.getRowData(data.activityId, data.activityName, data.moduleName, data.skillName)
            }
        },
        {
            key: "attemptCount",
            name: S.getLocaleText("orgReport.analytics.learnersAttemptsLbl"),
            cls: "col-sm-2 col-xs-2 row-padding number-expanded-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER,
            renderer: function(data){
              return data.userCount === 0 ? '0' : data.userCount;
            }
        },
        {
            key: "averageScore",
            name: S.getLocaleText("orgReport.analytics.averageScorePercentageLabel"),
            cls: "col-sm-2 col-xs-2 row-padding number-column number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
                return (
                    <SkilltronUI.util.ProgressDisplayElement
                        height={50} width={50}
                        value={Math.round(Number(data.averageScore.split('%')[0]))}
                        progressElementType="Circle"
                        ctrCls="org-report-percent"
                        setCompletionAccents={true}
                        identifier={"average-score-percent-{0}".format(data[me.state.viewState === 0 ? "activityId" : "userId"])}
                    />
                );
            }
        },
        {
            key: "passPercent",
            name: S.getLocaleText("orgReport.analytics.passPercentageLabel"),
            cls: "col-sm-2 col-xs-2 row-padding number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
                return (
                    <SkilltronUI.util.ProgressDisplayElement
                        height={50} width={50}
                        value={Math.round(Number(data.passPercent.split('%')[0]))}
                        progressElementType="Circle"
                        ctrCls="org-report-percent"
                        setCompletionAccents={true}
                        identifier={"pass-percent-{0}".format(data[me.state.viewState === 0 ? "activityId" : "userId"])}
                    />
                );
            }
        }
      ];

      return this.state.viewState === 1 ? drilldownColumnConfig : columnConfig;
    },

    showEmptyData: function () {
        return (
            <div className="full-height">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("orgReport.analytics.noAnalyticsDataFoundMsg")}
                    iconCls="icon-user"
                />
            </div>
        );
    },

    toggleViewState: function(viewState){
      console.log(viewState);
      var state = {
        viewState: viewState,
        drilldownActivityName: ""
      };
      this.setState(state);
    },

    exportToExcel: function () {
        var me = this, data, summary = {}, exportTitle, exportFileName;
        var excelColumns = this.getcolumnData().map(function(data){
          return {
            fieldDisplayName: data.name,
            fieldName: data.key
          }
        });
        if (this.props.tabName) {
            switch (this.props.tabName) {
                case S.getLocaleText("orgReport.analytics.directReporteeAssessmentsLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeAssessmentsLbl"):
                    exportTitle = this.state.viewState === 0 ? S.getLocaleText("orgReport.analytics.dataForAssessmentsLbl") : S.getLocaleText("orgReport.analytics.learnerDetailsUnderDrilldownActivityLbl").format(this.state.drilldownActivityName);
                    exportFileName = this.state.viewState === 0 ? "assessment-completions-{0}".format(this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme") : "{0}-details-under-activity-{1}".format(S.getLocaleText('common.learner'), this.state.drilldownActivityName);
                    break;
                case S.getLocaleText("orgReport.analytics.directReporteesPeoplePassedLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMePeoplePassedLbl"):
                    exportTitle = this.state.viewState === 0 ? S.getLocaleText("orgReport.analytics.passPercentageOfLearnerTxt") : S.getLocaleText("orgReport.analytics.learnerDetailsUnderDrilldownActivityLbl").format(this.state.drilldownActivityName);
                    exportFileName = this.state.viewState === 0 ? "pass-percentage-completions-{0}".format(this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme") : "pass-percentage-details-for-{0}-under-activity-{1}".format(S.getLocaleText('common.learners'), this.state.drilldownActivityName);
                    break;
                case S.getLocaleText("orgReport.analytics.directReporteesAvgScoreLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeAvgScoreLbl"):
                    exportTitle = this.state.viewState === 0 ? S.getLocaleText("orgReport.analytics.avgScoreOfLearnerTxt") : S.getLocaleText("orgReport.analytics.learnerDetailsUnderDrilldownActivityLbl").format(this.state.drilldownActivityName);
                    exportFileName = this.state.viewState === 0 ? "average-score-completions-{0}".format(this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme") : "average-score-details-for-{0}-under-activity-{1}".format(S.getLocaleText('common.learners'), this.state.drilldownActivityName);
                    break;
                default:
                    exportTitle = "";
                    break;
            }
        }
        summary["Title"] = exportTitle;
        summary["Data context:"] = this.props.reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesLabel") : S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel");
        data = this.state[this.state.viewState === 0 ? 'rowData' : 'drilldownRowData'];
        this.state.viewState === 1 ? summary["Skill name:"] = data[0].skillName : "";
        if (this.state.viewState === 1) {
            summary["Skill name:"] = data[0].skillName;
            summary["Module name:"] = data[0].moduleName
        }
        var downloadData = {
            excelFields: excelColumns,
            data: data,
            summary: summary,
            workSheetName: S.getLocaleText("orgReport.analytics.drillDownBySheetName").format(this.props.reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesLabel") : S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel"))
        };

        this.setState({
          isDownloading: true
        });

        var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel");

        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Export Starting",
            host: window.location.host,
            level: "INFO",
            logSender: "My People Analytics",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                url: window.location.href,
                serviceUrl: urlWithParams,
                reportDetail: "Assessment Level",
                reportLevel: 1
            }
        })
        var startTime = new Date();

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(downloadData)),
            callback: function (data) {
                var endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Export Completed",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "My People Analytics",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        url: window.location.href,
                        serviceUrl: urlWithParams,
                        reportDetail: "Assessment Level",
                        reportLevel: 1
                    }
                })
                var fileData = [data];
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(
                  fileData,
                    "{0}-{1}.xlsx".format(exportFileName, Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                  "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                );
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});

    }


});
