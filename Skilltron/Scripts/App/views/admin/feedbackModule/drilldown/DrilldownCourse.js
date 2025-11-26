Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.DrilldownCourse = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        onChange: React.PropTypes.func,
        courseId: React.PropTypes.number,
        batchId: React.PropTypes.number,
        startDate: React.PropTypes.object,
        endDate: React.PropTypes.object,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        isTeacher: React.PropTypes.bool
    },

    getInitialState: function () {
        return {
            rowsData: [],
            columns: [],
            isDownloading: false,
            options: [],
            value: "",
            lessonList: [],
            courseId: this.props.courseId,
            startDate: this.props.startDate,
            endDate: this.props.endDate,
            isTeacher: false
        };
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText(
            "analyticsView.sessionAnalytics.feedbackReport.drilldownInProgress"
            ),
            containerCls = "student-analytics-ctr white-bg text-center";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    changeHandler: function (e) {
        if (typeof this.props.onChange === "function") {
            this.props.onChange(e.target.value);
        }
    },

    showData: function () {
        var exportButtonCls =
            Heuristix.support.os.ios || this.state.rowsData.length === 0
                ? " hide"
                : "";
        return (
            <div className="admin-feedback live-class-analytics full-height">
                <div className="text-center full-height">
                    <div className="feedback-ctr">
                        <SkilltronUI.util.SearchWidget
                            key={new Date().valueOf()}
                            nonSelectable={true}
                            rowsData={this.state.rowsData}
                            columns={this.state.columns}
                            identifierColumn="identifier"
                            ctrCls={
                                "feedback-students-widget drilldown-head-nopad col-lg-10 col-xs-12"
                            }
                            editable={false}
                            deletable={false}
                            searchable={false}
                            hideBottomButtons={true}
                            sortColumn="lessonName"
                            sortOrder="asc"
                        />
                    </div>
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
    },

    showEmptyData: function () {
        var message = S.getLocaleText(
            "analyticsView.sessionAnalytics.feedbackReport.emptyMessageSurveyResponse"
            ),
            containerCls = "student-analytics-ctr white-bg text-center";
        if (this.state.columns.length === 0) {
            message = S.getLocaleText(
                "analyticsView.sessionAnalytics.feedbackReport.emptyMessageSurvey"
            );
        }
        return (
            <SkilltronUI.util.EmptyDataView
                displayMsg={message}
                iconCls="icon-feedback"
                ctrCls={containerCls}
            />
        );
    },

    componentDidMount: function () {
        var me = this;
        var parameters = {
            batchId: this.props.batchId,
            courseId: this.props.courseId,
            startDate: moment(me.state.startDate).startOf("day"),
            endDate: moment(me.state.endDate).hours(23).minutes(59)
        };

        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/course/getFeedbackAnalyticsByBatch"
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(parameters),
            suppressEvents: true,
            callback: function (response) {
                var data = JSON.parse(response);
                var surveyQuestions = data.questions;
                var participantResponses = data.lessonDetails;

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
                        columns: me.getColumnsForTheTable(surveyQuestions)
                    });
                }
            }
        });
        getRowData.submitRequest();
    },

    getRowsForTheTable: function (allRows) {
        var customRows = [];
        for (var index = 0; index < allRows.length; index++) {
            var customObject = {},
                questioncount = 0,
                batchNames,
                answers;

            /*if(this.props.user.isK12Segment()){
              batchNames = " (" +allRows[index].batchName +")"
            }else{
              batchNames = ''
          }*/

            customObject.identifier = index;
            customObject.lessonName = allRows[index].lessonName;
            customObject.liveSessionName = allRows[index].liveSessionName;
            customObject.deliveredBy = allRows[index].deliveredBy;
            customObject.lessonId = allRows[index].lessonId;
            customObject.batchName = allRows[index].batchName;
            customObject.attendancePercentage = allRows[index].attendancePercentage;
            customObject.planItemId = allRows[index].planItemId;
            customObject.batchId = allRows[index].batchId;
            //customObject.courseId = allRows[index].courseId;
            answers = allRows[index].averageResponse;
            for (feild in answers) {
                customObject[feild] = answers[feild].toFixed(2);
                questioncount++;
            }
            customObject.questioncount = questioncount;
            customRows.push(customObject);
        }
        return customRows;
    },

    getColumnsForTheTable: function (allColumns) {
        var me = this, count = 0;
        var k12LessonColumn = [
            {
                key: "lessonName",
                name: S.getLocaleText(
                    "analyticsView.courseAnalytics.lessonNameColumnHeading"
                ),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return data.lessonName;
                }
            }
        ];

        var defaultColumns = [
            {
                key: "liveSessionName",
                name: (me.props.user.isK12Segment()) ? S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.liveClassLabel") : S.getLocaleText("analyticsView.courseAnalytics.liveModuleColumnHeading"),
                cls: "col-sm-2 col-xs-3 live-session-ctr half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var temp;

                    if (me.props.user.isK12Segment()) {
                        if (data.questioncount > 0) {
                            temp = (
                                <span
                                    className="course-name-text"
                                    onClick={me.props.onChange.bind(
                                        this,
                                        {
                                            liveSessionName: data.liveSessionName,
                                            lessonName: data.lessonName,
                                            planItemId: data.planItemId,
                                            batchId: data.batchId
                                        },
                                        4
                                    )}
                                >
                  {data.liveSessionName}
                </span>
                            );
                        } else {
                            temp = data.liveSessionName;
                        }
                    } else {
                        temp = data.liveSessionName;
                    }

                    return temp;
                }
            },
            {
                key: "attendancePercentage",
                name: "Attendance Percentage",
                cls: "col-sm-2 col-xs-3 live-session-ctr text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    count++;
                    return (<SkilltronUI.util.ProgressDisplayElement trailColor="#f8f8f8"
                                                                     ctrCls="live-class-analytics-percentage"
                                                                     setCompletionAccents={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Line" height={50} width={50}
                                                                     strokeWidth={15}
                                                                     value={Math.round(data.attendancePercentage)}
                                                                     identifier={"attendance-percentage-for-{0}".format(data.planItemId)}/>)
                }
            },
            {
                key: "deliveredBy",
                name: S.getLocaleText(
                    "analyticsView.courseAnalytics.deliveredByColumnHeading"
                ),
                cls: "col-sm-2 col-xs-3 live-session-ctr text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return data.deliveredBy;
                }
            }
        ];

        if (this.props.user.isK12Segment()) {
            defaultColumns = k12LessonColumn.concat(defaultColumns)
        }

        if (!this.props.isTeacher) {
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
                    renderer: function (data, key) {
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
        }
        return defaultColumns;
    },

    exportFeedbackDetails: function () {
        this.setState({isDownloading: true});
        var excelColumns = [];
        var columnslength = this.state.columns.length - 1;
        this.state.columns.map(function (column, index) {
            excelColumns.push({
                fieldName: column.key,
                fieldDisplayName: column.name
            });
        });
        var excelRows = this.state.rowsData;
        delete excelRows.drilldown;

        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows.sort(function (program1, program2) {
                var nameA = program1.lessonName.toUpperCase();
                var nameB = program2.lessonName.toUpperCase();
                if (nameA < nameB) {
                    return -1;
                }
                if (nameA > nameB) {
                    return 1;
                }
                return 0;
            }),
            workSheetName: "SessionFeedbackDetails"
        };
        var me = this;

        var exportFeedbackDetailsRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/user/exportDataToExcel"
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            suppressEvents: true,
            callback: function (data) {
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
                me.setState({isDownloading: false});
            }
        });
        exportFeedbackDetailsRequest.submitRequest({responseType: "arraybuffer"});
    },

    SurveyQuestionTypes: {
        TEN_STAR_RATING: 1,
        FIVE_STAR_RATING: 2,
        TEXT_RATING: 3
    }
});
