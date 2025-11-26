Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.JourneyLevelDrilldown = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        managerTypeId: React.PropTypes.number,
        managerId: React.PropTypes.number,
        reporteeType: React.PropTypes.number,
        tabName: React.PropTypes.string,
        toIncludeIndirectReportees: React.PropTypes.bool,
        user: React.PropTypes.object
    },

    getInitialState: function () {
      return {
        viewState: 0,
        isDownloading: false,
        drilldownjourneyName: "",
        drilldownjourneyId: 0,
        lastUpdatedOn: null,
        lastScoreUpdatedOn: null,
        showScoreCard: false,
        scorecardUserDetails : {}
      }
    },

    componentDidMount: function () {
      this.getRowData(null, 0);
    },

    getRowData: function(key,skillData){
      var me = this, serverUrl,
      parameters = {
        managerTypeId: this.props.managerTypeId,
        managerId: this.props.managerId,
        reporteeType: this.props.reporteeType
      };

      var journeyId = 0, journeyName = "";
      if (skillData) {
          journeyId = skillData.journeyId;
          journeyName = skillData.journeyName;
      }

      this.setState({
        drilldownjourneyName: journeyName,
          drilldownjourneyId: journeyId,
        selectedJourneyParams: {
          journeyName: journeyName
        },
        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
      });
       var params = Utils.extend({});

        switch (key) {
            case null:
                serverUrl = Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/manager/analytics/journeys?managerTypeId={0}&includeIndirectReportees={1}".format(this.props.managerTypeId, this.props.toIncludeIndirectReportees));
                break;
            case "userCount":
                params.fetchCompletionDetails = true;
                params.fetchModuleSpecificDetails = true;
                params.fetchParticipationDetails = true;
                params.fetchAssesmentDetail = true;
                params.includeInActiveUsers = false;
                params.includeJourneyNotStartedUsers = true;
                params.includeStartAndEndDateForJourney = true;
                params.managerId = this.props.managerId;
                params.managerTypeId = this.props.managerTypeId;
                params.fetchNestedReportees = this.props.toIncludeIndirectReportees;
                params.timezoneOffsetInMins = new Date().getTimezoneOffset();
                serverUrl = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("journeys/{0}/report/by-learners?{1}".format(journeyId, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, [])));
                break;
            default:
                serverUrl = Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/manager/analytics/journeys?managerTypeId={0}&includeIndirectReportees={1}".format(this.props.managerTypeId, this.props.toIncludeIndirectReportees));
                break;
        }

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
                serviceUrl: serverUrl,
                reportDetail: "Journey Level",
                reportLevel: 1
            }
        })
        var startTime = new Date();

      var getDataForTables = new Heuristix.AjaxCaller({
          serviceUrl: serverUrl,
          headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
          callType: Heuristix.AjaxCaller.MethodTypes.GET,
          parameterString: JSON.stringify(parameters),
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
                    serviceUrl: serverUrl,
                    reportDetail: "Journey Level",
                    reportLevel: 1
                }
            })
              var result = JSON.parse(data);
              if(key === "userCount"){
                  result = result.items;
              }
              switch (key) {
                  case null:
                      me.setState({
                          loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                          rowData : result.map(function(data , index){
                              data['id'] = index + 1;
                              data['participationPercent'] = "{0}%".format(Math.round(data.avgParticipationPercentage));
                              data['completionPercent'] = "{0}%".format(Math.round(data.avgCompletionPercentage));
                              data['avgPassPercentage'] = data.scorecardId > 0 ? "{0}%".format(Math.round(data.avgPassPercentage)) : '-';
                              data['journeyName'] = data.journeyName;
                              data['userCount'] = data.userCount === 0 ? '-' : data.userCount;
                              data['journeyModuleCount'] = data.journeyModuleCount === 0 ? '-' : data.journeyModuleCount;
                              return data;
                          }),
                          lastUpdatedOn : result.some(a=> a?.scorecardId > 0 && a.updatedOn) ? Math.max(...result.filter((data) => data.updatedOn !== null && data?.scorecardId > 0).map((data)=>moment.utc(data.updatedOn).local())) : null
                      });
                      break;
                  case "userCount":
                      var moduleTypes = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
                      me.setState({
                          viewState: 1,
                          drilldownRowData: result.map(function(data , index){
                              var currentModuletype = moduleTypes.find(function (type) {
                                  return type.moduleType === data.moduleType
                              });
                              data['id'] = index + 1;
                              data["keyId"] = index;
                              data['identifier'] = '{0}{1}'.format(data.userId, index);
                              data['averageScorePercentage'] = !data.averageScore  ? 0 : Math.round(data.averageScore);
                              data['startDate'] = data.startDate === null ? '-' : moment(data.startDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                              data['enrollmentDate'] = data.enrollmentDate === null ? '-' : moment(data.enrollmentDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                              data['dueDate'] = data.dueDate === null ? '-' : moment(data.dueDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                              data['endDate'] = data.avgCompletionPercentage !== 100 || data.endDate === null ? '-' : data.endDate;
                              data['weightedScore'] = data?.weightedScore ? data.weightedScore : '-';
                              data['result'] = data?.result ? data.result : '-';
                              return data;
                          }),
                          lastScoreUpdatedOn : result[0]?.scorecardId > 0 ? Math.max(...result.filter((data) => data.scoreUpdatedOn !== null).map((data)=>moment.utc(data.scoreUpdatedOn).local())) : null,
                          loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                      });
                      break;
                  default:
                      me.setState({
                          loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                          rowData : result.map(function(data , index){
                              data['id'] = index;
                              data['participationPercent'] = "{0}%".format(Math.round(data.avgParticipationPercentage));
                              data['completionPercent'] = "{0}%".format(Math.round(data.avgCompletionPercentage));
                              data['avgPassPercentage'] = "{0}%".format(Math.round(data.avgPassPercentage));
                              data['journeyName'] = data.journeyName;
                              data['userCount'] = data.userCount === 0 ? '-' : data.userCount;
                              data['journeyModuleCount'] = data.journeyModuleCount === 0 ? '-' : data.journeyModuleCount;
                              return data;
                          })
                      });
                      break;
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

      var headingText, viewState, journeyName, journeyId;
      if (this.state.viewState === 0) {
          headingText = {
              normal: (S.getLocaleText("orgReport.analytics.dataForSkillDefaultLabel")),
              highlighted: (S.getLocaleText("common.journeys"))
          };
          viewState = 0;
          journeyName = '';
      }
      else if (this.state.viewState === 1) {
          headingText = {
              normal: (S.getLocaleText("orgReport.analytics.dataForSkillHeaderLabel").format(S.getLocaleText("common.learners"))),
              highlighted: (this.state.selectedJourneyParams.journeyName)
          };
          viewState = 0;
          journeyName = '';
          journeyId = 0;
      }
      else {
          // do nothing
      }

      return (
        <div className="tab-table-ctr">
          <div className="heading-ctr">
                 <div className="heading-and-back-ctr">
                  {this.state.viewState === 0 ? null : <AppButton buttonIconCls="icon-back" clickHandler={this.toggleViewState.bind(null , "", viewState, journeyName, journeyId)}/>}
                  <div>{headingText.normal} <b><i>{headingText.highlighted}</i></b></div>
                 </div>
                 {(this.state.viewState === 2 || this.state.viewState === 5) ? null : <AppButton buttonLabel="common.exportToExcel" buttonIconCls="icon-download" disabled={this.state.isDownloading} clickHandler={this.exportToExcel}/>}
          </div>
          {
            this.renderAnalyticsView()
          }
          {this.state.showScoreCard && <SkilltronUI.view.CorpJourneyScoreCard
                    canViewScoreCard={true}
                    user={this.state.scorecardUserDetails.userDetails}
                    scorecardId={this.state.scorecardUserDetails.scorecardId}
                    isLearnerView={true}
                    onCloseScoreCard={()=>this.hideScoreCard()}
                    />
          }
        </div>
      );
    },

    renderAnalyticsView: function(){
      var assignRowData, assignIdentifierColumn,defaultSortColumn;
        if (this.state.viewState === 0){
            assignRowData = 'rowData';
            assignIdentifierColumn = 'journeyId';
            defaultSortColumn = 'completionPercent';
        }
        else if (this.state.viewState === 1) {
            assignRowData = 'drilldownRowData';
            assignIdentifierColumn = 'userId';
            defaultSortColumn = 'completionPercentage';
        }
        else {
            // do nothing
        }

        return <SkilltronUI.util.SearchWidget
            nonSelectable={true}
            key={this.state.viewState}
            rowsData={this.state[assignRowData]}
            columns={this.getcolumnData()}
            identifierColumn={assignIdentifierColumn}
            ctrCls={""}
            editable={false}
            needHorizontalScroll={true}
            deletable={false}
            isPagingNeeded={true}
            pageSize={25}
            searchable={false}
            sortColumn={defaultSortColumn}
            sortOrder={Skilltron.model.SortOrder.DESC}
            hideBottomButtons={true} />;

    },

    toggleViewState: function(ev, viewState , drilldownjourneyName, drilldownParams, drilldownjourneyId){
      var state = {
        viewState: viewState,
        drilldownjourneyName: drilldownjourneyName,
        drilldownjourneyId: drilldownjourneyId,
        drilldownParams: drilldownParams
      };
      this.setState(state);
    },

    getcolumnData: function(){
      var me = this;
      var mainTableColumns = [{
            key: "id",
            name: S.getLocaleText("orgReport.analytics.serialNumberLabel"),
            cls: "col-sm-4 col-xs-4 row-padding name-column invisible",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "journeyName",
            name: S.getLocaleText("analyticsView.completionRatioAnalytics.journeyName"),
            cls: "col-sm-4 col-xs-4 row-padding name-column",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "journeyModuleCount",
            name: "# {0}".format(S.getLocaleText('common.elements')),
            cls: "col-sm-2 col-xs-2 row-padding",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER
        },
          {
              key: "userCount",
              name: "# {0}".format(S.getLocaleText('common.learners')),
              cls: "col-sm-1 col-xs-1 row-padding",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.VISUAL_NUMBER,
              isClickable: function(data){
                  return (data.userCount !== 0 && data.userCount !== "-")
              },
              onClick: function (data) {
                  me.getRowData("userCount", data)
              }
          },
          {
              key: "participationPercent",
              name: S.getLocaleText("orgReport.analytics.participationPercentageLabel"),
              cls: "col-sm-1 col-xs-1 row-padding half-string-column number-expanded-column text-center",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              renderer: function(data){
                  return (
                      <SkilltronUI.util.ProgressDisplayElement
                          height={50} width={50}
                          value={Math.round(Number(data.participationPercent.split('%')[0]))}
                          progressElementType="Circle"
                          ctrCls="org-report-percent"
                          setCompletionAccents={true}
                          identifier={"participation-percent-{0}".format(data[me.state.viewState === 0 ? "journeyId" : "moduleId"])}
                      />
                  );
              }
          },
          {
              key: "completionPercent",
              name: S.getLocaleText("orgReport.analytics.completionPercentageLabel"),
              cls: "col-sm-1 col-xs-1 row-padding half-string-column number-expanded-column text-center",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              renderer: function(data){
                  return (
                      <SkilltronUI.util.ProgressDisplayElement
                          height={50} width={50}
                          value={Math.round(Number(data.completionPercent.split('%')[0]))}
                          progressElementType="Circle"
                          ctrCls="org-report-percent"
                          setCompletionAccents={true}
                          identifier={"completion-percent-{0}".format(data["journeyId"])}
                      />
                  );
              }
          },
          {
              key: "avgPassPercentage",
              name: S.getLocaleText("orgReport.analytics.avgPassPercentageLabel"),
              cls: "col-sm-1 col-xs-1 row-padding half-string-column number-expanded-column text-center",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              rowInfoText : this.state?.lastUpdatedOn ? S.getLocaleText("orgReport.analytics.avgPassPercentageUpdatedOnMsg").format(moment(this.state?.lastUpdatedOn).format("DD-MM-YYYY"),moment(this.state?.lastUpdatedOn).format("hh:mm A")) :
                                 S.getLocaleText("orgReport.analytics.avgPassPercentageMsg"),
              renderer: function(data){
                if(data.scorecardId > 0)
                {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.avgPassPercentage.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"avg-pass-percent-{0}".format(data["journeyId"])}
                        />
                    )
                }
                else
                    return ("-");
            }
          }

      ];

        var drilldownColumns = [
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userFullName",
                name: S.getLocaleText("common.userFullName"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                }
            },
            {
                key: "email",
                name: S.getLocaleText("common.email"),
                cls: " break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "journeyType",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.journeyType"),
                cls: " break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "journeyElementsCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.journeyElementLabel"),
                cls: "text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER,
                renderer: function (data) {
                    return data.journeyElementsCount === 0 ? '0' : data.journeyElementsCount;
                }
            },
            {
                key: "elementCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.assignedElementsLabel"),
                cls: "text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER,
                renderer: function (data) {
                    return data.elementCount === 0 ? '0' : data.elementCount;
                }
            },
            {
                key: "enrollmentDate",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.enrollmentDate"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE
            },
            {
                key: "startDate",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.startDate"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE_TIME
            },
            {
                key: "dueDate",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.dueDate"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE
            },
            {
                key: "endDate",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.completionDate"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
                assessCompletionStatus: function (data) {
                    if (data["avgCompletionPercentage"] === 100 && data["endDate"]) {
                        return 1;
                    } else if(data["avgCompletionPercentage"] > "0") {
                        return -1;
                    } else {
                        return 0;
                    }
                }
            },
            {
                key: "participationPercent",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.participationLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return <SkilltronUI.util.ProgressDisplayElement
                        height={50}
                        value={Math.round(data.participationPercent)}
                        progressElementType="Circle"
                        setCompletionAccents={true}
                        identifier={"participation-level-{0}".format(data.keyId)}
                    />
                }
            },
            {
                key: "avgCompletionPercentage",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.completionLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return <SkilltronUI.util.ProgressDisplayElement
                        height={50}
                        value={Math.round(data.avgCompletionPercentage)}
                        progressElementType="Circle"
                        setCompletionAccents={true}
                        identifier={"completion-level-{0}".format(data.keyId)}
                    />;
                }
            },
            {
                key: "completionCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.completedElements"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.completionCount === 0 ? '0' : data.completionCount;
                }
            },
            {
                key: "assesmentCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.assesmentsLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER,
                renderer: function (data) {
                    return data.assesmentCount === 0 ? '0' : data.assesmentCount;
                }
            },
            {
                key: "averageScorePercentage",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.averageScoreLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(data.averageScorePercentage)}
                            progressElementType="Circle"
                            setCompletionAccents={true}
                            identifier={"pass-passPercentage-{0}".format(data.keyId)}
                        />
                    );
                }
            },
            {
                key: "passPercent",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.passLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(data.passPercent)}
                            progressElementType="Circle"
                            setCompletionAccents={true}
                            identifier={"pass-percent-{0}".format(data.keyId)}
                        />
                    );
                }
            },
            {
                key: "weightedScore",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.weightedScoreLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                rowInfoText: this.state?.lastScoreUpdatedOn ? S.getLocaleText("skillDetailedView.journey.analyticsView.lastUpdatedOn").format(moment(this.state?.lastScoreUpdatedOn).format("DD-MM-YYYY"),moment(this.state?.lastScoreUpdatedOn).format("hh:mm A"))
                                : S.getLocaleText("admin.liveClassDashboard.classDetail.lastUpdatedHeading").format('NA'),
                renderer: function (data) {
                    if(data?.weightedScore && data?.weightedScore !== '-')
                    {
                        return (
                            <SkilltronUI.util.ProgressDisplayElement
                                height={50} width={50}
                                value={Math.round(data.weightedScore)}
                                progressElementType="Circle"
                                setCompletionAccents={true}
                                identifier={"weighted-score-{0}".format(data.keyId)}
                            />
                        );
                    }
                    else
                        return ('-');
                }
            },
            {
                key: "result",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.status"),
                cls: "result-status date-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                rowInfoText: this.state?.lastScoreUpdatedOn ? S.getLocaleText("skillDetailedView.journey.analyticsView.lastUpdatedOn").format(moment(this.state?.lastScoreUpdatedOn).format("DD-MM-YYYY"),moment(this.state?.lastScoreUpdatedOn).format("hh:mm A"))
                                : S.getLocaleText("admin.liveClassDashboard.classDetail.lastUpdatedHeading").format('NA'),
                renderer: function ({result}) {
                    return (
                        <div className="result-container">
                            <div className={`result-indicator-${result}`}></div>
                            {result ? Skilltron.app.AppHelper.toTitleCase(result): '-'}
                        </div>
                    );
                }
            },
            {
                key: "viewScoreCard",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.scorecardPreviewLabel"),
                cls: "view-scorecard-container half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    if(data?.scorecardId > 0)
                    {
                        return (
                            <div className = "eye-icon-container" onClick={()=>me.displayScoreCard(data)}>
                                <AppIcon iconCls={"eye-icon"} ctrCls={"eye-icon-size"}/>
                            </div>
                        );
                    }
                    else
                    {
                        return ("-");
                    }
                }
            }
        ];

        if (this.state.viewState === 0){
            return mainTableColumns;
        }
        else if (this.state.viewState === 1) {
            return drilldownColumns;
        }
        else {
            // do nothing
        }

    },

    exportToExcel: function () {
        var me = this, data, dataToRender, summary = {}, exportTitle, journeyName, exportFileName;
        var excelColumns = this.getcolumnData().map(function(data){
          return {
            fieldDisplayName: data.name,
            fieldName: data.key
          }
        });
        switch (this.state.viewState) {
            case 0:
                dataToRender = JSON.parse(JSON.stringify(me.state.rowData));
                break;
            case 1:
                excelColumns = excelColumns.filter(data => data.fieldName !== 'viewScoreCard');
                dataToRender = JSON.parse(JSON.stringify(me.state.drilldownRowData));
                break;
            case 3:
            case 6:
                dataToRender = JSON.parse(JSON.stringify(me.state.drilldownModuleRowData));
                break;
            default:
                dataToRender = JSON.parse(JSON.stringify(me.state.rowData));
                break;
        }
        data = dataToRender.map(function (data){
            if (data.avgCompletionPercentage === 100 && data.endDate) {
                data['endDate'] = moment(data.endDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            }
            else if (data.startedOn !== null) {
                data['endDate'] = S.getLocaleText("orgReport.analytics.inProgressLabel");
            } else {
                data['endDate'] = S.getLocaleText("orgReport.analytics.notStartedLabel");
            }
           return data;
        });
        switch (this.state.viewState) {
            case 0:
                exportTitle = S.getLocaleText("orgReport.analytics.journeyEnrollmentAndTitleLabel");
                journeyName = "";
                exportFileName = "{0}-enrollments-{1}".format(S.getLocaleText('common.journey'), this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme");
                break;
            case 1:
                exportTitle = S.getLocaleText("orgReport.analytics.dataForJourneyesUnderSkillTitleLabel").format(this.state.drilldownjourneyName);
                journeyName = "";
                exportFileName = "{0}-under-{1}-{2}".format(S.getLocaleText('common.journeys'), this.state.drilldownjourneyName, this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme");
                break;
            default:
                exportTitle = "";
                journeyName = "";
                break;
        }
        summary["Title"] = exportTitle;
        (this.state.viewState === 3 || this.state.viewState === 6) ? summary["Skill name:"] = journeyName : "";
        summary["Data context:"] = this.props.reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesLabel") : S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel");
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
                reportDetail: "Journey Level",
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
                        reportDetail: "Journey Level",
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

    },

    displayScoreCard: function(data){
        this.setState({
            showScoreCard: true,
            scorecardUserDetails : {
                scorecardId: data?.scorecardId,
                userDetails:{
                    userId: data.userId,
                    dbPointer: this.props.user.dbPointer,
                    userName: data.userName,
                    firstName: data.firstName,
                    lastName: data.lastName
                }}
        })
    },

    hideScoreCard: function(){
        this.setState({
            showScoreCard: false
        })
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


});
