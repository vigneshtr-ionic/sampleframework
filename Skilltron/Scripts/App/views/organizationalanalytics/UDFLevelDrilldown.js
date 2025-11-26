Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.UDFLevelDrilldown = React.createClass({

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
        drilldownSkillName: "",
        selectedUDF: -1,
        drilldownfieldName: "",
        drilldownRowData: []
      }
    },

    componentDidMount: function () {
      var me = this;
      var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getUserDefinedFieldList");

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
            reportDetail: "UDF Level",
            reportLevel: 1
        }
      })
      var startTime = new Date();
      var getUserDefinedFields = new Heuristix.AjaxCaller({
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
                    reportDetail: "UDF Level",
                    reportLevel: 1
                }
              })
              var userDefinedFieldsData = JSON.parse(data);
              var listFieldData = userDefinedFieldsData.filter(function (field) {
                  return field.fieldType.toLowerCase() === "list";
              });
              if (listFieldData.length === 0){
                  me.setState({
                      loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                  })
              }
              else {
                  me.setState({
                      udfData: listFieldData
                  }, function () {
                      me.getRowData(listFieldData[0].fieldId);
                  });

              }

          }
      });
      getUserDefinedFields.submitRequest();
    },

    getRowData: function(getSelectedValue){
      var me = this,
      parameters = {
        fieldId:   getSelectedValue,
        managerTypeId: this.props.managerTypeId,
        managerId: this.props.managerId,
        reporteeType: this.props.reporteeType
      };

      this.setState({
        loadingResults: true
      })

      var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getOrganisationReportByUDF");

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
            reportDetail: "UDF Level",
            reportLevel: 2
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
                    reportDetail: "UDF Level",
                    reportLevel: 2
                }
              })
              var result = JSON.parse(data);
                me.setState({
                  loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                  loadingResults: false,
                    selectedUDF: getSelectedValue,
                  rowData : result.map(function(data , index){
                    data['id'] = index + 1;
                    data['participationPercent'] = "{0}%".format(data.participationCount === 0 ? 0 : Math.round(data.participationPercentage));
                    data['completionPercent'] = "{0}%".format(data.completionCount === 0 ? 0 : Math.round(data.completionPercentage));
                    data['assesmentCount'] = data.assesmentCount === 0 ? '-' : data.assesmentCount;
                    data['passPercentage'] = "{0}%".format(data.passPercentage === 0 ? 0 : Math.round(data.passPercentage));
                    return data;
                  })
                });
          }
      });
      getDataForTables.submitRequest();
    },

    getDrilldownRowData: function(fieldValue){
      var me = this,
      parameters = {
        fieldId: this.state.selectedUDF,
        managerTypeId: this.props.managerTypeId,
        managerId: this.props.managerId,
        reporteeType: this.props.reporteeType,
        fieldValue: fieldValue
      };

      this.setState({
        drilldownfieldName: fieldValue
      })

      var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/GetOrganisationReportByUserForUDF")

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
            reportDetail: "UDF Level",
            reportLevel: 3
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
                    reportDetail: "UDF Level",
                    reportLevel: 3
                }
            })
              var result = JSON.parse(data);
              console.log(result);
              result.forEach(function(data , index){
                  var assesments = [], assesmentPercentage = 0, assesmentResult, assesmentResultPass = 0, assesmentResultFail = 0, assesmentCount = 0, assesmentDetail;
                  data['id'] = index + 1;
                  assesmentDetail = JSON.parse(data.assesmentDetail);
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
                  data["asssessmentCount"] = assesments.length;
                  data["UserScorePercentage"] = assesmentPercentage === '-' ? '-' : "{0}%".format(assesmentPercentage === 0 ? 0 : Math.round(assesmentPercentage));
                  data["Result"] = (assesments.length === 0 || assesmentResult === null) ? '-' : assesmentResult;
                me.state.udfData.forEach(function(udfInfo){
                  data[Skilltron.model.UserDefinedField.getFormattedFieldKey(udfInfo.fieldName)] = data[udfInfo.fieldId] === "" ? "-" : data[udfInfo.fieldId];
                });
              });
              me.setState({
                drilldownRowData: result,
                viewState: 1
              });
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
      var udfData = this.state.udfData.filter(function(data){
        return data.fieldType === "List"
      });
      var dataToRender = this.state.viewState === 0 ? this.state.rowData : this.state.drilldownRowData;
      return (
        <div className="tab-table-ctr">
          <div className="heading-ctr">
              <div className="heading-and-back-ctr">
                 {this.state.viewState === 0 ? null : <AppButton buttonIconCls="icon-back" clickHandler={this.toggleViewState.bind(null , 0)}/>}
                 <div>{S.getLocaleText("orgReport.analytics.selectDataByUserAttributesLbl")}</div>
                 <SelectControl
                 value={this.state.selectedUDF}
                 options={udfData.map(function(data){
                   return {
                     label: data.fieldName,
                     value: data.fieldId,
                   }
                 })}
                 isLoading={this.state.loadingResults}
                 onChange={this.selectUDF}/>
               </div>
             <div className="heading-and-back-ctr">
                <AppButton buttonLabel="common.exportToExcel" buttonIconCls="icon-download" disabled={this.state.isDownloading || dataToRender.length === 0} clickHandler={this.exportToExcel}/>
             </div>
          </div>
          <SkilltronUI.util.SearchWidget
              nonSelectable={true}
              key={this.state.selectedUDF}
              rowsData={dataToRender}
              columns={this.getcolumnData()}
              identifierColumn={"id"}
              ctrCls={this.state.viewState === 0 ? "udf-report" : "udf-drilldown-report"}
              editable={false}
              deletable={false}
              needHorizontalScroll={this.state.viewState === 1}
              searchable={false}
              sortColumn={this.state.viewState === 0 ? "userCount" : "userName"}
              sortOrder={Skilltron.model.SortOrder.DESC}
              hideBottomButtons={true}
              isPagingNeeded={true}
          />
        </div>
      );
    },

    selectUDF: function(selectedoption){
        this.getRowData(selectedoption.value);
    },

    getcolumnData: function(){
      var selectedUDFName = this.state.udfData.find(function(data){
        return data.fieldId === this.state.selectedUDF
      }, this);

      var me = this;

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
            key: "fieldValue",
            name: this.state.selectedUDF === -1 ? "" : selectedUDFName.fieldName ,
            cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function(data){
                return (
                <div className="clickable-ctr">
                  {me.state.drilldownfieldName === data.listId ? <div className="animated-spinner-2"/> : null}
                  <div onClick={me.getDrilldownRowData.bind(null , data.listId)} className="clickable">{data.fieldValue}</div>
                </div>);
            }
        },
        {
            key: "userCount",
            name: "# {0}".format(S.getLocaleText('common.learners')),
            cls: "col-sm-2 col-xs-2 student-name-ctr course-name-ctr",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER
        },
        {
            key: "skillCount",
            name: "# {0}".format(S.getLocaleText('common.skills')),
            cls: "col-sm-2 col-xs-2 student-name-ctr course-name-ctr",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER
        },
        {
            key: "moduleCount",
            name: "# {0}".format(S.getLocaleText('common.modules')),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER
        },
        {
            key: "journeyCount",
            name: "# {0}".format(S.getLocaleText('common.journeys')),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER
        },
        {
            key: "participationPercent",
            name: S.getLocaleText("orgReport.analytics.participationLabel"),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
                console.log(data);
                return (
                    <SkilltronUI.util.ProgressDisplayElement
                        height={50} width={50}
                        value={Math.round(Number(data.participationPercent.split('%')[0]))}
                        progressElementType="Circle"
                        ctrCls="org-report-percent"
                        setCompletionAccents={true}
                        identifier={"participation-percent-{0}".format(data["listId"])}
                    />
                );
            }
        },
        {
            key: "completionPercent",
            name: S.getLocaleText("orgReport.analytics.completionLabel"),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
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
                        identifier={"completion-percent-{0}".format(data["listId"])}
                    />
                );
            }
        },
        {
            key: "assesmentCount",
            name: S.getLocaleText("orgReport.analytics.assessmentsLabel"),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER,
        },
        {
            key: "passPercentage",
            name: S.getLocaleText("orgReport.analytics.passPercentageLabel"),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
                return (
                    <SkilltronUI.util.ProgressDisplayElement
                        height={50} width={50}
                        value={Math.round(Number(data.passPercentage.split('%')[0]))}
                        progressElementType="Circle"
                        ctrCls="org-report-percent"
                        setCompletionAccents={true}
                        identifier={"pass-passPercentage-{0}".format(data["listId"])}
                    />
                );
            }
        }
      ];

      var drilldownRowData = [{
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
            cls: "name-column half-string-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "userFullName",
            name: S.getLocaleText("common.userFullName"),
            cls: "name-column half-string-column",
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
            name: "{0}".format(S.getLocaleText('common.module')),
            cls: "col-sm-2 col-xs-2 name-column half-string-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "completionPercentage",
            name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionLevel"),
            cls: "col-sm-2 col-xs-2 number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
              return (
                <SkilltronUI.util.ProgressDisplayElement
                    height={50}
                    value={Math.round(data.completionPercentage)}
                    progressElementType="Circle"
                    ctrCls="org-report-percent"
                    setCompletionAccents={true}
                    identifier={"completion-percent-{0}".format(data.id)}
                />
              );
            }
        },
        {
            key: "asssessmentCount",
            name: S.getLocaleText("orgReport.analytics.activityCountLbl"),
            cls: "col-sm-2 col-xs-2",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER
        },
        {
            key: "UserScorePercentage",
            name: S.getLocaleText("orgReport.analytics.userScorePercentageLbl"),
            cls: "col-sm-2 col-xs-2 number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
              return (
                    (data.asssessmentCount === 0 || data.UserScorePercentage === '-') ? '-' : <SkilltronUI.util.ProgressDisplayElement
                        height={50}
                        value={Math.round(Number(data.UserScorePercentage.split('%')[0]))}
                        progressElementType="Circle"
                        ctrCls="org-report-percent"
                        setCompletionAccents={true}
                        identifier={"userscore-percent-{0}".format(data.id)}
                    />
                );
            }
        },
        {
            key: "Result",
            name: S.getLocaleText("orgReport.analytics.activityResultLbl"),
            cls: "col-sm-2 col-xs-2 half-string-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function (data) {
                var result;
                switch (data.Result) {
                    case S.getLocaleText("orgReport.analytics.passLabel"):
                        result = (<AppIcon ctrCls={"action"}  iconCls={"icon-correct"} />);
                        break;
                    case S.getLocaleText("orgReport.analytics.failLabel"):
                        result = (<AppIcon ctrCls={"secondary-button"}  iconCls={"icon-wrong"} />);
                        break;
                    default:
                        result = data.Result;
                        break;
                }
                return (result)
            }
        }
      ];

      this.state.udfData.forEach(function(data){
        drilldownRowData.push({
            key: Skilltron.model.UserDefinedField.getFormattedFieldKey(data.fieldName),
            name: data.fieldName,
            cls: "col-sm-2 col-xs-2 name-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER
        });
      });

      return this.state.viewState === 0 ? columnConfig : drilldownRowData;
    },

    toggleViewState: function(viewState){
      console.log(viewState);
      var state = {
        viewState: viewState,
        drilldownfieldName: ""
      };
      this.setState(state);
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

    exportToExcel: function () {
        var excelColumns = this.getcolumnData().map(function(data){
          return {
            fieldDisplayName: data.name,
            fieldName: data.key
          }
        });

        var me = this, summary = {}, exportFileName;

        var rows = JSON.parse(JSON.stringify(me.state.viewState === 0 ? this.state.rowData : this.state.drilldownRowData));
        var udfData = me.state.udfData.filter(function(data){
            return data.fieldId === me.state.selectedUDF
        });
        var data = rows;
        summary["Title"] = S.getLocaleText("orgReport.analytics.enrollmentAndCompletionByUserAttributesLbl").format(udfData[0].fieldName);
        exportFileName = "enrollement-data-by user attributes = {0} ".format(udfData[0].fieldName);
        var downloadData = {
            excelFields: excelColumns,
            data: data,
            summary: summary,
            workSheetName: S.getLocaleText("orgReport.analytics.udfDrilldownWorkSheetName")
        };

        this.setState({
          isDownloading: true
        });

        var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel");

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
                reportDetail: "UDF Level",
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
                        reportDetail: "UDF Level",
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
