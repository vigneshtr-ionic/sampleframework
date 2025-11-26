Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.IndentedReportTables = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        managerTypeId: React.PropTypes.number,
        managerId: React.PropTypes.number,
        columnData: React.PropTypes.array,
        reporteeType: React.PropTypes.number,
        serviceUrl: React.PropTypes.string,
        heading: React.PropTypes.string,
        tabName: React.PropTypes.string,
        drilldownHeading: React.PropTypes.string,
        user: React.PropTypes.object,
        goToDashboard: React.PropTypes.func
    },

    getInitialState: function(){
      const userFilterValues = JSON.parse(sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.MY_PEOPLE_ANALYTICS_FILTER) || '{}');
      const { timePeriodType = TIME_PERIOD_TYPES.ALL, timePeriodValues = {} } = userFilterValues;

      const options = Skilltron.app.AppHelper.getDatePickerQuickActions([Skilltron.app.AppHelper.DatepickerQuickActions.QUARTER_TILLDATE])
      const {fromTimePeriod:defaultFrom, toTimePeriod: defaultTo} = Skilltron.app.AppHelper.getTimePeriodFromQuarter(options[0]?.id);
      const isTimePeriodValuesEmpty = !timePeriodValues || Object.keys(timePeriodValues).length === 0;
      const { fromTimePeriod = isTimePeriodValuesEmpty ? defaultFrom : null, 
        toTimePeriod = isTimePeriodValuesEmpty ? defaultTo : null } = timePeriodValues;
        
      const selectedValuesObj = {
        ...(timePeriodType && timePeriodType !== TIME_PERIOD_TYPES.ALL) && { timePeriodType },
        ...(fromTimePeriod) && { fromTimePeriod },
        ...(toTimePeriod) && { toTimePeriod }
      }
      const userSelectedValue = Object.keys(selectedValuesObj).map(key => ({ [key]: selectedValuesObj[key] }));

      const updatedUserFilterValues = {
        ...userFilterValues,
        timePeriodValues: isTimePeriodValuesEmpty ? 
          { fromTimePeriod: defaultFrom, toTimePeriod: defaultTo } : 
          userFilterValues.timePeriodValues
      };

      return {
        showPopup: false,
        viewState: 0,
        isUserDataLoading: 0,
        drilldownTableRows: [],
        userFilteredValues: updatedUserFilterValues || {},
        userSelectedValues: userSelectedValue || [],
        popupOptions: {
          managerTypeDefs : [],
          managerId : 0,
          managerTypeID : 0,
          isFetchingIndendetedColumns : false,
          IndentLevel : 0,
          Id : 0
        }
      }
    },

    componentDidMount: function () {
          this.getDataForTable(this.props.managerId , this.props.managerTypeId, false);
    },

    getDataForTable: function(managerId , managerTypeID, isFetchingIndendetedColumns, IndentLevel, Id) {
      const { timePeriodType = 0, timePeriodValues = {} } = this.state.userFilteredValues;
      const { fromTimePeriod = null, toTimePeriod = null } = timePeriodValues;
      var me = this,
      parameters = {
        managerId: managerId,
        managerTypeId: managerTypeID,
        reporteeType: this.props.reporteeType,
        ...(timePeriodType && timePeriodType !== TIME_PERIOD_TYPES.ALL) && { timePeriodType },
        ...(fromTimePeriod) && { fromTimePeriod },
        ...(toTimePeriod) && { toTimePeriod }
      };

      if(isFetchingIndendetedColumns){
        var rows = this.state.rowData;
        rows.forEach(function(data){
          if(data.userId === managerId){
            data['isLoading'] = true;
          }
        });
        this.setState({
          rowData : rows,
          showPopup: false,
          popupOptions: {
            managerTypeDefs : [],
            managerId : 0,
            managerTypeID : 0,
            isFetchingIndendetedColumns : false,
            IndentLevel : 0,
            Id : 0
          }
        });
      }
      var urlWithParams = Skilltron.app.AppHelper.getServerUrl(this.props.serviceUrl);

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
            reportDetail: "Indented Report Tables",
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
                    reportDetail: "Indented Report Tables",
                    reportLevel: 1
                }
              })
              var result = JSON.parse(data);
              if(isFetchingIndendetedColumns){
                result.forEach(function(data, index){
                  data['id'] = "{0}.{1}".format(Id, index + 1);
                  data['IndentLevel'] = IndentLevel;
                  data['ctrCls'] = "indent-level-{0}".format(IndentLevel);
                });
                var rowData = me.state.rowData, index = -1;
                rowData.forEach(function(data, i){
                  if(data.userId === managerId){
                    index = i;
                    data['isLoading'] = false;
                    data['isExpanded'] = true;
                    data['dataLength'] = result.length;
                  }
                });
                rowData.splice.apply(rowData, [index + 1, 0].concat(result));
                rowData.forEach(function(data){
                  if(typeof data.managerTypesEligible !== 'object' || data.managerTypesEligible === null){
                    data['managerTypesEligible'] = data.managerTypesEligible === null ? [] : JSON.parse(data.managerTypesEligible);
                    data['participationPercent'] = "{0}%".format(data.participationCount === 0 ? 0 : Math.round(data.participationCount * 100/ data.moduleCount));
                    data['completionPercent'] = "{0}%".format(data.completionCount === 0 ? 0 : Math.round(data.completionCount * 100/ data.moduleCount));
                    data['passPercent'] = "{0}%".format(data.passCount === 0 ? 0 : Math.round(data.passCount * 100/ data.assesmentCount));
                    data['averageScorePercentage'] = "{0}%".format(data.averageScore === 0 ? 0 : Math.round(data.averageScore));
                  }
                });
                me.setState({
                  rowData : rowData
                });
              }else{
                me.setState({
                  loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                  rowData : result.map(function(data, index){
                    data['id'] = index + 1;
                    data['IndentLevel'] = 0;
                    data['participationPercent'] = "{0}%".format(data.participationCount === 0 ? 0 : Math.round(data.participationCount * 100/ data.moduleCount));
                    data['completionPercent'] = "{0}%".format(data.completionCount === 0 ? 0 : Math.round(data.completionCount * 100/ data.moduleCount));
                    data['passPercent'] = "{0}%".format(data.passCount === 0 ? 0 : Math.round(data.passCount * 100/ data.assesmentCount));
                    data['averageScorePercentage'] = "{0}%".format(data.averageScore === 0 ? 0 : Math.round(data.averageScore));
                    data['managerTypesEligible'] = data.managerTypesEligible === null ? [] : JSON.parse(data.managerTypesEligible);
                    return data;
                  })
                });
              }
              Skilltron.app.AppHelper.hideLoadingMask();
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

    getAdditionalFilters () {
      const additionalUserFilters = [{
          type: "list",
          key: "timePeriodType",
          label: S.getLocaleText("analyticsView.completionRatioAnalytics.userAction"),
          multiSelect: false,
          value: this.state.userFilteredValues?.timePeriodType || TIME_PERIOD_TYPES.ALL,
          isRequired:true,
          options: [{
            label: S.getLocaleText("common.all"),
            value: TIME_PERIOD_TYPES.ALL
          }, {
            label: S.getLocaleText("analyticsView.completionRatioAnalytics.datePeriodType.enrolledOn"),
            value: TIME_PERIOD_TYPES.ENROLLED_ON
          }, {
            label: S.getLocaleText("analyticsView.completionRatioAnalytics.datePeriodType.completedOn"),
            value: TIME_PERIOD_TYPES.COMPLETED_ON
          }]
      }];
      return additionalUserFilters;
    },

    triggerFilter (searchValues) {
      const { timePeriodType = 0, fromTimePeriod = null, toTimePeriod = null } = searchValues;
      const userSelectedValues = Skilltron.app.AppHelper.getFilterValues(searchValues).filter(searchObj => searchObj?.timePeriodType !== TIME_PERIOD_TYPES.ALL);
      Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("widgets.searchWidget.processingRequestLabel")});
      this.setState({
        userFilteredValues: {
          timePeriodValues: {
            fromTimePeriod,
            toTimePeriod
          },
          timePeriodType
        },
        userSelectedValues
      }, () => {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.MY_PEOPLE_ANALYTICS_FILTER, JSON.stringify(this.state.userFilteredValues));
        this.getDataForTable(this.props.managerId, this.props.managerTypeId, false, null, null);
      })
    },

    showData: function() {
        var headingText, reportConfig;
        if (this.state.viewState === 0) {
            headingText = {
                normalfront: (S.getLocaleText("orgReport.analytics.dataByYourReporteeLbl")),
                highlighted: "",
                normalback: ""
            }
        }
        else {
            headingText = {
                normalfront: (S.getLocaleText("orgReport.analytics.dataForLbl")),
                highlighted: (this.state.drilldownForUser),
                normalback: (S.getLocaleText("orgReport.analytics.underYourReporteeLbl")),
            }
        }
        if(this.state.viewState === 1) {
          reportConfig = {
            managerId: this.props.managerId,
            managerTypeId: this.props.managerTypeId,
            learnerName: headingText.highlighted
          }
        }
      
      const isOverallDashboardEnabled =  this.props.user.IsMyPeopleOverallDashBoardEnabled()
      return (
        <div className="reportees-tab">
          <div className={"tab-table-ctr {0}".format(this.state.showPopup ? 'blur-bg' : '')}>
            <div className="heading-ctr">
              <div className="heading-and-back-ctr">
                  {this.state.viewState === 0 ? null : <AppButton buttonIconCls="icon-back" clickHandler={this.toggleViewState.bind(null , 0)}/>}
                  <div>{headingText.normalfront} <b><i>{headingText.highlighted}</i></b> {headingText.normalback}</div>
              </div>
              <div>
              {isOverallDashboardEnabled && <AppButton buttonLabel="common.goToDashboard" clickHandler={this.props.goToDashboard}/>}
              </div>
              <div className="export-buttons-ctr">
                  {this.state.viewState === 0 && this.renderSearchFilter()}
                  {this.state.viewState === 0 && <AppButton buttonLabel="common.exportToExcel" buttonIconCls="icon-download" disabled={this.state.isDownloading} clickHandler={this.exportToExcel}/>}
                  <AppButton buttonLabel="orgReport.analytics.exportDetailedReportLabel" buttonIconCls="icon-download" disabled={this.state.isDownloading} clickHandler={this.exportDetailedReport}/>
              </div>
            </div>
            {this.state.viewState === 0 && <SkilltronUI.util.SearchWidget
                nonSelectable={true}
                key={new Date().valueOf()}
                rowsData={this.state.rowData}
                columns={this.getColumnsForByUsersTable()}
                identifierColumn={"userId"}
                ctrCls={"indented-report"}
                editable={false}
                deletable={false}
                searchable={false}
                sortable={false}
                sortOrder={Skilltron.model.SortOrder.DESC}
                hideBottomButtons={true}
                isPagingNeeded={true}
                displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
            />}
            {
              this.state.viewState === 1 && (
                <SkilltronUI.view.admin.ReportView user={this.props.user}
                  reportConfiguration={reportConfig}
                  additionalReportData = {this.state.userFilteredValues}
                  pageUrl={Skilltron.app.AppHelper.getAnalyticsWebUrl("#organisationanalytics/{0}".format(this.state.isUserDataLoading))}
                />
              )
            }
          </div>
          {this.renderPopup()}
        </div>
      );
    },

    renderSearchFilter () {
      return <div className="filter-export-ctr">
        <SkilltronUI.util.UserSearchFilter
            key={"assignment-analytics-filter"}
            onSearch={this.triggerFilter}
            isSearchFilterAsIcon={true}
            hideDefaultFilters={true}
            userFilteredValues={this.state.userFilteredValues}
            timePeriodFilterLabels={{
              fromPeriodLabel: S.getLocaleText("widgets.userSelectionWidget.fromTimePeriod"),
              toPeriodLabel: S.getLocaleText("widgets.userSelectionWidget.toTimePeriod")
            }}
            isTimePeriodFilterAllowed={true}
            isTimePeriodFilterMandatory={true}
            additionalUserFilters={this.getAdditionalFilters()}
            user={this.props.user}
            useV3dateTimeFilter={true}
        />
      </div>
    },

    renderPopup: function(){
        var me = this;
        return (
          <div className={"popup-ctr {0}".format(this.state.showPopup ? 'show' : '')}>
            <AppButton clickHandler={me.toggleManagerTypePopup} buttonIconCls="icon-close-delete" />
            <div className="popup-heading-ctr"> {S.getLocaleText("orgReport.analytics.selectManagerTypeLbl")} </div>
            {this.state.popupOptions.managerTypeDefs.map(function(data){
              return <div key={data.ManagerTypeId}
                          onClick={() => me.getDataForTable(me.state.popupOptions.managerId , data.ManagerTypeId, true , me.state.popupOptions.IndentLevel, me.state.popupOptions.Id)}
                          className="manager-type-options">{data.ManagerTypeName}</div>
            })}
          </div>
        )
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

    getChildRowsInformation: function (rows, IndentLevel) {
        var visitedUserIds = [], uniqueRows = [], index = -1, length = 0, childRows = {};
        rows.forEach(function(row) {
            if (!visitedUserIds.includes(row.userId)) {
                uniqueRows.push(row);
                visitedUserIds.push(row.userId)
            }
        });
        uniqueRows.forEach(function(data){
            if(data.isExpanded && data.IndentLevel > IndentLevel){
                length += data.dataLength;
            }
        });
        rows.forEach(function(data , i){
            if(data.isExpanded && data.IndentLevel === IndentLevel + 1){
                index = i;
                data['isExpanded'] = false;
            }
        });
        childRows.index = index;
        childRows.length = length;
        return childRows;
    },

    removeExpandedElement: function(userId, IndentLevel){
        var rows = this.state.rowData, index = -1, length = 0;
        var childRows = this.getChildRowsInformation(rows, IndentLevel);
        if(childRows.index > -1 && childRows.length !== 0){
            rows.splice(childRows.index + 1, childRows.length) // Remove child's child rows if any
        }
        rows.forEach(function(data , i){
          if(data.userId === userId){
            index = i;
            length = data.dataLength;
            data['isExpanded'] = false;
          }
        });
        if(index > -1 && length !== 0){
          rows.splice(index + 1, length)
        }
        this.setState({
          rowData: rows
        });
    },

    toggleManagerTypePopup: function(){
      this.setState({
        showPopup: !this.state.showPopup
      });
    },

    showManagerTypePopup: function(managerId , managerTypeID, isFetchingIndendetedColumns, IndentLevel , managerTypeDefs, Id){
      this.setState({
        showPopup: true,
        popupOptions: {
          managerTypeDefs : managerTypeDefs,
          managerId : managerId,
          managerTypeID : managerTypeID,
          isFetchingIndendetedColumns : isFetchingIndendetedColumns,
          IndentLevel : IndentLevel,
          Id : Id
        }
      });
    },

    getColumnsForByUsersTable: function(){
      var me = this;
      return ([{
            key: "id",
            name: S.getLocaleText("orgReport.analytics.serialNumberLabel"),
            cls: "col-sm-4 col-xs-4 row-padding name-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
                return (
                    <span className={"expandable-user-cell expanded-number report-tree-index {0}".format(data.ctrCls)}>{data.id}</span>
                );
            }
        },
          {
              key: "userName",
              name: S.getLocaleText("common.userName"),
              cls:"half-string-column word-break",
              sortable: false,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING,
              renderer: function(data){
                return (
                    <span title={"{0}".format(data.userName)} className={"expandable-user-cell expanded-number ellipsis report-tree-index string-column one-third-string-column {0}".format(data.ctrCls)}>{data.userName}</span>
                );
            }
          },
        {
            key: "userFullName",
            name: S.getLocaleText("common.userFullName"),
            cls: "col-sm-4 col-xs-4 student-name-ctr course-name-ctr row-padding word-break",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function(data){
               var addDataNodeFn = data.managerTypesEligible.length <= 1 ? () => me.getDataForTable(data.userId , data.managerTypeId, true , data.IndentLevel + 1, data.id)
                                   : me.showManagerTypePopup.bind(null, data.userId , data.managerTypeId, true , data.IndentLevel + 1, data.managerTypesEligible, data.id);
              //var addDataNodeFn = me.showManagerTypePopup.bind(null, data.userId , data.managerTypeId, true , data.IndentLevel + 1, data.managerTypesEligible);
              var expandableUI = (<div className={"expandable-user-cell indented-name {0}".format(data.ctrCls)}>
                                    {me.props.tabName === S.getLocaleText("orgReport.analytics.reportByReportTreeLabel") && !data.isExpanded && !data.isLoading && data.hasReportees ? <AppButton clickHandler={addDataNodeFn} buttonIconCls="icon-add" /> : null}
                                    {me.props.tabName === S.getLocaleText("orgReport.analytics.reportByReportTreeLabel") && data.isExpanded && !data.isLoading && data.hasReportees ? <AppButton clickHandler={me.removeExpandedElement.bind(null, data.userId, data.IndentLevel)} buttonIconCls="icon-remove" /> : null}
                                    {data.isLoading || me.state.isUserDataLoading === data.userId ? <div className="animated-spinner-2"/> : null}
                                    <div className={"user-name clickable"} onClick={me.getDrilldownDataForUser.bind(null, data)}>{Skilltron.app.AppHelper.toTitleCase(data.userFullName)}</div>
                                  </div>);
              return expandableUI;
            }
        },
        {
            key: "skillCount",
            name: "# {0}".format(S.getLocaleText('common.conditionalSkills')),
            cls: "col-sm-2 col-xs-2 student-name-ctr course-name-ctr row-padding",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER,
            renderer: function(data){
              return data.skillCount === 0 ? '0' : data.skillCount;
            }
        },
        {
            key: "moduleCount",
            name: "# {0}".format(S.getLocaleText('common.modules')),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER,
            renderer: function(data){
              return data.moduleCount === 0 ? '0' : data.moduleCount;
            }
        },
          {
            key: "journeyCount",
            name: "# {0}".format(S.getLocaleText('common.journeys')),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER,
            renderer: function(data){
              return data.journeyCount === 0 ? '0' : data.journeyCount;
            }
        },
        {
            key: "participationPercent",
            name: S.getLocaleText("orgReport.analytics.participationPercentageLabel"),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
              return <SkilltronUI.util.ProgressDisplayElement
                                  height={50}
                                  value={Math.round(data.participationPercent.split('%')[0])}
                                  progressElementType="Circle"
                                  ctrCls="org-report-percent"
                                  setCompletionAccents={true}
                                  identifier={"participation-level-{0}".format(data.userId)}
                              />
            }
        },
        {
            key: "completionPercent",
            name: S.getLocaleText("orgReport.analytics.completionPercentageLabel"),
            cls: "col-sm-2 col-xs-2 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
              return <SkilltronUI.util.ProgressDisplayElement
                                  height={50}
                                  value={Math.round(data.completionPercent.split('%')[0])}
                                  progressElementType="Circle"
                                  ctrCls="org-report-percent"
                                  setCompletionAccents={true}
                                  identifier={"completion-level-{0}".format(data.userId)}
                              />;
            }
        },
        {
            key: "assesmentCount",
            name: S.getLocaleText("orgReport.analytics.assessmentsLabel"),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.VISUAL_NUMBER,
            renderer: function(data){
              return data.assesmentCount === 0 ? '0' : data.assesmentCount;
            }
        },
        {
            key: "averageScorePercentage",
            name: S.getLocaleText("orgReport.analytics.averageScorePercentageLabel"),
            cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
            sortable: false,
            searchable: false,
            filterable: false,
            type: Skilltron.model.ColumnType.NUMBER,
            renderer: function(data){
              return (
                  <SkilltronUI.util.ProgressDisplayElement
                      height={50} width={50}
                      value={Math.round(Number(data.averageScorePercentage.split('%')[0]))}
                      progressElementType="Circle"
                      ctrCls="org-report-percent"
                      setCompletionAccents={true}
                      identifier={"pass-passPercentage-{0}".format(data["userId"])}
                  />
              );
            }
        },
        {
            key: "passPercent",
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
                        value={Math.round(Number(data.passPercent.split('%')[0]))}
                        progressElementType="Circle"
                        ctrCls="org-report-percent"
                        setCompletionAccents={true}
                        identifier={"pass-percent-{0}".format(data["userId"])}
                    />
                );
            }
        }
      ]);
    },

    getDrilldownDataForUser: function(user){
      this.setState({
        isUserDataLoading: user.userId,
        drilldownForUser: user.userFullName,
        viewState: 1
      });
    },

    toggleViewState: function(viewState){
      var newState = {
        viewState: viewState,
        drilldownForUser: ""
      };
      if(viewState === 0){
        newState["drilldownTableRows"] = [];
        newState['isUserDataLoading'] = 0;
      }
      this.setState(newState);
    },

    exportDetailedReport: function () {
        const { managerId, managerTypeId } = this.props;
        const { userSelectedValues } = this.state;
        const params = {
            managerId,
            managerTypeId,
            fetchAssesmentResult: true,
            fetchAssesmentDetail: true,
            fetchNestedReportees: true,
            fetchManagerDetails: true,
            fetchModuleSpecificDetails: true,
            includeInActiveUsers: true,
            isMyPeopleReport: true,
            timeZoneOffsetInMins: new Date().getTimezoneOffset(),
        }
        const fileName = "Enrollment-and-completion-data-for-all-reportees-{0}.xlsx".format(Skilltron.app.SimpleFileHelper.getTimestampForFileExport());
        const url = Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/downloadLearnerModuleAnalytics");
        // changing timePeriodType key name and value for this API.
        const dateTimeFilters = userSelectedValues.map(obj => {
          const [[key, value]] = Object.entries(obj);
          let newKey = key;
          let newValue = value;
          if(key === "timePeriodType"){
            newKey = "datePeriodType";    // timePeriodType key name changed to datePeriodType
            if(value === TIME_PERIOD_TYPES.ENROLLED_ON)
              newValue = 3;   // enrolled_on is mapped to 3 in GetLearnerModuleAnalytics SP
            else if(value === TIME_PERIOD_TYPES.COMPLETED_ON)
              newValue = 1;   // completed_on is mapped to 1 in GetLearnerModuleAnalytics SP
          }
          return { [newKey]: newValue };
        });
        const queryString = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, dateTimeFilters);
        const request = {
            urlWithParams: `${url}?${queryString}`,
            bodyParams: {
                fileName,
                workSheetName: S.getLocaleText("orgReport.analytics.indentedReportWorkSheetName")
            }
        }
        this.getExcelExport(request);
    },

    exportToExcel: function () {
        var columns = this.state.viewState === 0 ? this.getColumnsForByUsersTable() : this.getDrilldownColumns(), summary = {}, exportFileName;
        var excelColumns = columns.map(function(data){
          return {
            fieldDisplayName: data.name,
            fieldName: data.key
          }
        });

        var me = this, counter = 0, indent1Counter = 0, indent2Counter = 0;

        var rows = this.state.viewState === 0 ? JSON.parse(JSON.stringify(this.state.rowData)) : JSON.parse(JSON.stringify(this.state.drilldownTableRows));

        if (this.state.viewState === 0){
            rows = rows.filter(function(data, index){
            return index === rows.findIndex(function(rowData){
                return rowData.user_Id === data.user_Id
            })
          });
            rows.forEach(function (data){
              delete data.managerTypesEligible;
              data["userName"] = "{0} {1}".format(">".repeat(data.IndentLevel) , data.userName);
          });
        }
        else {
            rows.forEach(function (data){
                if (data.completionLevel === "100%" && data.completedOn) {
                  data['completedOn'] = data.completedOn === null ? '-' : Skilltron.app.AppHelper.includeTimeInDateField(me.props.user.applicationSettings) ? moment(data.completedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat()) : moment(data.completedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime());
                }
                else if (data.completionLevel !== "0%") {
                    data['completedOn'] = S.getLocaleText("orgReport.analytics.inProgressLabel");
                } else {
                    data['completedOn'] = S.getLocaleText("orgReport.analytics.notStartedLabel");
                }
                data.assessmentDetails = data.assessmentDetails === null ? null : JSON.stringify(data.assessmentDetails);
            });
        }
        summary["Title"] = this.state.viewState === 0 ? S.getLocaleText("orgReport.analytics.enrollmentAndCompletionDataForLbl").format(S.getLocaleText('common.learners')) : S.getLocaleText("orgReport.analytics.enrollmentAndCompletionDataForLbl").format(this.state.drilldownForUser);
        summary["Data context:"] = S.getLocaleText("orgReport.analytics.directReporteesLabel");
        exportFileName = this.state.viewState === 0 ? "enrollment-and-completion-data-for-{0}-directreportees".format(S.getLocaleText('common.learners')) : "enrollment-and-completion-data-for-{0}-directreportees".format(this.state.drilldownForUser);
        var downloadData = {
            excelFields: excelColumns,
            data: rows,
            summary: summary,
            workSheetName: "Drilldown-by-{0}".format(this.props.reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesLabel") : S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel"))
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
              reportDetail: "Indented Report Tables",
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
                    reportDetail: "Indented Report Tables - Drilldown Data for User",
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

const TIME_PERIOD_TYPES = {
  ENROLLED_ON: 1,
  COMPLETED_ON: 2,
  ALL: 3
};
