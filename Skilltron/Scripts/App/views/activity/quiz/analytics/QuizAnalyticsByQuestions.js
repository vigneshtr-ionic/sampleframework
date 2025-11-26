Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizAnalyticsByQuestions = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        onBack: React.PropTypes.func,
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            onBack: Utils.emptyFn
        };
    },

    componentDidMount: function () {
        this.fetchQuizAnalyticsByQuestionDetails();
    },
    showEmptyData: function () {
        return (<div className={"quiz-score-report {0}".format(this.props.ctrCls)}>
            <div className="text-center">
                {S.getLocaleText("quizView.scoreDistribution.emptyMessage")}
            </div>
        </div>);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("quizView.scoreDistribution.fetchingMessage"),
            containerCls = " fetching-message quiz-score-report {0}".format(this.props.ctrCls);
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    showData: function () {
        var ctrCls = this.props.ctrCls || "v-span-viewport-below-top-bar";
        var columns = [
            {
                key: "questionText",
                name: S.getLocaleText("quizView.quizAnalytics.questionText"),
                cls: "col-sm-4 col-xs-12 break-long-text user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer:function(data){
                    return Skilltron.model.quiz.QuizQuestion.getQuestionAsText(data.questionText);
                }
            },
            {
                key: "sectionName",
                name: S.getLocaleText("quizView.quizAnalytics.sectionName"),
                cls: "col-sm-2  col-xs-12 break-long-text user-name half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "difficultyLevel",
                name: S.getLocaleText("quizView.quizAnalytics.difficultyLabel"),
                cls: "col-sm-1 col-xs-12 break-long-text  user-name half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer:function (data) {
                    if(data.difficultyLevel ===  Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY){
                        return S.getLocaleText("quizView.quizAnalytics.easyLabel");
                    }
                    else if(data.difficultyLevel ===  Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM){
                        return S.getLocaleText("quizView.quizAnalytics.mediumLabel");
                    }
                    else if(data.difficultyLevel ===  Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT){
                        return S.getLocaleText("quizView.quizAnalytics.difficultLabel");
                    }
                }
            },
            {
                key: "deliveredToUsers",
                name: S.getLocaleText("quizView.quizAnalytics.totalUsers"),
                cls: "col-sm-1 col-xs-12 break-long-text text-center user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "attemptedUsers",
                name: S.getLocaleText("quizView.quizAnalytics.attemptedUsers"),
                cls: "col-sm-2 col-xs-12 break-long-text text-center user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "usersAnsweredCorrectly",
                name: S.getLocaleText("quizView.quizAnalytics.usersAnsweredCorrectly"),
                cls: "col-sm-1 col-xs-12 break-long-text text-center user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "usersDidNotAttempt",
                name: S.getLocaleText("quizView.quizAnalytics.usersDidNotAttempt"),
                cls: "col-sm-1 col-xs-12 break-long-text text-center user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            }
        ];
        var exportButton = !this.props.user.isK12Segment() ? (<AppButton buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                                                                         disabled={this.state.isDownloading}
                                                                         clickHandler={this.exportToExcel}
                                                                         buttonIconCls="icon-download"/>) : null;
        return (
            <div className={"row quiz-analytics-by-question include-embed-buttons " + ctrCls}>
                <SkilltronUI.util.SearchWidget key={1}
                                               nonSelectable={true}
                                               identifierColumn="questionNumber"
                                               title={""}
                                               rowsData={this.state.analyticsData}
                                               columns={columns}
                                               hideBottomButtons={false}
                                               isPagingNeeded={true}
                                               ctrCls="col-xs-12 quiz-section-view-detail"
                                               editable={false}
                                               searchable={false}
                                               sortColumn= {"sectionName"}>
                    {exportButton}
                </SkilltronUI.util.SearchWidget>
            </div>);
    },   
    exportToExcel:function(){
        var columns = [
            {
                fieldName: 'questionText',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.questionText")
            }, {
                fieldName: 'sectionName',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.sectionLabel")
            },
            {
                fieldName: 'difficultyLevel',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.difficultyLevel")
            },
            {
                fieldName: 'deliveredToUsers',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.deliveredToUsers")
            },
            {
                fieldName: 'attemptedUsers',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.noOfUsersAttempted")
            },
            {
                fieldName: 'usersAnsweredCorrectly',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.noOfUsersAnsweredCorrectly")
            }, {
                fieldName: 'usersDidNotAttempt',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.noOfUsersDidNotAttempt")
            }
        ];
        var rowData = [];
        this.state.analyticsData.forEach(function (item) {
            var difficultyLevel = "";
            if(item.difficultyLevel ===  Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY){
                difficultyLevel = S.getLocaleText("quizView.quizAnalytics.easyLabel");
            }
            else if(item.difficultyLevel ===  Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM){
                difficultyLevel = S.getLocaleText("quizView.quizAnalytics.mediumLabel");
            }
            else if(item.difficultyLevel ===  Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT){
                difficultyLevel = S.getLocaleText("quizView.quizAnalytics.difficultLabel");
            }
            rowData.push({
                questionText:Skilltron.model.quiz.QuizQuestion.getQuestionAsTextForExport(item.questionText),
                difficultyLevel:difficultyLevel,
                sectionName:item.sectionName,
                deliveredToUsers:item.deliveredToUsers,
                attemptedUsers:item.attemptedUsers,
                usersAnsweredCorrectly:item.usersAnsweredCorrectly,
                usersDidNotAttempt:item.usersDidNotAttempt
            });

        },this)
        var me = this;
        this.setState({isDownloading: true});
        var reporteeData = {
            excelFields: columns,
            data: rowData,
            workSheetName: S.getLocaleText("quizView.quizAnalytics.quizReport")
        };

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(reporteeData)),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format(S.getLocaleText("quizView.quizAnalytics.quizReportByQuestion"), moment().format('YYYY-MM-DD'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },
    fetchQuizAnalyticsByQuestionDetails:function () {
        var me = this;
        var getQuizAnalyticsDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getQuizAnalyticsByQuestion/{0}".format(this.props.quizId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var quizData = JSON.parse(data);
                if(quizData.length > 0){
                    quizData.forEach(function (item) {
                        var questionObject = Heuristix.Serializer.deSerialize(item.question);
                        questionObject.curateData(); // Reg backward compatibility for Quiz question object with z_correctAnswers
                       // var quizQuestion = new Skilltron.model.quiz.QuizQuestion(questionObject, item.difficultyLevel, item.sectionName, "", item.questionNumber);
                        item.questionText = questionObject.question.itemText;
                    });
                    me.setState({
                        analyticsData:quizData,
                        loadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    })
                }
               else{
                    me.setState({
                        analyticsData:quizData,
                        loadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    })
                }


            }
        });
        getQuizAnalyticsDetails.submitRequest();
    }

});
