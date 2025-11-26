Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.weblink");

SkilltronUI.view.weblink.GameAnalyticsByUDFTab = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        activity: React.PropTypes.object
    },

    getInitialState: function () {
        return {
          gameSummary: {},
          fetchingColumnData: false
        }
    },

    componentDidMount: function(){
      this.getUserDefinedFields()
    },

    getUserDefinedFields: function(){
      var me = this;

      var getUserDefinedFields = new Heuristix.AjaxCaller({
          serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getLimitedUserDefinedFieldsSummary"),
          callType: Heuristix.AjaxCaller.MethodTypes.GET,
          callback: function (data) {
              var response = JSON.parse(data);
              me.setState({
                selectedUDF: {label: response[0].fieldName, value: response[0].fieldId},
                userDefinedFields: response.map(function(udfData){
                  return {
                    label: udfData.fieldName,
                    value: udfData.fieldId
                  }
                })
              }, function(){
                me.getGameDetails()
              });
          }
      });
      getUserDefinedFields.submitRequest();
    },

    getGameDetails: function(){
      var me = this,
      getGameDetails = new Heuristix.AjaxCaller({
              serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/tgaanalytics/getMetricsByUDF/{0}/{1}"
              .format(me.props.activity.activityId , me.state.selectedUDF.value)),
              callType: Heuristix.AjaxCaller.MethodTypes.GET,
              callback: function (data) {
                  var response = JSON.parse(data);
                  me.setState({
                    loadingState: 2,
                    fetchingColumnData: false,
                    columnData: response.map(function(data, index){
                      data['id'] = index;
                      data['averageTime'] = moment.duration(data.averageTime/1000 , "seconds").humanize();
                      data['totalUsersCompleted'] = data['totalUsersCompleted'] === null ? 0 : data['totalUsersCompleted'];
                      return data;
                    })
                  });
              }
      });
      getGameDetails.submitRequest();
    },

    showData: function(){

      return (<div className="game-analytics-report-ctr">
        <div className="dropdown-and-btn-ctr">
          <div className="dropdown-ctr">
            <SelectControl placeholder={'select User Defined Fields'}
                 value={this.state.selectedUDF}
                 options={this.state.userDefinedFields}
                 onChange={this.selectUDF}/>
             {this.state.fetchingColumnData ? (<div className="loading-expanding-circles-dark"/>) : null}
          </div>

          <AppButton
              buttonLabel={
                  this.state.isDownloading
                      ? "common.exporting"
                      : "common.exportToExcel"
              }
              disabled={this.state.isDownloading}
              clickHandler={this.exportFeedbackDetails}
              buttonIconCls="icon-download"
          />

        </div>
        <SkilltronUI.util.SearchWidget nonSelectable={true}
                                       title={S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.formTitle")}
                                       identifierColumn="id"
                                       rowsData={this.state.columnData}
                                       columns={this.getColumnConfig()}
                                       sortColumn={'totalUsers'}
                                       sortOrder={Skilltron.model.SortOrder.DESC}
                                       ctrCls="game-analytics-search-widget"
                                       searchable={false}
                                       hideBottomButtons={true} />
      </div>);
    },

    getColumnConfig: function(){
      var columns = [
        {
            key: "fieldValue",
            name: this.state.selectedUDF.label,
            cls: "col-xs-2 break-long-text scrollbar-issue-fix half-string-column",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "totalUsers",
            name: "Participants",
            cls: "col-xs-1 break-long-text equal-width-fix",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "totalUsersAttempted",
            name: "Appeared",
            cls: "col-xs-2 break-long-text equal-width-fix",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "attemptedPercentage",
            name: "Appeared %",
            cls: "col-xs-2 break-long-text equal-width-fix progress-display-ctr half-string-column",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function(data){
              return <SkilltronUI.util.ProgressDisplayElement
                        value = {data.attemptedPercentage === null ? 0 : Math.round(data.attemptedPercentage)}
                        progressElementType="Line"
                        strokeWidth={12}
                        setCompletionAccents={true}
                        ctrCls="score-percent"
                        identifier={"Attempted-percent-for-{0}".format(data.id)}/>
            }
        },
        {
            key: "totalUsersCompleted",
            name: "Passed",
            cls: "col-xs-1 break-long-text equal-width-fix",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "completedPercentage",
            name: "Passed %",
            cls: "col-xs-2 break-long-text equal-width-fix progress-display-ctr half-string-column",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING,
            renderer: function(data){
              return <SkilltronUI.util.ProgressDisplayElement
                        value = {data.completedPercentage === null ? 0 : Math.round(data.completedPercentage)}
                        progressElementType="Line"
                        setCompletionAccents={true}
                        strokeWidth={12}
                        ctrCls="score-percent"
                        identifier={"Completion-percent-for-{0}".format(data.id)}/>
            }
        },
        {
            key: "averageTime",
            name: "Average time spent",
            sortable: true,
            cls: "col-xs-2 break-long-text  scrollbar-issue-fix add-width half-string-column",
            type: Skilltron.model.ColumnType.STRING
        }
      ];
      return columns;
    },

    showEmptyData: function(){
      var loadingView = (
        <div className="center-loading-message">
            <div className="loading-message">{'No Analytics for the requested game'}</div>
        </div>
      );
      return loadingView;
    },

    showFetchingMessage: function(){
      var loadingView = (
        <div className="center-loading-message">
            <div className="loading-expanding-circles-dark"/>
            <div ref="attendanceAnalyticschartContainer" />
            <div className="loading-message">{'Loading Game Metrics by User-Defined Fields...'}</div>
        </div>
      );
      return loadingView;
    },

    selectUDF: function(selectedOption){
      var me = this;
      this.setState({
        selectedUDF: selectedOption,
        fetchingColumnData: true
      }, function(){
        me.getGameDetails()
      });
    },

    exportFeedbackDetails: function () {
        this.setState({isDownloading: true});
        var excelColumns = [];
        var columnData = this.getColumnConfig();
        var columnslength = columnData.length - 1;
        columnData.map(function (column, index) {
            columnslength !== index
                ? excelColumns.push({
                    fieldName: column.key,
                    fieldDisplayName: column.name
                })
                : null;
        });
        var excelRows = this.state.columnData;

        var me = this;
        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows.sort(function (program1, program2) {
                var nameA = program1.fieldValue.toUpperCase();
                var nameB = program2.fieldValue.toUpperCase();
                if (nameA < nameB) {
                    return -1;
                }
                if (nameA > nameB) {
                    return 1;
                }
                return 0;
            }),
            workSheetName: "Game-Analytics-Details-by-{0}".format(this.state.selectedUDF.label)
        };

        var exportFeedbackDetailsRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/user/exportDataToExcel"
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            suppressEvents: true,
            callback: function (data) {
                var fileData = [data];
                var fileName = "Game-Analytics-Details-by-{0}.xlsx".format(me.state.selectedUDF.label);
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(
                    fileData,
                    fileName,
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                );
                me.setState({isDownloading: false});
            }
        });
        exportFeedbackDetailsRequest.submitRequest({responseType: "arraybuffer"});
    }
});
