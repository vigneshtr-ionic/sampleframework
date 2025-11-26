Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.OrganizationAnalyticsView = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        selectedManagerType: React.PropTypes.number
    },

    getInitialState: function () {
        this.tabs = [S.getLocaleText("orgReport.analytics.dashboardLabel"),
            S.getLocaleText("orgReport.analytics.directReporteesLabel"),
            S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel"),
            S.getLocaleText("orgReport.analytics.directReporteesSkillsLabel"),
            S.getLocaleText("orgReport.analytics.directReporteesModulesLabel")
            ];

        return {
            viewState: 2, // 1  - Dashboard
            additionalTabs: [],
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            reporteeCount: {directReporteeCount: 0, allReporteeCount: 0},
            directreporteesAssesmentUserCount: 0,
            indirectreporteesAssesmentUserCount: 0,
            chartData: {
                direct: {
                    skillCount: 0,
                    moduleCount: 0,
                    journeyCount: 0,
                    assesmentCount: 0,
                    moduleParticipationCount: 0,
                    moduleCompletionCount: 0,
                    assesmentPassCount: 0,
                    assesmentAverageScore: 0
                },
                overall: {
                    skillCount: 0,
                    moduleCount: 0,
                    journeyCount: 0,
                    assesmentCount: 0,
                    moduleParticipationCount: 0,
                    moduleCompletionCount: 0,
                    assesmentPassCount: 0,
                    assesmentAverageScore: 0
                }
            },
            updateKey: new Date().valueOf()
        };
    },

    componentWillMount: function () {
        this.onDataSelection(S.getLocaleText("orgReport.analytics.directReporteesLabel"), 1)
    },

    componentDidMount: function () {
        this.getReporteesCount();
        this.getOrganizationCountsForDirectReportees();
        this.getOrganizationCountsForAllReportees();
    },

    getOrganizationCountsForDirectReportees: function () {
        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getOrganisationReportAggregateCounts");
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
                reportDetail: "Organizational Count for Direct Reportee",
                reportLevel: 1
            }
        })
        var startTime = new Date();
        var getDirectReporteesCountsOperation = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            parameterString: JSON.stringify({
                managerId: this.props.user.userId,
                managerTypeId: this.props.selectedManagerType,
                reporteeType: 1
            }),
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
                        reportDetail: "Organizational Count for Direct Reportee",
                        reportLevel: 1
                    }
                })
                var response = JSON.parse(data);
                response['assesmentPassCount'] = (Math.round(response['assesmentPassPercentage']));
                response['moduleParticipationCount'] = (Math.round(response['moduleParticipationPercentage']));
                response['moduleCompletionCount'] = (Math.round(response['moduleCompletionPercentage']));
                var chartData = me.state.chartData;
                chartData.direct = response;
                me.setState({
                    chartData: chartData,
                    directreporteesAssesmentUserCount: response['assesmentUserCount'],
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    updateKey: new Date().valueOf()
                });
            }
        });
        getDirectReporteesCountsOperation.submitRequest();
    },

    getOrganizationCountsForAllReportees: function () {
        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getOrganisationReportAggregateCounts");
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
                reportDetail: "Organizational Count for All Reportees",
                reportLevel: 1
            }
        })
        var startTime = new Date();
        var getAllReporteesCountsOperation = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            parameterString: JSON.stringify({
                managerId: this.props.user.userId,
                managerTypeId: this.props.selectedManagerType,
                reporteeType: 2
            }),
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
                        reportDetail: "Organizational Count for All Reportees",
                        reportLevel: 1
                    }
                })
                var response = JSON.parse(data);
                var chartData = me.state.chartData;
                response['assesmentPassCount'] = (Math.round(response['assesmentPassPercentage']));
                response['moduleParticipationCount'] = (Math.round(response['moduleParticipationPercentage']));
                response['moduleCompletionCount'] = (Math.round(response['moduleCompletionPercentage']));
                chartData.overall = response;
                me.setState({
                    chartData: chartData,
                    indirectreporteesAssesmentUserCount: response['assesmentUserCount'],
                    updateKey: new Date().valueOf()
                });
            }
        });
        getAllReporteesCountsOperation.submitRequest();
    },

    goToDashboard: function () {
        var params = {
            ctrCls: "",
            iconCls: "",
            isClosable: true,
            tabName: S.getLocaleText("admin.administrationView.dashboard"),
            active: (this.state === null || this.state.viewState === 1),
            data: 1
        };
        this.checkAndAddTab(1, params)
    },

    render: function () {
        // var tabOptions = [{
        //     ctrCls: "",
        //     iconCls: "",
        //     name: S.getLocaleText("admin.administrationView.dashboard"),
        //     active: (this.state === null || this.state.viewState === 1),
        //     data: 1
        // }];
        var tabOptions = [];
        tabOptions = tabOptions.concat(this.state.additionalTabs);

        tabOptions.forEach(function(tabData){
          tabData['active'] = tabData.data === this.state.viewState
        }, this);

        var tabs = <TabbedComponent tabs={tabOptions} onTabSelection={this.onTabSelection}
                                    onClose={this.removeTab} key={tabOptions.length}
                                    ctrCls="landing-page-tab-switcher new-tabs-container org-report-tabs"/>;

        var tabData = this.state.additionalTabs.find(function(data){
          return data.data === this.state.viewState
        }, this);

        var toRender = "";
        switch (true) {
            case (this.state.viewState === 1):
                toRender = this.renderCharts();
                break;
            case (this.state.viewState > 1):
                toRender = this.renderDataTables(tabData)
                break;
            default:
                toRender = <div className={"default-tab"}>
                </div>;
        }
        return (<div className={"organizational-report"}>
            {tabs}
            <div className={"current-tab-content"}>
                {toRender}
            </div>
        </div>);
    },

    renderDataTables: function(tabData){
      var me = this, toRender = "";
      switch (true) {
          case (tabData.data === 2):
              toRender = (<Scrollbars>
                            <SkilltronUI.view.organizationalanalytics.IndentedReportTables user={this.props.user} key={"{0}-{1}".format(tabData.name , tabData.tabData.data)} user={this.props.user} goToDashboard={this.goToDashboard} {...tabData.tabData} />
                         </Scrollbars>);
              break;
          case (tabData.data === 3):
              toRender = (<Scrollbars>
                            <SkilltronUI.view.organizationalanalytics.UDFLevelDrilldown key={"{0}-{1}".format(tabData.name , tabData.tabData.data)} user={this.props.user} {...tabData.tabData} />
                         </Scrollbars>);
              break;
          case (tabData.data === 4 || tabData.data === 5):
              toRender = (<Scrollbars>
                            <SkilltronUI.view.organizationalanalytics.SkillLevelDrilldown user={this.props.user} assessmentUserCount={tabData.tabData.reporteeType === 1 ? me.state.directreporteesAssesmentUserCount : me.state.indirectreporteesAssesmentUserCount} key={"{0}-{1}".format(tabData.name , tabData.tabData.data)} {...tabData.tabData} />
                         </Scrollbars>);
              break;
          case ([6,7,10,11,12,13].contains(tabData.data)):
              toRender = (<Scrollbars>
                        <SkilltronUI.view.organizationalanalytics.ModuleLevelDrilldown user={this.props.user} key={"{0}-{1}".format(tabData.name , tabData.tabData.data)} {...tabData.tabData} />
                         </Scrollbars>);
              break;
          case ([8,9,14,15,16,17].contains(tabData.data)):
              toRender = (<Scrollbars>
                            <SkilltronUI.view.organizationalanalytics.AssessmentLevelDrilldown user={this.props.user} assessmentUserCount={tabData.tabData.reporteeType === 1 ? me.state.directreporteesAssesmentUserCount : me.state.indirectreporteesAssesmentUserCount} key={"{0}-{1}".format(tabData.name , tabData.tabData.data)} {...tabData.tabData} />
                         </Scrollbars>);
              break;
          case (tabData.data === 18 || tabData.data === 19):
              toRender = (<Scrollbars>
                  <SkilltronUI.view.organizationalanalytics.JourneyLevelDrilldown user={this.props.user} toIncludeIndirectReportees={tabData.tabData.reporteeType === 2} key={"{0}-{1}".format(tabData.name , tabData.tabData.data)} {...tabData.tabData} />
              </Scrollbars>);
              break;
          default:
              toRender = <div className="full-width full-height">{S.getLocaleText("orgReport.analytics.underDevelopmentMsg")}</div>;
      }

      return toRender
    },

    renderCharts: function () {
        var chartData = this.state.chartData;
        var contentChartProp = {
            direct: [chartData.direct.skillCount, chartData.direct.moduleCount, chartData.direct.journeyCount, chartData.direct.assesmentCount],
            overall: [chartData.overall.skillCount, chartData.overall.moduleCount, chartData.overall.journeyCount, chartData.overall.assesmentCount]
        };
        var contentCharts = <SkilltronUI.view.organizationalanalytics.ReportChart user={this.props.user}
                                                                                  onDataSelection={this.onDataSelection}
                                                                                  ctrCls={"col-xs-4"}
                                                                                  categories={[S.getLocaleText("common.conditionalSkills"), S.getLocaleText("common.modules"), S.getLocaleText("common.journeys"), S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.Assessments")]}
                                                                                  chartHeading={S.getLocaleText("orgReport.contentDistribution.headingText")}
                                                                                  toolTipTitleValue={S.getLocaleText("orgReport.contentDistribution.infoText")}
                                                                                  key={"content-{0}".format(this.state.updateKey)}
                                                                                  selectedManagerType={this.props.selectedManagerType}
                                                                                  chartCounts={contentChartProp}
                                                                                  labelFormat={'{point.y:.0f}'}
                                                                                  maxAxis={null}
                                                                                  loadingState={this.state.loadingState}
                                                                                  userContext={this.props.userContext}/>;
        var engagementChartProp = {
            direct: [chartData.direct.moduleParticipationCount, chartData.direct.moduleCompletionCount],
            overall: [chartData.overall.moduleParticipationCount, chartData.overall.moduleCompletionCount]
        };
        var engagementCharts = <SkilltronUI.view.organizationalanalytics.ReportChart
            onDataSelection={this.onDataSelection}
            key={"engagement-{0}".format(this.state.updateKey)}
            ctrCls={"col-xs-3"}
            labelFormat={'{point.y:.0f}%'}
            maxAxis={100}
            chartHeading={S.getLocaleText("orgReport.analytics.engagementRatioHeaderMsg")}
            toolTipTitleValue={S.getLocaleText("orgReport.engagementRatios.infoText")}
            categories={[S.getLocaleText("orgReport.analytics.participationLabel"), S.getLocaleText("orgReport.analytics.completionLabel")]}
            chartCounts={engagementChartProp}
            loadingState={this.state.loadingState}
            selectedManagerType={this.props.selectedManagerType} user={this.props.user}
            userContext={this.props.userContext}/>;

        var assessmentChartProp = {
            direct: [chartData.direct.assesmentAverageScore, chartData.direct.assesmentPassCount],
            overall: [chartData.overall.assesmentAverageScore, chartData.overall.assesmentPassCount]
        };
        var assessmentPassData = <SkilltronUI.view.organizationalanalytics.ReportChart
            onDataSelection={this.onDataSelection}
            labelFormat={'{point.y:.0f}%'}
            maxAxis={100}
            ctrCls={"col-xs-3"}
            chartHeading={S.getLocaleText("orgReport.analytics.assessmentPercentageHeaderLabel")}
            toolTipTitleValue={S.getLocaleText("orgReport.assessmentPercentages.infoText")}
            categories={[S.getLocaleText("orgReport.analytics.averageScoreLabel"), S.getLocaleText("orgReport.analytics.peoplePassedLabel")]}
            key={"assessment-{0}".format(this.state.updateKey)}
            chartCounts={assessmentChartProp}
            loadingState={this.state.loadingState}
            userContext={this.props.userContext} user={this.props.user}
            selectedManagerType={this.props.selectedManagerType}/>;

        return <div className={"chart-dashboard"}>
            <div className={"charts-container"}>
                {contentCharts}
                {engagementCharts}
                {assessmentPassData}
            </div>
            {this.renderReporteesCount()}
        </div>;
    },

    onTabSelection: function (tabIndex , tabDataIndex) {
        this.setState({
            viewState: tabDataIndex
        })
    },

    getReporteesCount: function () {
        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getReporteesCount/{0}/{1}".format(me.props.user.userId, me.props.selectedManagerType));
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
                reportDetail: "Reportees Count",
                reportLevel: 1
            }
        })
        var startTime = new Date();
        var getReporteesCountOperation = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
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
                        reportDetail: "Reportees Count",
                        reportLevel: 1
                    }
                })
                var response = JSON.parse(data);
                me.setState({
                    reporteeCount: response,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });

            }
        });
        getReporteesCountOperation.submitRequest();
    },

    renderReporteesCount: function () {
        var loadingCls = (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) ? "loading-view" : "";
        var me = this;
        return <div className={"reportee-count-detail " + loadingCls}>
            <div className={"reportee-block direct-reportees"}>
                <div className={"col-xs-12 block-content no-padding"}>
                    <div className={"color-indicator direct"}>
                    </div>
                    <div className={"reportee-label show-loading-placeholder"}>
                        {S.getLocaleText("orgReport.analytics.directReporteesCountLabel").format(this.state.reporteeCount.directReporteeCount)}
                    </div>
                </div>
                <div className={"reportee-button-block"}>
                    <span className={"info-icon"} data-placement="auto-right" title={S.getLocaleText("orgReport.directReportee.infoText")}><AppIcon iconCls="icon-info" /></span>
                    <AppButton buttonLabel="orgReport.analytics.reportByReporteeBtnLabel" clickHandler={me.onDataSelection.bind(this , S.getLocaleText("orgReport.analytics.directReporteesLabel") , 1)}/>
                </div>
            </div>
            <div className={"reportee-block all-reportees"}>
                <div className={"col-xs-12  block-content no-padding"}>
                    <div className={"color-indicator indirect"}>
                    </div>
                    <div className={"reportee-label show-loading-placeholder"}>
                        {S.getLocaleText("orgReport.analytics.everyOneUnderMeCountLabel").format(this.state.reporteeCount.allReporteeCount)}
                    </div>
                </div>
                <div className={"reportee-button-block"}>
                    <span className={"info-icon"} data-placement="auto-right" title={S.getLocaleText("orgReport.allReportee.infoText")}><AppIcon iconCls="icon-info" /></span>
                    <AppButton buttonLabel="orgReport.analytics.reportByUserAttributeLabel" clickHandler={me.onDataSelection.bind(this , S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel") , 2)}/>
                </div>
            </div>
        </div>
    },

    checkAndAddTab: function (tabNumber , params) {
        var additionalTabs = this.state.additionalTabs;
        var existingRecord = additionalTabs.find(function (tab) {
            return tab.data === tabNumber;
        });
        if (!existingRecord) {
            tabData = {
                ctrCls: "",
                iconCls: "",
                isClosable: tabNumber !== 2,
                name: this.tabs[tabNumber - 1],
                active: (this.state === null || this.state.viewState === tabNumber),
                data: tabNumber
            };
            if(params){
              tabData['tabData'] = params;
              tabData['name'] = params.tabName;
            }
            additionalTabs.push(tabData);
        }
        this.setState({
            additionalTabs: additionalTabs,
            viewState: tabNumber
        });
    },

    onDataSelection: function(tab , reporteeType){
      var params = {
        managerTypeId: this.props.selectedManagerType,
        managerId: this.props.user.userId,
        reporteeType: reporteeType
      } , tabNumber = 0;
      switch (tab) {
          case S.getLocaleText("orgReport.analytics.directReporteesLabel"):
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportByUser";
              params["heading"] = S.getLocaleText("orgReport.analytics.dataForDirectReporteeLabel");
              params["tabName"] = S.getLocaleText("orgReport.analytics.reportByReportTreeLabel");
              tabNumber = 2;
              break;
          case S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel"):
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportByUser";
              params["heading"] = S.getLocaleText("orgReport.analytics.dataForEveryOneUnderMeLabel");
              params["tabName"] = S.getLocaleText("orgReport.analytics.reportByUserAttributeTabLabel");
              tabNumber = 3;
              break;
          case S.getLocaleText("common.skills"):
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportBySkills";
              params["tabName"] = "{0} - {1}".format(reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesLabel") : S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel") , S.getLocaleText("common.skills"));
              params["drilldownHeading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName");
              tabNumber = reporteeType === 1 ? 4 : 5;
              break;
          case S.getLocaleText("common.modules"):
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportBySkills";
              params["heading"] = S.getLocaleText("orgReport.analytics.DataForModulesLabel");
              params["tabName"] = reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesModulesLabel") : S.getLocaleText("orgReport.analytics.everyOneUnderMeModulesLabel");
              params["drilldownHeading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName");
              tabNumber = reporteeType === 1 ? 6 : 7;
              break;
          case S.getLocaleText("common.journeys"):
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportBySkills";
              params["heading"] = S.getLocaleText("orgReport.analytics.DataForJourneyesLabel");
              params["tabName"] = reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesJourneyesLabel") : S.getLocaleText("orgReport.analytics.everyOneUnderMeJourneyesLabel");
              params["drilldownHeading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName");
              tabNumber = reporteeType === 1 ? 18 : 19;
              break;
          case S.getLocaleText("orgReport.analytics.participationLabel"):
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportBySkills";
              params["heading"] = S.getLocaleText("orgReport.analytics.DataForModulesLabel");
              params["isParticipation"] = 0; // Remove Participation filter
              params["tabName"] = reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesParticipationLbl") : S.getLocaleText("orgReport.analytics.everyOneUnderMeParticipationLbl");
              params["drilldownHeading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName");
              tabNumber = reporteeType === 1 ? 10 : 11;
              break;
          case S.getLocaleText("orgReport.analytics.completionLabel"):
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportBySkills";
              params["heading"] = S.getLocaleText("orgReport.analytics.DataForModulesLabel");
              params["isComplete"] = 0; // Remove Completion filter
              params["tabName"] = reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteeCompletionLbl") : S.getLocaleText("orgReport.analytics.everyOneUnderMeCompletionLbl");
              params["drilldownHeading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName");
              tabNumber = reporteeType === 1 ? 12 : 13;
              break;
          case S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.Assessments") :
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportBySkills";
              params["heading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName").format(S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.Assessments"));
              params["tabName"] = reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteeAssessmentsLbl") : S.getLocaleText("orgReport.analytics.everyOneUnderMeAssessmentsLbl");
              params["drilldownHeading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName");
              tabNumber = reporteeType === 1 ? 8 : 9;
              break;
          case S.getLocaleText("orgReport.analytics.peoplePassedLabel"):
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportBySkills";
              params["heading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName").format(S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.Assessments"));
              params["tabName"] = reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesPeoplePassedLbl") : S.getLocaleText("orgReport.analytics.everyOneUnderMePeoplePassedLbl");
              params["drilldownHeading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName");
              params["result"] = "Pass";
              tabNumber = reporteeType === 1 ? 14 : 15;
              break;
          case S.getLocaleText("orgReport.analytics.averageScoreLabel"):
              params["serviceUrl"] = "api/organisationalanalytics/getOrganisationReportBySkills";
              params["heading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName").format(S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.Assessments"));
              params["tabName"] = reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesAvgScoreLbl") : S.getLocaleText("orgReport.analytics.everyOneUnderMeAvgScoreLbl");
              params["drilldownHeading"] = S.getLocaleText("orgReport.analytics.drillDownHeadingName");
              tabNumber = reporteeType === 1 ? 16 : 17;
              break;
          default:
              toRender = <div className={"default-tab"} />;
      };
      this.checkAndAddTab(tabNumber , params);
    },

    removeTab: function (tabNumber) {
        var additionalTabs = this.state.additionalTabs;
        var tabIndex = additionalTabs.findIndex(function (tab) {
            return tab.data === tabNumber;
        });
        var existingRecord = additionalTabs.findAndRemove(function (tab) {
            return tab.data === tabNumber;
        });
        var activatelastTab = (this.state.additionalTabs.length === 0 || this.state.viewState === 1) ? 2 : this.state.additionalTabs[this.state.additionalTabs.length - 1].data;
        if (existingRecord) {
            var viewState = (tabIndex > 1) ? tabIndex - 1 : 1;
            this.setState({
                additionalTabs: additionalTabs,
                viewState: activatelastTab
            });
        }
    }
});
