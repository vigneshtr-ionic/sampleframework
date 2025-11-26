Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.weblink");

SkilltronUI.view.weblink.GameAnalyticsByUsers = React.createClass({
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
              serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/tgaanalytics/getMetricsByUser/{0}"
              .format(me.props.activity.activityId)),
              callType: Heuristix.AjaxCaller.MethodTypes.GET,
              callback: function (data) {
                  var response = JSON.parse(data);
                  me.setState({
                    loadingState: response.metricsByUser.length === 0 ? 1 : 2,
                    userDefinedFields: response.organizationMetaFields,
                    columnData: response.metricsByUser.map(function(data, index){
                      data['id'] = index;
                      data['date'] = moment(data['date']).format('Do MMMM YYYY');
                      data['unformattedAverageTime'] = Date.formatToHumanizedText(data['averageTime']);
                      data['status'] = data['pass'] ? 'Pass' : 'Fail';
                      data['averageTime'] = moment.duration(data.averageTime/1000 , "seconds").humanize();
                      data['userFullName'] = "{0} {1}".format(data.firstName , data.lastName);
                      return data;
                    })
                  }, me.mergeUsersWithUDF);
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
                                       identifierColumn="id"
                                       rowsData={this.state.columnData}
                                       columns={this.getColumnConfig()}
                                       needHorizontalScroll={true}
                                       ctrCls="game-analytics-search-widget"
                                       searchable={false}
                                       hideBottomButtons={true} />
      </div>);
    },

    mergeUsersWithUDF: function(){
      var me = this, userDistinctIdList = [];
      var userIdList = this.state.columnData.map(function(user){
        return user.userId
      });
      userIdList.forEach(function(userID){
        if(!userDistinctIdList.find(function(id){return userID === id})){
          userDistinctIdList.push(userID);
        }
      });
      var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
          serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
          parameterString: JSON.stringify(userDistinctIdList),
          callback: function (response) {
            var usersMetaData = JSON.parse(response);
            var columnData = me.state.columnData;
            columnData.forEach(function(userData){
              var userMetaInfo = usersMetaData.find(function(userInfo){
                return userInfo.userId === userData.userId
              });
              userMetaInfo.userDefinedFields.forEach(
                function(udfData){
                  userData[Skilltron.model.UserDefinedField.getFormattedFieldKey(udfData.fieldName)] = udfData.fieldValue;
                }
              )
            });
            me.setState({
                columnData: columnData,
                enableExportBtn: true
            });
          }
      });
      getUserDefinedFieldsOfUsersOperation.submitRequest();
    },

    getColumnConfig: function(){
      var columns = [
        {
            key: "userFullName",
            name: "User Name",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "userName",
            name: "UserID",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "date",
            name: "Date of Attempt",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.DATE
        },
        {
            key: "averageTime",
            name: "Avg Time Taken",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "totalCorrect",
            name: "Questions Right",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "highScore",
            name: "High Score",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        },
        {
            key: "status",
            name: "Status",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.STRING
        },
        {
            key: "totalSessions",
            name: "# Attempts",
            cls: "col-xs-2 break-long-text",
            sortable: true,
            type: Skilltron.model.ColumnType.NUMBER
        }
      ];

      this.state.userDefinedFields.forEach(function(fieldData){
          columns.push({
            key: Skilltron.model.UserDefinedField.getFormattedFieldKey(fieldData.fieldName),
            name: fieldData.fieldName,
            cls: "col-xs-2 break-long-text",
            type: Skilltron.model.ColumnType.STRING
          })
      });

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
            <div className="loading-message">{'Loading Game Metrics by User...'}</div>
        </div>
      );
      return loadingView;
    },

    exportFeedbackDetails: function () {
        this.setState({isDownloading: true});
        var excelColumns = [];
        var columnData = this.getColumnConfig();
        var columnslength = columnData.length - 1;
        columnData.forEach(function (column, index) {
            if(columnslength !== index){
              excelColumns.push({
                  fieldName: column.key,
                  fieldDisplayName: column.name
              });
            }
        });
        var excelRows = this.state.columnData.map(function(data){
          delete data.unformattedAverageTime;
          return data;
        });

        var me = this;
        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows.sort(function (program1, program2) {
                var nameA = program1.userFullName.toUpperCase();
                var nameB = program2.userFullName.toUpperCase();
                if (nameA < nameB) {
                    return -1;
                }
                if (nameA > nameB) {
                    return 1;
                }
                return 0;
            }),
            workSheetName: "Game-Analytics-Details-by-Users"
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
                var fileName = "Game-Analytics-Details-by-Users.xlsx";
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
