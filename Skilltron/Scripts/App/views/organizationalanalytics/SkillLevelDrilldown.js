Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.SkillLevelDrilldown = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        managerTypeId: React.PropTypes.number,
        managerId: React.PropTypes.number,
        reporteeType: React.PropTypes.number,
        tabName: React.PropTypes.string
    },

    getInitialState: function () {
      return {
        viewState: 0,
        isDownloading: false,
        drilldownSkillName: "",
        drilldownSkillId: 0
      }
    },

    componentDidMount: function () {
      this.getRowData(null,0);
    },

    getRowData: function(key,skillData){
      var me = this, serverUrl,
      parameters = {
        managerTypeId: this.props.managerTypeId,
        managerId: this.props.managerId,
        reporteeType: this.props.reporteeType
      };

      this.setState({
        drilldownSkillName: skillData.skillName,
          drilldownSkillId: skillData.skillId,
        selectedSkillParams: {
          skillName: skillData.skillName
        },
        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
      });

        parameters['skillId'] = skillData !== 0 ? skillData.skillId : null;
        parameters['moduleId'] = skillData.moduleId ? skillData.moduleId : null;

        switch (key) {
            case null:
                serverUrl = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getOrganisationReportBySkills");
                break;
            case "userCount":
                serverUrl = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getOrganisationReportCompletionDetailsForModule");
                parameters['timezoneOffsetInMins'] = new Date().getTimezoneOffset();
                break;
            case "skillName":
            case "moduleCount":
                serverUrl = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getOrganisationReportByModules");
                break;
            default:
                serverUrl = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getOrganisationReportBySkills");
                break;
        }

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
                serviceUrl: serverUrl,
                reportDetail: "Skill Level",
                reportLevel: 1
            }
        })
        var startTime = new Date();

      var getDataForTables = new Heuristix.AjaxCaller({
          serviceUrl: serverUrl,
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
                    serviceUrl: serverUrl,
                    reportDetail: "Skill Level",
                    reportLevel: 1
                }
            })
              var result = JSON.parse(data);
              switch (key) {
                  case null:
                      me.setState({
                          loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                          rowData : result.map(function(data , index){
                              data['id'] = index + 1;
                              data['participationPercent'] = "{0}%".format(Math.round(data.participationPercentage));
                              data['completionPercent'] = "{0}%".format(Math.round(data.completionPercentage));
                              data['passPercentage'] = data.assesmentCount === 0 ? '-' : "{0}%".format(Math.round(data.passPercentage));
                              data['averageScore'] = data.assesmentCount === 0 ? '-' : "{0}%".format(Math.round(data.averageScore));
                              data['assesmentCount'] = data.assesmentCount === 0 ? '-' : data.assesmentCount;
                              data['assesmentUserCount'] = data.assesmentUserCount === 0 ? '-' : data.assesmentUserCount;
                              data['userCount'] = data.userCount === 0 ? '-' : data.userCount;
                              data['moduleCount'] = data.moduleCount === 0 ? '-' : data.moduleCount;
                              return data;
                          })
                      });
                      break;
                  case "userCount":
                      me.setState({
                          viewState: skillData.moduleId ? 3 : 6,
                          drilldownModuleRowData: result.map(function(data , index){
                              var assesments = [], assesmentPercentage = 0, assesmentResult, assesmentResultPass = 0, assesmentResultFail = 0, assesmentCount = 0, assesmentDetail;
                              data['id'] = index + 1;
                              data['userId'] = index;
                              data['completedOn'] = data.completedOn === null ? 0 : data.completedOn;
                              data['publishedOn'] = data.publishedOn === null ? 0 : moment(data.publishedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                              data['completionPercentage'] = "{0}%".format(data.completionPercentage === 0 ? 0 : Math.round(data.completionPercentage));
                              assesmentDetail = JSON.parse(data.assesmentDetail);
                              var moduleType = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function(moduleData){
                                  return moduleData.moduleType === data.moduleType;
                              });
                              data['moduleType'] = moduleType.typeName;
                              if (assesmentDetail === null){
                                  assesments = [];
                                  assesmentPercentage = '-';
                              }
                              else {
                                  assesmentDetail.forEach(function (assesmentData) {
                                      assesments = assesments.concat(assesmentData.Activity_Name);
                                      assesmentPercentage = assesmentPercentage + (assesmentData.UserScorePercentage === null ? 0 : assesmentData.UserScorePercentage);
                                      assesmentCount = assesmentData.UserScorePercentage !== null ? (assesmentCount + 1) : assesmentCount
                                      switch (assesmentData.Result) {
                                          case "Pass":
                                              assesmentResultPass += 1;
                                              break;
                                          case "Fail":
                                              assesmentResultFail += 1;
                                              break;
                                          default:
                                              assesmentResult = null;
                                              break;
                                      }
                                  });
                                  if (assesmentDetail.length === 1) {
                                      if (assesmentDetail[0].Result === "Pass") {
                                          assesmentResult = S.getLocaleText("orgReport.analytics.passLabel");
                                      } else if (assesmentDetail[0].Result === "Fail") {
                                          assesmentResult = S.getLocaleText("orgReport.analytics.failLabel");
                                      } else {
                                          assesmentResult = '-';
                                      }
                                  }
                                  else if (assesmentResultPass > 0 && assesmentResultFail > 0) {
                                      assesmentResult = S.getLocaleText("orgReport.analytics.passAndFailCountLabel").format(assesmentResultPass, assesmentResultFail);
                                  }
                                  else if (assesmentResultPass > 0) {
                                      assesmentResult = assesmentResultPass === 1 ? S.getLocaleText("orgReport.analytics.passLabel") : S.getLocaleText("orgReport.analytics.passCountLabel").format(assesmentResultPass);
                                  }
                                  else if (assesmentResultFail > 0) {
                                      assesmentResult = assesmentResultFail === 1 ? S.getLocaleText("orgReport.analytics.failLabel") : S.getLocaleText("orgReport.analytics.failCountLabel").format(assesmentResultFail);
                                  }
                                  else {
                                      assesmentResult = null;
                                  }

                                  assesmentPercentage = assesmentCount === 0 ? '-' : assesmentPercentage / assesmentCount;
                              }
                              data["assesments"] = (assesments.length === 0 || assesmentResult === null) ? '-' : assesments.length;
                              data["assesmentPercentage"] = assesmentPercentage === '-' ? '-' : "{0}%".format(assesmentPercentage === 0 ? 0 : Math.round(assesmentPercentage));
                              data["assesmentResult"] = (assesments.length === 0 || assesmentResult === null) ? '-' : assesmentResult;
                              return data;
                          }),
                          loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                      });
                      break;
                  case "skillName":
                  case "moduleCount":
                      me.setState({
                          viewState: 1,
                          drilldownRowData: result.map(function(data , index){
                              data['id'] = index + 1;
                              data['participationPercent'] = "{0}%".format(data.participationCount === 0 ? 0 : Math.round(data.participationCount * 100/ data.userCount));
                              data['completionPercent'] = "{0}%".format(data.completionCount === 0 ? 0 : Math.round(data.completionCount * 100/ data.userCount));
                              data['passPercentage'] = data.assesmentCount === 0 ? '-' : "{0}%".format(data.passPercentage === 0 ? 0 : Math.round(data.passPercentage));
                              data['averageScore'] = data.assesmentCount === 0 ? '-' : "{0}%".format(Math.round(data.averageScore));
                              data['assesmentUserCount'] = data.assesmentCount === 0 ? '-' : data.assesmentUserCount;
                              data['assesmentCount'] = data.assesmentCount === 0 ? '-' : data.assesmentCount;
                              return data;
                          }),
                          loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                      });
                      break;
                  default:
                      me.setState({
                          loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                          rowData : result.map(function(data , index){
                              data['id'] = index;
                              data['participationPercent'] = "{0}".format(Math.round(data.participationPercentage));
                              data['completionPercent'] = "{0}%".format(Math.round(data.completionPercentage));
                              data['passPercentage'] = "{0}%".format(data.passPercentage === 0 ? 0 : Math.round(data.passPercentage));
                              data['averageScore'] = "{0}".format(Math.round(data.averageScore));
                              data['assesmentUserCount'] = "{0}".format(data.assesmentCount === 0 ? '-' : data.assesmentUserCount);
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

      var headingtext, viewState, skillName, skillId;

       switch (true) {
           case (this.state.viewState === 1):
           case (this.state.viewState === 6):
             headingText = {
                 normal: (S.getLocaleText("orgReport.analytics.dataForSkillHeaderLabel").format(this.state.viewState === 1 ? S.getLocaleText("common.modules") : S.getLocaleText("common.learners"))),
                 highlighted: (this.state.selectedSkillParams.skillName)
             };
             viewState = 0;
             skillName = '';
               skillId = 0;
             break;
           case (this.state.viewState >= 2):
               headingText = {
                   normal: (S.getLocaleText("orgReport.analytics.dataForSkillHeaderLabel").format(S.getLocaleText("common.learners"))),
                   highlighted: (this.state.drilldownSkillName)
               };
             viewState = 1;
             skillName = this.state.drilldownSkillName;
               skillId = this.state.skillId ? this.state.skillId : this.state.drilldownSkillId;
             break;
           default:
               headingText = {
                   normal: (S.getLocaleText("orgReport.analytics.dataForSkillDefaultLabel")),
                   highlighted: (S.getLocaleText("common.skills"))
               };
              viewState = 0;
              skillName = '';
         }



      return (
        <div className="tab-table-ctr">
          <div className="heading-ctr">
                 <div className="heading-and-back-ctr">
                  {this.state.viewState === 0 ? null : <AppButton buttonIconCls="icon-back" clickHandler={this.toggleViewState.bind(null , "", viewState, skillName, skillId)}/>}
                  <div>{headingText.normal} <b><i>{headingText.highlighted}</i></b></div>
                 </div>
                 {(this.state.viewState === 2 || this.state.viewState === 5) ? null : <AppButton buttonLabel="common.exportToExcel" buttonIconCls="icon-download" disabled={this.state.isDownloading} clickHandler={this.exportToExcel}/>}
          </div>
          {
            this.renderAnalyticsView()
          }
        </div>
      );
    },

    renderAnalyticsView: function(){
      var toRender, assignRowData, assignIdentifierColumn,defaultSortColumn;
        if (this.state.viewState === 0){
            assignRowData = 'rowData';
            assignIdentifierColumn = 'skillId';
            defaultSortColumn = 'completionPercent';
        }
        else if (this.state.viewState === 3 || this.state.viewState === 6) {
            assignRowData = 'drilldownModuleRowData';
            assignIdentifierColumn = 'userId';
            defaultSortColumn = 'completionPercentage';
        }
        else {
            assignRowData = 'drilldownRowData';
            assignIdentifierColumn = 'moduleId';
            defaultSortColumn = 'completionPercent';
        }
      switch (this.state.viewState) {
          case (2):
            toRender = (<SkilltronUI.view.organizationalanalytics.SelfPacedModuleLevelDrilldown serviceUrl = {"api/organisationalanalytics/GetOrganisationReportByActivitiesForModule"}
                                                                                                user={this.props.user}
                                                                                                serviceParams = {this.state.drilldownParams}/>);
            break;
          case (5):
            toRender = (<Scrollbars>
                          <SkilltronUI.view.organizationalanalytics.ClassroomModuleLevelDrilldown user={this.props.user} {...this.state.drilldownParams} />
                       </Scrollbars>);
            break;
          default:
              toRender = (<SkilltronUI.util.SearchWidget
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
                  hideBottomButtons={true} />);
        }

        return toRender;

    },

    toggleViewState: function(ev, viewState , drilldownSkillName, drilldownParams, drilldownSkillId){
      var state = {
        viewState: viewState,
        drilldownSkillName: drilldownSkillName,
        drilldownSkillId: drilldownSkillId,
        drilldownParams: drilldownParams
      };
      this.setState(state);
    },

    getcolumnData: function(){
      var me = this;
      var moduleTypesArray = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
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
            key: "skillName",
            name: S.getLocaleText("orgReport.analytics.skillNameLabel"),
            cls: "col-sm-4 col-xs-4 row-padding name-column",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function(data){
                var clsName = data.moduleCount === 0 ? "" : "clickable";
                return (<div className="clickable-ctr">
                            {me.state.drilldownSkillId === data.skillId ? <div className="animated-spinner-2"/> : null}
                            <div className={clsName}>{data.skillName}</div>
                        </div>)
            },
            isClickable: function(data){
              return data.moduleCount !== 0
            },
            onClick: me.getRowData.bind(this,"skillName")
        },
        {
            key: "moduleCount",
            name: "# {0}".format(S.getLocaleText('common.modules')),
            cls: "col-sm-2 col-xs-2 row-padding",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER,
            isClickable: function(data){
                return (data.moduleCount !== 0 && data.moduleCount !== "-")
            },
            onClick: me.getRowData.bind(this,"moduleCount")
        }];

        var drilldownColumns = [{
            key: "id",
            name: S.getLocaleText("orgReport.analytics.serialNumberLabel"),
            cls: "col-sm-4 col-xs-4 row-padding name-column invisible",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER
          },
          {
              key: "moduleName",
              name: S.getLocaleText("orgReport.analytics.moduleNameLabel"),
              cls: "col-sm-5 col-xs-5 row-padding name-column",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING,
              renderer: function(data){
                  var moduleType = moduleTypesArray.find(function(moduleData){
                    return moduleData.moduleType === data.moduleType;
                  });
                  var clsName = moduleType.moduleType === 2 ? "" : "clickable"; // To be changed once Live Module Implemented
                  return (
                  <div className="module-name-ctr">
                    <div onClick={moduleType.moduleType === 2 ? "" : me.toggleViewState.bind(null, "" , (1 + data.moduleType)  , data.moduleName ,{
                        managerTypeId: me.props.managerTypeId,
                        managerId: me.props.managerId,
                        reporteeType: me.props.reporteeType,
                        moduleId: data.moduleId
                    })} className={clsName}>{data.moduleName}</div>
                    <div className="module-name">{"({0})".format(moduleType.typeName)}</div>
                  </div>);
              }
          }
        ];

        var drilldownModuleColumns = [{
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
                cls: "half-string-column student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userFullName",
                name: S.getLocaleText("common.userFullName"),
                cls: "half-string-column student-name-ctr course-name-ctr row-padding",
                sortable: true,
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
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "moduleType",
                name: S.getLocaleText("orgReport.analytics.moduleTypeLabel"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "enrollmentType",
                name: S.getLocaleText("orgReport.analytics.enrollmentTypeLabel"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "publishedOn",
                name: S.getLocaleText("orgReport.analytics.enrolledOnLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
            },
            {
                key: "completedOn",
                name: S.getLocaleText("orgReport.analytics.completedOnStatusLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding completed-status text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
                assessCompletionStatus: function (data) {
                    if (data.completionPercentage === "100%" && data.completedOn) {
                        return 1;
                    }
                    else if (data.startedOn !== null) {
                        return -1;
                    } else {
                        return 0;
                    }
                }
            },
            {
                key: "completionPercentage",
                name: S.getLocaleText("orgReport.analytics.completionPercentageLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data){
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.completionPercentage.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"module-completion-percent-{0}".format(data["userId"])}
                        />
                    );
                }
            },
            {
                key: "assesments",
                name: S.getLocaleText("orgReport.analytics.assessmentsLabel"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER
            },
            {
                key: "assesmentPercentage",
                name: S.getLocaleText("orgReport.analytics.assessmentScorePercentageLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data){
                    return (
                        (data.assesments === 0 || data.assesmentPercentage === '-') ? '-' : <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.assesmentPercentage.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"assesment-score-percent-{0}".format(data["userId"])}
                        />
                    );
                }
            },
            {
                key: "assesmentResult",
                name: S.getLocaleText("orgReport.analytics.assessmentResultLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding half-string-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var assesmentResult;
                    switch (data.assesmentResult) {
                        case S.getLocaleText("orgReport.analytics.passLabel"):
                            assesmentResult = (<AppIcon ctrCls={"action"}  iconCls={"icon-correct"} />);
                            break;
                        case S.getLocaleText("orgReport.analytics.failLabel"):
                            assesmentResult = (<AppIcon ctrCls={"secondary-button"}  iconCls={"icon-wrong"} />);
                            break;
                        default:
                            assesmentResult = data.assesmentResult;
                            break;
                    }
                    return (assesmentResult)
                }
            }

        ];

        var commonColumns = [{
            key: "userCount",
            name: "# {0}".format(S.getLocaleText('common.learners')),
            cls: "col-sm-1 col-xs-1 row-padding",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER,
            isClickable: function(data){
                return (data.moduleType !== 2 && data.moduleCount !== 0 && data.userCount !== "-") // To be changed once Live Module Implemented
            },
            onClick: me.getRowData.bind(this,"userCount")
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
                    identifier={"participation-percent-{0}".format(data[me.state.viewState === 0 ? "skillId" : "moduleId"])}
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
                    identifier={"completion-percent-{0}".format(data[me.state.viewState === 0 ? "skillId" : "moduleId"])}
                />
              );
            }
        },
        {
            key: "assesmentCount",
            name: S.getLocaleText("orgReport.analytics.assessmentsLabel"),
            cls: "col-sm-1 col-xs-1 row-padding number-column",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER
        },
        {
            key: "assesmentUserCount",
            name: S.getLocaleText("orgReport.analytics.assessmentUsersLabel"),
            cls: "col-sm-1 col-xs-1 row-padding number-expanded-column text-center",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER
        },
        {
            key: "averageScore",
            name: S.getLocaleText("orgReport.analytics.averageScorePercentageLabel"),
            cls: "col-sm-1 col-xs-1 row-padding half-string-column number-expanded-column text-center",
            sortable: true,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
                return (
                    data.assesmentCount === 0 || data.assesmentCount === '-' ? '-' : <SkilltronUI.util.ProgressDisplayElement
                        height={50} width={50}
                        value={Math.round(Number(data.averageScore.split('%')[0]))}
                        progressElementType="Circle"
                        ctrCls="org-report-percent"
                        setCompletionAccents={true}
                        identifier={"average-score-percent-{0}".format(data[me.state.viewState === 0 ? "skillId" : "moduleId"])}
                    />
                );
            }
        },
        {
            key: "passPercentage",
            name: S.getLocaleText("orgReport.analytics.passPercentageLabel"),
            cls: "col-sm-1 col-xs-1 row-padding number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
              return (
                  data.assesmentCount === 0 || data.assesmentCount === '-' ? '-' : <SkilltronUI.util.ProgressDisplayElement
                    height={50} width={50}
                    value={Math.round(Number(data.passPercentage.split('%')[0]))}
                    progressElementType="Circle"
                    ctrCls="org-report-percent"
                    setCompletionAccents={true}
                    identifier={"pass-passPercentage-{0}".format(data[me.state.viewState === 0 ? "skillId" : "moduleId"])}
                />
              );
            }
        }
      ];

        if (this.state.viewState === 0){
            return mainTableColumns.concat(commonColumns)
        }
        else if (this.state.viewState === 3 || this.state.viewState === 6) {
            return drilldownModuleColumns
        }
        else {
            return drilldownColumns.concat(commonColumns)
        }

    },

    exportToExcel: function () {
        var me = this, data, dataToRender, summary = {}, exportTitle, skillName, exportFileName;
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
            if (data.completionPercentage === "100%" && data.completedOn) {
                data['completedOn'] = data.completedOn === null ? '-' : moment(data.completedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            }
            else if (data.startedOn !== null) {
                data['completedOn'] = S.getLocaleText("orgReport.analytics.inProgressLabel");
            } else {
                data['completedOn'] = S.getLocaleText("orgReport.analytics.notStartedLabel");
            }
           return data;
        });
        switch (this.state.viewState) {
            case 0:
                exportTitle = S.getLocaleText("orgReport.analytics.skillEnrollmentAndTitleLabel");
                skillName = "";
                exportFileName = "{0}-enrollments-{1}".format(S.getLocaleText('common.skill'), this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme");
                break;
            case 1:
                exportTitle = S.getLocaleText("orgReport.analytics.DataForModulesUnderSkillTitleLabel").format(this.state.drilldownSkillName);
                skillName = "";
                exportFileName = "{0}-under-{1}-{2}".format(S.getLocaleText('common.modules'), this.state.drilldownSkillName, this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme");
                break;
            case 3:
                exportTitle = S.getLocaleText("orgReport.analytics.completionDataUnderTitleLabel").format(S.getLocaleText('common.learners'), data[0].moduleName);
                skillName = this.state.drilldownSkillName;
                exportFileName = "{0}-completions-{1}-{2}".format(S.getLocaleText('common.learners'), data[0].moduleName, this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme");
                break;
            case 6:
                exportTitle = S.getLocaleText("orgReport.analytics.completionDataUnderTitleLabel").format(S.getLocaleText('common.learners'), this.state.selectedSkillParams.skillName);
                skillName = this.state.selectedSkillParams.skillName;
                exportFileName = "{0}-completions-{1}-{2}".format(S.getLocaleText('common.learners'), this.state.selectedSkillParams.skillName, this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme");
                break;
            default:
                exportTitle = "";
                skillName = "";
                break;
        }
        summary["Title"] = exportTitle;
        (this.state.viewState === 3 || this.state.viewState === 6) ? summary["Skill name:"] = skillName : "";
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
                reportDetail: "Skill Level",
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
                        reportDetail: "Skill Level",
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
