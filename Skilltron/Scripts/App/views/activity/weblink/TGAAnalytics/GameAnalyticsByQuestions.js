Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.weblink");

SkilltronUI.view.weblink.GameAnalyticsByQuestions = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        activity: React.PropTypes.object
    },

    getInitialState: function () {
        return {
          gameSummary: {}
        }
    },

    componentDidMount: function(){
      this.getGameDetails();
    },

    getGameDetails: function(){
      var me = this,
      getGameDetails = new Heuristix.AjaxCaller({
              serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/tgaanalytics/getMetricsByQuestions/{0}"
              .format(me.props.activity.activityId)),
              callType: Heuristix.AjaxCaller.MethodTypes.GET,
              callback: function (data) {
                  var response = JSON.parse(data);
                  me.setState({
                    loadingState: response.length === 0 ? 1 : 2,
                    columnData: response.map(function(data){
                      data['average_time'] = moment.duration(data.average_time/1000 , "seconds").humanize();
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
                                       identifierColumn="question_id"
                                       rowsData={this.state.columnData}
                                       columns={this.getColumnConfig()}
                                       needHorizontalScroll={true}
                                       ctrCls="game-analytics-search-widget"
                                       searchable={false}
                                       hideBottomButtons={true} />
      </div>);
    },

    getColumnConfig: function(){
      var columns = [
        {
            key: "text",
            name: "Question",
            cls: "col-xs-4 break-long-text question-text-cell",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "average_time",
            name: "Average Time",
            cls: "col-xs-2 break-long-text half-string-column",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "total_answered",
            name: "# Users Attempted",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "total_correct_first",
            name: "1st Attemp1 (Correct)",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "total_incorrect_first",
            name: "1st Attempt (Incorrect)",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "total_correct_second",
            name: "2nd Attemp1 (Correct)",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "total_incorrect_second",
            name: "2nd Attempt (Incorrect)",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "total_correct_third",
            name: "3rd Attemp1 (Correct)",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "total_incorrect_third",
            name: "3rd Attempt (Incorrect)",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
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
            <div className="loading-message">{'Loading Game Metrics by Question...'}</div>
        </div>
      );
      return loadingView;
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
                var nameA = program1.text.toUpperCase();
                var nameB = program2.text.toUpperCase();
                if (nameA < nameB) {
                    return -1;
                }
                if (nameA > nameB) {
                    return 1;
                }
                return 0;
            }),
            workSheetName: "Game-Analytics-Details-by-Questions"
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
                var fileName = "Game-Analytics-Details-by-Questions.xlsx";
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
