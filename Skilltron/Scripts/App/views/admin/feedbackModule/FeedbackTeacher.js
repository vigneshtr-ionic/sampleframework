Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.FeedbackTeacher = React.createClass({
  mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin , SkilltronUI.mixin.TimeDurationTabsMixin],

  propTypes: {
    userContext: React.PropTypes.number,
    user: React.PropTypes.object,
    userContext : React.PropTypes.number
  },

  getInitialState: function() {
    return {
      rowsData: [],
      columns: [],
      isDownloading: false,
      options: [],
      firstView: true,
      programList: [],
      drilldown: this.DrilldownMode.TEACHER,
      selectedProgramIds: [],
      drilldownInfo: {
        teacherName: "",
        userId: 0,
        planItemId: 0,
        batchId: 0,
        programName: "",
        lessonName: "",
        liveSessionName: ""
      }
    };
  },

  showFetchingMessage: function() {
    var message = S.getLocaleText(
        "analyticsView.sessionAnalytics.feedbackReport.searchInProgress"
      ),
      containerCls = "student-analytics-ctr white-bg text-center";
    return (
      <div className="admin-feedback live-class-analytics">
      {this.renderTimeTabs("time-tabs-ctr" , true)}
        {this.getCenteredMessageDisplay(containerCls, message, true)}
      </div>
    );
  },

  showData: function() {
    var exportButtonCls =
      Heuristix.support.os.ios || this.state.rowsData.length === 0
        ? " hide"
        : "";

    var courseView = (
      <div className="admin-feedback live-class-analytics full-height">
      {this.renderTimeTabs("time-tabs-ctr" , true)}
        <div className="feedback-ctr student-analytics-ctr white-bg text-center">
          <SkilltronUI.util.SearchWidget
            key={new Date().valueOf()}
            nonSelectable={true}
            rowsData={this.state.rowsData}
            columns={this.state.columns}
            identifierColumn="identifier"
            ctrCls={"feedback-students-widget col-lg-10 col-xs-12"}
            editable={false}
            deletable={false}
            searchable={false}
            hideBottomButtons={true}
            sortColumn="teacherName"
            sortOrder="asc"
          />
        </div>
        <div className="buttons-ctr hidden-xs">
        <AppButton
        buttonLabel={
            this.state.isDownloading
            ? "common.exporting"
            : "Export to Excel"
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
    );

    if (this.state.drilldown == this.DrilldownMode.COURSE) {
      var drilldownDetail = (
        <SkilltronUI.view.admin.DrilldownTeacher
          onChange={this.switchDrilldownMode}
          userId={this.state.drilldownInfo.userId}
          startDate={this.state.availableFrom}
          endDate={this.state.availableUntil}
          user={this.props.user}
        />
      );
      var drilldownLessonHeader = "";
    } else {
        var sessionParams = {
            planItemId: this.state.drilldownInfo.planItemId ,
            batchId: this.state.drilldownInfo.batchId
        }
      var drilldownDetail = (
        <div className="drilldown-lesson full-height">
        <SkilltronUI.view.SessionAnalyticsReportView user={this.props.user}
          sessionParameters={sessionParams}
          adminCanViewAnalytics={true}
          userContext= {this.props.userContext}
          onClose={this.switchDrilldownMode.bind(
              this,
              this.state.drilldownInfo,
              this.state.drilldown - 1
          )}
        />
        </div>
      );
      var drilldownLessonHeader = S.getLocaleText(
        "analyticsView.teacherAnalytics.drilldownheadExtended"
      ).format(
        this.state.drilldownInfo.programName,
        this.state.drilldownInfo.courseName,
        this.state.drilldownInfo.liveSessionName,
        this.state.drilldownInfo.lessonName
      );
    }

    var drilldownView = (
      <div className="admin-feedback full-height">
        <div className={"batch-analytics-title-ctr"}>
          <AppButton
          buttonIconCls="icon-back"
          buttonCls="batch-analytics-close-icon"
          clickHandler={this.switchDrilldownMode.bind(
              this,
              this.state.drilldownInfo,
              this.state.drilldown - 1
          )}
          />
          <div className="session-analytics-title">
            {S.getLocaleText(
              "analyticsView.teacherAnalytics.drilldownhead"
            ).format(this.state.drilldownInfo.teacherName)}
            {drilldownLessonHeader}
          </div>
        </div>
        {drilldownDetail}
      </div>
    );

    var toRender;
    if (this.state.drilldown == this.DrilldownMode.TEACHER) {
      toRender = courseView;
    } else {
      toRender = drilldownView;
    }

    return <div className="full-height">{toRender}</div>;
  },

  showEmptyData: function() {
    var containerCls = "student-analytics-ctr white-bg text-center";
    var message = this.state.firstView ?
        S.getLocaleText("analyticsView.sessionAnalytics.feedbackReport.startYourSearchMessage") :
        S.getLocaleText("analyticsView.sessionAnalytics.feedbackReport.emptyMessageSurvey");
    return (
      <div className="admin-feedback live-class-analytics full-height">
      {this.renderTimeTabs("time-tabs-ctr" , true)}
        <SkilltronUI.util.EmptyDataView
          displayMsg={message}
          iconCls="icon-feedback"
          ctrCls={containerCls}
        />
      </div>
    );
  },

  componentDidMount: function() {
      this.performSearch();
  },

  switchDrilldownMode: function(temp, drilldownMode, event) {
    var drilldownState = {
      drilldown: drilldownMode,
      drilldownInfo: this.state.drilldownInfo
    };
    drilldownMode !== this.DrilldownMode.TEACHER
      ? Object.keys(temp).forEach(function(key, index) {
          drilldownState.drilldownInfo[key] = temp[key];
        })
      : (drilldownState.drilldownInfo = {
          teacherName: "",
          userId: 0,
          planItemId: 0,
          batchId: 0
        });
    this.setState(drilldownState);
  },

  onTimeSelection: function(){
    this.performSearch();
  },

  performSearch: function() {
    var me = this;

    me.setState({
      loadingState:
        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
    });

    var parameters = {
        startDate: moment(this.state.availableFrom).startOf("day"),
        endDate: moment(this.state.availableUntil).hours(23).minutes(59)
    };

    var getRowData = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getServerUrl(
        "api/course/getFeedbackAnalyticsByTeacher"
      ),
      callType: Heuristix.AjaxCaller.MethodTypes.POST,
      parameterString: JSON.stringify(parameters),
      suppressEvents: true,
      callback: function(data) {
        var response = JSON.parse(data);
        var surveyQuestions = response.questions;
        var participantResponses = response.teacherInfo;

        if (participantResponses.length > 0) {
          me.setState({
            loadingState:
              SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates
                .FETCHED_AND_AVAILABLE,
            columns: me.getColumnsForTheTable(surveyQuestions),
            rowsData: me.getRowsForTheTable(participantResponses)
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

  getRowsForTheTable: function(allRows) {
    var customRows = [];
    for (var index = 0; index < allRows.length; index++) {
      var customObject = {},
        answers;
      customObject.identifier = index;
      customObject.teacherName = allRows[index].teacherName;
      customObject.noOfLiveClasses = allRows[index].noOfLiveClasses;
      customObject.attendancePercentage = allRows[index].attendancePercentage;
      customObject.userId = allRows[index].userId;
      answers = allRows[index].averageResponse;
      for (feild in answers) {
        customObject[feild] = answers[feild].toFixed(2);
      }
      customRows.push(customObject);
    }
    return customRows;
  },

  getColumnsForTheTable: function(allColumns) {
    var me = this;
    var defaultColumns = [
      {
        key: "teacherName",
        name: S.getLocaleText("common.teacher"),
        cls: "col-sm-2 col-xs-3 text-center",
        sortable: false,
        searchable: false,
        filterable: false,
        type: Skilltron.model.ColumnType.STRING,
        renderer: function(data) {
          var params = {
            userId: data.userId,
            teacherName: data.teacherName
          };
          return (
            <span
              className="course-name-text"
              onClick={me.switchDrilldownMode.bind(
                me,
                params,
                me.DrilldownMode.COURSE
              )}
            >
              {data.teacherName}
            </span>
          );
        }
      },
      {
        key: "noOfLiveClasses",
        name: (me.props.user.isK12Segment()) ? S.getLocaleText("analyticsView.courseAnalytics.liveSessionColumnHeading") : S.getLocaleText("analyticsView.courseAnalytics.liveModuleColumnHeading"),
        cls: "col-sm-2 col-xs-3 live-classes-ctr text-center",
        sortable: false,
        searchable: false,
        filterable: false,
        type: Skilltron.model.ColumnType.NUMBER,
        renderer: function(data) {
          return data.noOfLiveClasses;
        }
    },
    {
      key: "attendancePercentage",
      name: S.getLocaleText("analyticsView.courseAnalytics.attendancePercentage"),
      cls: "col-sm-2 col-xs-3 live-classes-ctr text-center",
      sortable: false,
      searchable: false,
      filterable: false,
      type: Skilltron.model.ColumnType.STRING,
      renderer: function(data) {
          return (<SkilltronUI.util.ProgressDisplayElement trailColor="#f8f8f8" ctrCls="live-class-analytics-percentage" setCompletionAccents={true} animationDuration={1400} trailAccent="accent1" progressElementType="Line" strokeWidth={15}  value={Math.round(data.attendancePercentage)} identifier={"attendance-percentage-for-{0}".format(data.userId)} />);
      }
    }
    ];

    var insertAfterNoOfColumns = 3;
    var questionArray = allColumns;
    for (var index = 0; index < questionArray.length; index++) {
      defaultColumns.insertArrayAt(index + insertAfterNoOfColumns, {
        key: questionArray[index].questionId,
        name: questionArray[index].questionText,
        cls:
          "added-columns-container break-long-text " +
          (questionArray[index].questionType !==
          me.SurveyQuestionTypes.TEXT_RATING
            ? "extra-width "
            : "") +
          (questionArray[index].questionType ===
          me.SurveyQuestionTypes.TEN_STAR_RATING
            ? "admin-feedback-star-rating"
            : ""),
        sortable: false,
        searchable: false,
        filterable: false,
        renderer: function(data, key) {
          for (var index = 0; index < questionArray.length; index++) {
            if (questionArray[index].questionId === key) {
              if (
                questionArray[index].questionType ===
                me.SurveyQuestionTypes.TEXT_RATING
              ) {
                if (data[key] != null) {
                  return data[key];
                }
              } else if (
                questionArray[index].questionType ===
                me.SurveyQuestionTypes.TEN_STAR_RATING
              ) {
                if (data[key] != null) {
                  return (
                    <SkilltronUI.util.RatingStars
                      totalStarCount={10}
                      ratingStarCount={data[key]}
                      appIconSize={24}
                      showRateCountText={true}
                    />
                  );
                }
              } else {
                if (data[key] != null) {
                  return (
                    <SkilltronUI.util.RatingStars
                      totalStarCount={5}
                      ratingStarCount={data[key]}
                      appIconSize={24}
                      showRateCountText={true}
                    />
                  );
                }
              }
            }
          }
        }
      });
    }
    return defaultColumns;
  },

  exportFeedbackDetails: function() {
    this.setState({ isDownloading: true });
    var excelColumns = [];
    var columnslength = this.state.columns.length - 1;
    this.state.columns.map(function(column, index) {
      columnslength !== index
        ? excelColumns.push({
            fieldName: column.key,
            fieldDisplayName: column.name
          })
        : null;
    });
    var excelRows = this.state.rowsData;

    var exportRequest = {
      excelFields: excelColumns,
      data: excelRows.sort(function(program1, program2) {
        var nameA = program1.teacherName.toUpperCase();
        var nameB = program2.teacherName.toUpperCase();
        if (nameA < nameB) {
          return -1;
        }
        if (nameA > nameB) {
          return 1;
        }
        return 0;
      }),
      workSheetName: "CourseFeedbackDetails"
    };
    var me = this;

    var exportFeedbackDetailsRequest = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getServerUrl(
        "api/user/exportDataToExcel"
      ),
      callType: Heuristix.AjaxCaller.MethodTypes.POST,
      parameterString: JSON.stringify(exportRequest),
      suppressEvents: true,
      callback: function(data) {
        var fileData = [data];
        var fileName = "{0}-{1}.xlsx".format(
          "SessionFeedbackDetails",
          moment(new Date()).format("MM-DD-YYYY HH:MM")
        );
        Skilltron.app.SimpleFileHelper.downloadBlobAsFile(
          fileData,
          fileName,
          "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        );
        me.setState({ isDownloading: false });
      }
    });
    exportFeedbackDetailsRequest.submitRequest({ responseType: "arraybuffer" });
  },

  SurveyQuestionTypes: {
    TEN_STAR_RATING: 1,
    FIVE_STAR_RATING: 2,
    TEXT_RATING: 3
  },

  DrilldownMode: {
    TEACHER: 1,
    COURSE: 2,
    LIVESESSION: 3
  },

  FeedbackType: {
    COURSE: 1,
    TEACHER: 2
  }
});
