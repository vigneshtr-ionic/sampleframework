Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.FeedbackReport = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        planItemId: React.PropTypes.number,
        batchId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        user: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            rowsData: [],
            columns: [],
            totalStudentsCount: 0,
            attendedStudentsCount: 0,
            isDownloading: false
        };
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("analyticsView.sessionAnalytics.feedbackReport.fetchInProgress"),
            containerCls = "student-analytics-ctr text-center";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    showData: function () {
      var exportButtonCls = Heuristix.support.os.ios || this.state.attendedStudentsCount === 0 ? " hide" : "";
        return (
            <div className="feedback-ctr">
                {this.showParticipantsPercentage()}
                <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                               nonSelectable={true}
                                               rowsData={this.state.rowsData}
                                               columns={this.state.columns}
                                               identifierColumn="identifier"
                                               ctrCls={"feedback-students-widget col-lg-10 col-xs-12"}
                                               editable={false}
                                               deletable={false}
                                               searchable={false}
                                               hideBottomButtons={true}
                                               sortColumn="displayName"
                                               sortOrder="asc"/>
                 <div className="buttons-ctr hidden-xs">
                     <AppButton buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                                buttonCls={"session-analytics-export-btn" + exportButtonCls} disabled={this.state.isDownloading}
                                clickHandler={this.exportFeedbackDetails} buttonIconCls="icon-download"/>
                 </div>
            </div>
        );
    },

    showEmptyData: function () {
        var message = S.getLocaleText("analyticsView.sessionAnalytics.feedbackReport.emptyMessageSurveyResponse"),
            containerCls = "student-analytics-ctr text-center";
        if (this.state.columns.length === 0) {
            message = S.getLocaleText("analyticsView.sessionAnalytics.feedbackReport.emptyMessageSurvey");
        }
        return <SkilltronUI.util.EmptyDataView displayMsg={message} iconCls="icon-feedback" ctrCls={containerCls}/>;
    },

    componentDidMount: function () {
        var me = this;
        var apiEndpoint = me.props.user.isK12Segment()
                                                ? ("api/lessonplanning/getClassFeedbackDetails/{0}/{1}".format(me.props.planItemId, me.props.batchId))
                                                : ("api/module/getLiveModuleFeedbackDetails/{0}".format(me.props.moduleId));

        var getSessionFeedbackReportDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiEndpoint),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var sessionFeedbackDetails = JSON.parse(data);
                if (sessionFeedbackDetails.surveyQuestions.length > 0) {
                    if (sessionFeedbackDetails.participantResponses.length > 0) {
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            columns: me.getColumnsForTheTable(sessionFeedbackDetails.surveyQuestions),
                            rowsData: me.getRowsForTheTable(sessionFeedbackDetails.participantResponses),
                            totalStudentsCount: sessionFeedbackDetails.studentCount,
                            attendedStudentsCount: me.getAttendedStudentsCount(sessionFeedbackDetails.participantResponses)
                        }, function () {
                            me.updateFeedbackProgressBar();
                        });
                    } else {
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                            columns: me.getColumnsForTheTable(sessionFeedbackDetails.surveyQuestions)
                        });
                    }
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    })
                }
            }
        });

        getSessionFeedbackReportDetails.submitRequest();
    },

    getRowsForTheTable: function (allRows) {
        var customRows = [];
        for (var index = 0; index < allRows.length; index++) {
            var customObject = {}, answers;
            customObject.identifier = index;
            customObject.userName = allRows[index].userName;
            customObject.displayName = allRows[index].firstName + " " + allRows[index].lastName;
            answers = allRows[index].responses;
            for (var ind = 0; ind < answers.length; ind++) {
                customObject[answers[ind].questionId] = answers[ind].answer;
            }
            customRows.push(customObject);
        }
        return customRows;
    },

    getAttendedStudentsCount: function (allRows) {
        var attendedStudentsCount = 0;
        for (var index = 0; index < allRows.length; index++) {
            if (allRows[index].responses.length > 0) {
                attendedStudentsCount++;
            }
        }
        return attendedStudentsCount;
    },

    getColumnsForTheTable: function (allColumns) {
        var me = this;
        var defaultColumns = [
            {
                key: "displayName",
                name: S.getLocaleText("analyticsView.sessionAnalytics.studentsNameColumnHeading"),
                cls: "col-sm-4 col-xs-3 student-name-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return data.displayName;
                }
            }
        ];
        var insertAfterNoOfColumns = 1;
        var questionArray = allColumns;
        for (var index = 0; index < questionArray.length; index++) {
            defaultColumns.insertArrayAt(index + insertAfterNoOfColumns, {
                key: questionArray[index].questionId,
                name: questionArray[index].questionText,
                cls: "added-columns-container break-long-text " + (questionArray[index].questionType !== me.SurveyQuestionTypes.TEXT_RATING ? "extra-width" : ""),
                sortable: false,
                searchable: false,
                filterable: false,
                renderer: function (data, key) {
                    for (var index = 0; index < questionArray.length; index++) {
                        if (questionArray[index].questionId === key) {
                            if (questionArray[index].questionType === me.SurveyQuestionTypes.TEXT_RATING) {
                                if (data[key] != null) {
                                    return data[key];
                                }
                            } else if (questionArray[index].questionType === me.SurveyQuestionTypes.TEN_STAR_RATING) {
                                if (data[key] != null) {
                                    return (
                                        <SkilltronUI.util.RatingStars totalStarCount={10}
                                                                      ratingStarCount={data[key]}
                                                                      appIconSize={24} showRateCountText={true}/>
                                    );
                                }
                            } else {
                                if (data[key] != null) {
                                    return (
                                        <SkilltronUI.util.RatingStars totalStarCount={5}
                                                                      ratingStarCount={data[key]}
                                                                      appIconSize={24} showRateCountText={true}/>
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

    showParticipantsPercentage: function () {
        var attendancePercentage = this.state.totalStudentsCount !== 0 ? (this.state.attendedStudentsCount / this.state.totalStudentsCount) * 100 : 0;
        return (
            <div className="participant-percent-ctr">
                <div className="progressbar-item circle">
                    <div id={"progressbar_participant"} className="progress-circle" data-value={attendancePercentage}/>
                </div>
                <div className="inactive-count">{this.state.attendedStudentsCount}</div>
                <span className="preserve-whitespace">{S.getLocaleText("analyticsView.sessionAnalytics.feedbackReport.participantsAnsweredText").format(this.state.totalStudentsCount)}</span>
            </div>
        );
    },

    exportFeedbackDetails: function () {
        this.setState({isDownloading: true});
        var excelColumns = this.state.columns.map(function (column, index) {
            return {
                fieldName: column.key,
                fieldDisplayName: column.name
            };
        });
        var excelRows = this.state.rowsData;

        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows.sort(function (student1, student2) {
                var nameA = student1.displayName.toUpperCase();
                var nameB = student2.displayName.toUpperCase();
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
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            suppressEvents: true,
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("SessionFeedbackDetails", moment(new Date()).format('MM-DD-YYYY HH:MM'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        exportFeedbackDetailsRequest.submitRequest({responseType: "arraybuffer"});
    },

    updateFeedbackProgressBar: function () {
        var element = document.querySelector("#progressbar_participant");
        var bar = new ProgressBar.Circle(element, {
            strokeWidth: 10,
            easing: 'easeInOut',
            duration: 1400,
            trailColor: '#eee',
            trailWidth: 10,
            svgStyle: {
                height: "85px",
                width: "85px"
            }
        });

        var fraction = parseInt(element.getAttribute("data-value")) / 100;
        bar.animate(fraction, {
            duration: 250,
            step: function (state, circle) {
                circle.setText(parseInt(element.getAttribute("data-value")) + "%");
            }
        });
    },

    SurveyQuestionTypes: {
        TEN_STAR_RATING: 1,
        FIVE_STAR_RATING: 2,
        TEXT_RATING: 3
    }
});
