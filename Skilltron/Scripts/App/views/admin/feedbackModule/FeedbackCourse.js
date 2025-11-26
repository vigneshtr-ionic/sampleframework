Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.FeedbackCourse = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.TimeDurationTabsMixin],

    propTypes: {
        user: React.PropTypes.object,
        programIds: React.PropTypes.array,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            rowsData: [],
            columns: [],
            isDownloading: false,
            options: [],
            programList: [],
            drilldown: this.DrilldownModes.PROGRAM,
            selectedProgramIds: [],
            firstView: true,
            surveyQuestions: [],
            courseData: [],
            drilldownInfo: {
                courseId: 0,
                programName: "",
                courseName: "",
                lessonName: "",
                liveSessionName: "",
                planItemId: 0,
                batchId: 0
            },
            isTeacher: false
        };
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText(
            "analyticsView.sessionAnalytics.feedbackReport.searchInProgress"
            ),
            containerCls = "student-analytics-ctr white-bg text-center";
        return (
            <div className="admin-feedback live-class-analytics full-height">
                {this.renderTimeTabs("time-tabs-ctr", true)}
                {this.getCenteredMessageDisplay(containerCls, message, true)}
            </div>
        );
    },

    showData: function () {
        var exportButtonCls =
            Heuristix.support.os.ios || this.state.rowsData.length === 0
                ? " hide"
                : "";

        var courseView = (
            <div className="admin-feedback live-class-analytics full-height">
                {this.renderTimeTabs("time-tabs-ctr", true)}
                <div className="student-analytics-ctr white-bg text-center feedback-ctr">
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
                        sortColumn="programName"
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

        var drilldownLessonHeader = "",
            drilldownDetail;
        if (this.state.drilldown === this.DrilldownModes.COURSE) {
            drilldownDetail = (
                <SkilltronUI.view.admin.DrilldownCourse
                    onChange={this.switchDrilldownMode}
                    courseId={this.state.drilldownInfo.courseId}
                    batchId={this.state.drilldownInfo.batchId}
                    startDate={this.state.availableFrom}
                    endDate={this.state.availableUntil}
                    user={this.props.user}
                    isTeacher={this.state.isTeacher}
                />
            );
        } else if (this.state.drilldown === this.DrilldownModes.LIVESESSION) {
            drilldownLessonHeader = S.getLocaleText(
                "analyticsView.courseAnalytics.drilldownheadExtended"
            ).format(
                this.state.drilldownInfo.liveSessionName,
                this.state.drilldownInfo.lessonName
            );
            var sessionParams = {
                planItemId: this.state.drilldownInfo.planItemId,
                batchId: this.state.drilldownInfo.batchId,
                batchName: this.state.drilldownInfo[0].liveSessionName,
                className: this.state.drilldownInfoliveSessionName,
                name: drilldownLessonHeader
            }
            drilldownDetail = (
                <div className="drilldown-lesson full-height">
                    <SkilltronUI.view.SessionAnalyticsReportView user={this.props.user}
                                                                 sessionParameters={sessionParams}
                                                                 adminCanViewAnalytics={true}
                                                                 userContext={this.props.userContext}
                                                                 onClose={this.switchDrilldownMode.bind(
                                                                     this,
                                                                     this.state.drilldownInfo,
                                                                     this.state.drilldown - 1
                                                                 )}
                    />
                </div>
            );
        } else {
            drilldownDetail = (
                <div className="admin-feedback live-class-analytics full-height">
                    <div className="student-analytics-ctr white-bg text-center feedback-ctr">
                        <SkilltronUI.util.SearchWidget
                            key={new Date().valueOf()}
                            nonSelectable={true}
                            rowsData={this.getRowsForBatchTable(this.state.courseData)}
                            columns={this.getColumnsForBatchTable()}
                            identifierColumn="batchId"
                            ctrCls={"feedback-students-widget col-lg-12 col-xs-12"}
                            editable={false}
                            deletable={false}
                            searchable={false}
                            hideBottomButtons={true}
                            sortColumn="courseName"
                            sortOrder="asc"
                        />
                    </div>
                    <div className="buttons-ctr hidden-xs">
                        <AppButton
                            buttonLabel={
                                this.state.isDownloading
                                    ? "common.exporting"
                                    : "common.exportToExcel"
                            }
                            buttonCls={
                                "session-analytics-export-btn float-btm-btn" + exportButtonCls
                            }
                            disabled={this.state.isDownloading}
                            clickHandler={this.exportFeedbackDetails}
                            buttonIconCls="icon-download"
                        />
                    </div>
                </div>)
        }

        var drilldownHeading = (this.state.drilldown === this.DrilldownModes.BATCH) ? S.getLocaleText("analyticsView.courseAnalytics.batchDrilldownHeader").format(this.state.drilldownInfo.programName) : S.getLocaleText("analyticsView.courseAnalytics.drilldownhead").format(this.state.drilldownInfo.programName, this.state.drilldownInfo.courseName);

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
                        {drilldownHeading}
                        {drilldownLessonHeader}
                    </div>
                </div>
                {drilldownDetail}
            </div>
        );

        var toRender;
        if (this.state.drilldown === this.DrilldownModes.PROGRAM) {
            toRender = courseView;
        } else {
            toRender = drilldownView;
        }

        return <div className="full-height">{toRender}</div>;
    },

    showEmptyData: function () {
        var containerCls = "student-analytics-ctr white-bg text-center";
        var message = this.state.firstView ?
            S.getLocaleText("analyticsView.sessionAnalytics.feedbackReport.startYourSearchMessage") :
            S.getLocaleText("analyticsView.sessionAnalytics.feedbackReport.emptyMessageSurvey");

        return (
            <div className="admin-feedback live-class-analytics full-height">
                {this.renderTimeTabs("time-tabs-ctr", true)}
                <SkilltronUI.util.EmptyDataView
                    displayMsg={message}
                    iconCls="icon-feedback"
                    ctrCls={containerCls}
                />
            </div>
        );
    },

    componentDidMount: function () {
        this.performSearch();
    },


    switchDrilldownMode: function (courseData, drilldownMode, event) {
        var drilldownState = {
            drilldown: drilldownMode,
            drilldownInfo: this.state.drilldownInfo
        };
        if (drilldownMode !== this.DrilldownModes.PROGRAM) {
            Object.keys(courseData).forEach(function (key, index) {
                drilldownState.drilldownInfo[key] = courseData[key];
            })
        } else {
            (drilldownState.drilldownInfo = {
                programName: "",
                courseName: "",
                liveSessionName: "",
                planItemId: 0
            });
        }
        if (drilldownMode === this.DrilldownModes.BATCH) {
            drilldownState.drilldownInfo["programName"] = courseData[0].programName;
            drilldownState.drilldownInfo["courseName"] = "";
            drilldownState["courseData"] = courseData;
        }
        if (this.state.drilldown === this.DrilldownModes.COURSE) {
            drilldownState["courseData"] = this.state.courseData;
        }
        this.setState(drilldownState);
    },


    onTimeSelection: function () {
        this.performSearch();
    },

    performSearch: function () {
        this.setState({
            loadingState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            firstView: false
        });

        var parameters = {
            startDate: moment(this.state.availableFrom).startOf("day"),
            endDate: moment(this.state.availableUntil).hours(23).minutes(59)
        };
        if (this.props.programIds) {
            parameters.objectIds = this.props.programIds;
        }
        var me = this;
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/course/getFeedbackAnalyticsByProgram"
            ),
            parameterString: JSON.stringify(parameters),
            suppressEvents: true,
            callback: function (data) {
                var response = JSON.parse(data);
                var surveyQuestions = response.questions;
                var couseGroups = response.courseDetails.groupBy(function (item) {
                    return item.programName;
                });
                couseGroups.forEach(function (courseInfo) {
                    var sumOfClasses = 0, weightedSum = 0;
                    courseInfo.values.forEach(function (classInfo) {
                        sumOfClasses = sumOfClasses + classInfo.noOfLiveClasses;
                        weightedSum = weightedSum + (classInfo.attendancePercentage * classInfo.noOfLiveClasses);
                    })
                    courseInfo["averageOfAttendances"] = weightedSum / sumOfClasses;
                    courseInfo["noOfLiveClasses"] = sumOfClasses;
                });

                if (response.courseDetails.length > 0) {
                    var teacherRecords = response.courseDetails.filter(function (courseDetail) {
                        return courseDetail.isTeacher === true;
                    });
                    me.setState({
                        loadingState:
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates
                            .FETCHED_AND_AVAILABLE,
                        surveyQuestions: surveyQuestions,
                        isTeacher: (teacherRecords.length > 0),
                        columns: me.getColumnsForTheMainTable(surveyQuestions, (teacherRecords.length > 0)),
                        rowsData: me.getRowsForTheMainTable(couseGroups)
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

    getRowsForBatchTable: function (allRows) {
        var customRows = [];
        for (var index = 0; index < allRows.length; index++) {
            var customObject = {},
                answers;
            customObject.identifier = index;
            customObject.batchName = allRows[index].batchName;
            customObject.batchId = allRows[index].batchId;
            customObject.programName = allRows[index].programName;
            customObject.courseName = allRows[index].courseName;
            customObject.noOfLiveClasses = allRows[index].noOfLiveClasses;
            customObject.courseId = allRows[index].courseId;
            customObject.attendancePercentage = allRows[index].attendancePercentage;
            answers = allRows[index].averageResponse;
            for (var field in answers) {
                customObject[field] = answers[field].toFixed(2);
            }
            if (this.state.isTeacher) {
                if (allRows[index].isTeacher) {
                    customRows.push(customObject);
                }
            }
            else {
                customRows.push(customObject);
            }
        }
        return customRows;
    },

    getRowsForTheMainTable: function (allRows) {
        var customRows = [];
        for (var index = 0; index < allRows.length; index++) {
            var customObject = {},
                answers;
            customObject.identifier = index;
            customObject.programName = allRows[index].values[0].programName;
            customObject.courseName = allRows[index].values[0].courseName;
            customObject.noOfLiveClasses = allRows[index].noOfLiveClasses;
            customObject.programId = allRows[index].values[0].programId;
            customObject.courseId = allRows[index].values[0].courseId;
            customObject.attendancePercentage = allRows[index].averageOfAttendances;
            customObject.courseData = allRows[index].values;
            answers = allRows[index].values[0].averageResponse;
            for (var field in answers) {
                customObject[field] = answers[field].toFixed(2);
            }
            customRows.push(customObject);
        }
        return customRows;
    },

    getColumnsForTheMainTable: function (allColumns, isTeacher) {
        var me = this;
        var defaultColumns = [
            {
                key: "programName",
                name: S.getLocaleText(
                    "analyticsView.courseAnalytics.programColumnHeading"
                ),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return (<span
                        className="course-name-text"
                        onClick={me.switchDrilldownMode.bind(
                            me,
                            data.courseData,
                            me.DrilldownModes.BATCH
                        )}
                    >
                    {data.programName}
                  </span>);
                }
            },
            {
                key: "noOfLiveClasses",
                name: (this.props.user.isK12Segment()) ? S.getLocaleText("analyticsView.courseAnalytics.liveSessionColumnHeading") : S.getLocaleText("analyticsView.courseAnalytics.liveModuleColumnHeading"),
                cls: "col-sm-2 col-xs-3 live-classes-ctr text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "attendancePercentage",
                name: "Attendance Percentage",
                cls: "col-sm-2 col-xs-3 live-classes-ctr text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement trailColor="#f8f8f8"
                                                                     ctrCls="live-class-analytics-percentage"
                                                                     setCompletionAccents={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Line" strokeWidth={15}
                                                                     value={Math.round(data.attendancePercentage)}
                                                                     identifier={"attendance-percentage-for-{0}-{1}".format(data.programId, data.courseId)}/>);
                }
            }
        ];


        if (!isTeacher) {
            var insertAfterNoOfColumns = 3,
                questionArray = allColumns;
            for (var index = 0; index < questionArray.length; index++) {
                var ctrCls = "added-columns-container break-long-text " + (questionArray[index].questionType !== me.SurveyQuestionTypes.TEXT_RATING ? "extra-width " : "") + (questionArray[index].questionType === me.SurveyQuestionTypes.TEN_STAR_RATING ? "admin-feedback-star-rating" : "");
                defaultColumns.insertArrayAt(index + insertAfterNoOfColumns, {
                    key: questionArray[index].questionId,
                    name: questionArray[index].questionText,
                    cls: ctrCls,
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

    getColumnsForBatchTable: function () {
        var me = this, count = 0;
        var defaultColumns = [
            {
                key: "courseName",
                name: S.getLocaleText(
                    "analyticsView.courseAnalytics.CourseColumnHeading"
                ),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "batchName",
                name: S.getLocaleText("common.batches"),
                cls: "col-sm-2 col-xs-3 live-classes-ctr text-center half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var params = {
                        courseId: data.courseId,
                        programName: data.programName,
                        courseName: data.courseName,
                        liveSessionName: "",
                        planItemId: 0,
                        batchId: data.batchId
                    };
                    return (
                        <span
                            className="course-name-text"
                            onClick={me.switchDrilldownMode.bind(
                                me,
                                params,
                                me.DrilldownModes.COURSE
                            )}
                        >
                {data.batchName}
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
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "attendancePercentage",
                name: S.getLocaleText("analyticsView.courseAnalytics.attendancePercentage"),
                cls: "col-sm-2 col-xs-3 live-classes-ctr text-center",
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
                                                                     identifier={"attendance-percentage-for-{0}-{1}".format(data.courseId, data.batchId)}/>);
                }
            }
        ];

        if (!this.state.isTeacher) {
            var insertAfterNoOfColumns = 4;
            var questionArray = me.state.surveyQuestions;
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
        var columnData = this.state.drilldown === 1 ? this.state.columns : this.getColumnsForBatchTable();
        var columnslength = columnData.length - 1;
        columnData.map(function (column, index) {
            columnslength !== index
                ? excelColumns.push({
                    fieldName: column.key,
                    fieldDisplayName: column.name
                })
                : null;
        });
        var excelRows = this.state.drilldown === 1 ? this.state.rowsData : this.getRowsForBatchTable(this.state.courseData);
        if (this.state.drilldown === 1) {
            excelRows.forEach(function (row) {
                delete row.courseData;
            })
        }

        var me = this;
        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows.sort(function (program1, program2) {
                var nameA = me.state.drilldown === 1 ? program1.programName.toUpperCase() : program1.courseName.toUpperCase();
                var nameB = me.state.drilldown === 1 ? program2.programName.toUpperCase() : program2.courseName.toUpperCase();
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
    },

    DrilldownModes: {
        PROGRAM: 1,
        BATCH: 2,
        COURSE: 3,
        LIVESESSION: 4
    }
});
