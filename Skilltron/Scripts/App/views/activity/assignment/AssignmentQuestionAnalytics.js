Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");
SkilltronUI.view.assignment.AssignmentQuestionAnalytics = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        assignmentData: React.PropTypes.object.isRequired,
        assignmentId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            assignmentAnalytics: [],
            currentQuestion: null
        };
    },

    componentDidMount: function () {
        this.fetchAssignmentAnalyticsDetails();
    },

    showEmptyData: function () {
        return (<SkilltronUI.util.EmptyDataView ctrCls="quiz-score-report col-xs-12"
                                                displayMsg={S.getLocaleText("assignmentView.analytics.emptyMsg")}/>);
    },

    showData: function () {
        var questionData = this.state.assignmentAnalytics.map(function (item,index) {
            var rubricsData = [];
            if(item.groupedValues.length > 1 || item.groupedValues[0].values[0].rubric_id) {
                rubricsData = item.groupedValues.map(function (obj) {
                    var learnerCount = this.getAverageScorelearnerCount(obj);
                    var startCountText = learnerCount.start === 1 ? S.getLocaleText("assignmentView.analytics.countTextSingular") : S.getLocaleText("assignmentView.analytics.countText");
                    var endCountText = learnerCount.end === 1 ? S.getLocaleText("assignmentView.analytics.countTextSingular") : S.getLocaleText("assignmentView.analytics.countText");

                    return <div className={"rubric-data"}>
                        <div className={"rubric-def"}>
                            {obj.definition}
                        </div>
                        <div className={"rubric-target-score"}>
                            {obj.rubric_target_score}
                        </div>
                        <div className={"rubric-weightage"}>
                            {obj.weightage}
                        </div>
                        <div className={"rubric-avg"}>
                            {obj.averageScore}
                        </div>
                        <div className={"rubric-score-distribution"}>
                            <SkilltronUI.util.ScoreMeter key={new Date().valueOf()}
                                                         value={obj.averageScore}
                                                         max={obj.rubric_target_score}
                                                         showValueText={false}
                                                         showStartAndEnd={true}
                                                         startText={startCountText.format(learnerCount.start)}
                                                         endText={endCountText.format(learnerCount.end)}/>
                        </div>
                    </div>
                },this)
            }
            return  <div className={"question-data "}  key={item.key}>
                        <div className={"question-details {0}".format(rubricsData.length > 0 ? "clickable" : "non-clickable")} onClick={this.setCurrentQuestion.bind(null,item.key)}>
                            <div className={"question-text"}>
                                {"{0}.".format(index+1)} {item.definition}
                            </div>
                            <div className={"question-score {0}".format(rubricsData.length === 0 ? "jump-right" : "")}>
                                {S.getLocaleText("assignmentView.analytics.averageScore").format(item.averageScore)}
                            </div>
                            {rubricsData.length > 0 ?<div className={"rubric-count"}>
                                {S.getLocaleText("assignmentView.analytics.rubricsParameter").format(rubricsData.length)}
                            </div> : "" }
                            {rubricsData.length > 0 ? <div className={"arrow-ctr"}>
                                <AppIcon iconCls="icon-right-chevron" ctrCls={"{0}".format(this.state.currentQuestion === item.key ? "up-arrow" : "down-arrow")} />
                            </div> : ""}
                        </div>
                            {rubricsData.length > 0 ?<div className={"rubrics-details {0}".format(this.state.currentQuestion === item.key ? "open-view" : "close-view")} >
                                <div className={"rubric-data rubrics-header"}>
                                    <div className={"rubric-def"}>
                                    </div>
                                    <div className={"rubric-target-score"}>
                                        {S.getLocaleText("assignmentView.analytics.score")}
                                    </div>
                                    <div className={"rubric-weightage"}>
                                        {S.getLocaleText("assignmentView.analytics.weightage")}
                                    </div>
                                    <div className={"rubric-avg"}>
                                        {S.getLocaleText("assignmentView.analytics.avgScore")}
                                    </div>
                                    <div className={"rubric-score-distribution"}>
                                        {S.getLocaleText("assignmentView.analytics.scoreDistribution")}
                                    </div>
                                </div>
                                {rubricsData}
                        </div> : ""}
                    </div>
        },this);
      return <div className={"assignment-question-analytics"}>
              <div  className={"export-btn"}>
                  <AppButton
                      buttonLabel={
                          this.state.isDownloading
                              ? "common.exporting"
                              : "common.exportToExcel"
                      }
                      disabled={this.state.isDownloading}
                      clickHandler={this.exportQuestionAnalytics}
                      buttonIconCls="icon-download"
                  />
              </div>
              <Scrollbars className={"rubric-element-scroll-bar"}>
                    <div className={"assignment-question-content"}>
                        {questionData}
                    </div>
              </Scrollbars>
             </div>
    },

    setCurrentQuestion: function (key) {
        if(key === this.state.currentQuestion) {
            key = null;
        }
        this.setState({
            currentQuestion: key
        })
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("assignmentView.analytics.fetchingQuestionAnalytics"),
            containerCls = " fetching-message {0}".format(this.props.ctrCls);
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    fetchAssignmentAnalyticsDetails: function () {
        var me = this;
        var getAnalyticsForUser = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAssignmentQuestionAnalytics?assignmentId={0}".format(me.props.assignmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var resp = JSON.parse(data);
                var groupedQuestionAnalytics =  resp.groupBy(function(item) {
                    return item.question_id
                })
                groupedQuestionAnalytics = me.getQuestionAverageScore(groupedQuestionAnalytics,'question_user_score','question');
                groupedQuestionAnalytics.forEach(function(item){
                    item.groupedValues = item.values.groupBy(function(data) {
                        return data.rubric_id
                    });
                    item.groupedValues =  me.getRubricAverageScore(item.groupedValues);
                })
                if(groupedQuestionAnalytics.length > 0) {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        assignmentAnalytics: groupedQuestionAnalytics
                    })
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    })
                }
            }
        });
        getAnalyticsForUser.submitRequest();
    },

    getQuestionAverageScore: function (groupedQuestionAnalytics) {
        groupedQuestionAnalytics.forEach(function (item) {
            var groupedScore = item.values.groupBy(function (data) {
                return data.user_id
            });
            var averageScore  =  0,scoreValues=[];
            groupedScore.forEach(function (obj) {
                scoreValues=(scoreValues.concat(obj.values))
            });
            scoreValues.forEach(function(item)
            {
                averageScore = averageScore + item.question_user_score
            });
            item.averageScore = (averageScore/scoreValues.length).toFixed(2);
            item.definition = item.values[0].question;
        });
        return groupedQuestionAnalytics;
    },

    getRubricAverageScore: function (groupedQuestionAnalytics) {
        groupedQuestionAnalytics.forEach(function (item) {
            var groupedScore = item.values.groupBy(function (data) {
                return data.user_id
            });
            var averageScore  =  0;
            groupedScore.forEach(function (obj) {
                averageScore = averageScore + obj.values[0].rubric_user_score
            });
            item.averageScore = (averageScore/groupedScore.length).toFixed(2);
            item.definition = item.values[0].rubric_element;
            item.rubric_target_score = item.values[0].rubric_target_score;
            item.weightage = item.values[0].rubric_weightage;
        });
        return groupedQuestionAnalytics;
    },

    getAverageScorelearnerCount: function (obj) {
        var averageScore = obj.averageScore;
        var startCount = 0;
        var endCount = 0;
        var groupedRubricDetails =  obj.values.groupBy(function (item) {
            return item.user_id;
        });
        groupedRubricDetails.forEach(function (item) {
           var userScore =  0;
            item.values.forEach(function (data) {
                userScore = userScore + data.rubric_user_score;
            });
            avgUserScore = userScore/item.values.length;
            if(avgUserScore < averageScore) {
                startCount++;
            } else {
                endCount++;
            }
        });
        return {
            start: startCount,
            end: endCount
        }
    },

    exportQuestionAnalytics: function () {
        this.setState({isDownloading: true});
        var me = this;
        var exportRequest = {
            excelFields: this.getColumnsForExport(),
            data: this.formatExportData(),
            workSheetName: "Assignment-Question-Analytics"
        }
        var exportQuestionAnalytics = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            suppressEvents: true,
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("Assignment-Question-Analytics", moment(new Date()).format("MM-DD-YYYY HH:MM"));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(
                    fileData,
                    fileName,
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                );
                me.setState({isDownloading: false});
            }
        });
        exportQuestionAnalytics.submitRequest({responseType: "arraybuffer"});
    },

    getColumnsForExport: function () {
            return  [
                {
                    fieldName: "question",
                    fieldDisplayName: S.getLocaleText("assignmentView.analytics.question")
                },
                {
                    fieldName: "questionAvgScore",
                    fieldDisplayName: S.getLocaleText("assignmentView.analytics.queestionAverageScore")
                },
                {
                    fieldName: "rubricElement",
                    fieldDisplayName: S.getLocaleText("assignmentView.analytics.rubricDefinition")
                },
                {
                    fieldName: "targetScore",
                    fieldDisplayName: S.getLocaleText("assignmentView.analytics.totalScore")
                },
                {
                    fieldName: "weightage",
                    fieldDisplayName: S.getLocaleText("assignmentView.analytics.weightage")
                },
                {
                    fieldName: "rubricAvgScore",
                    fieldDisplayName: S.getLocaleText("assignmentView.analytics.avgScoreText")
                },
                {
                    fieldName: "learnersAbove",
                    fieldDisplayName: S.getLocaleText("assignmentView.analytics.learnersAbove")
                },
                {
                    fieldName: "learnersBelow",
                    fieldDisplayName: S.getLocaleText("assignmentView.analytics.learnersBelow")
                }
            ];
    },

    formatExportData: function () {
        var exportData = [];
         this.state.assignmentAnalytics.forEach(function (item,index) {
             var obj = {
                question : item.definition,
                questionAvgScore :  item.averageScore
             }
            if(item.groupedValues.length > 1 || item.groupedValues[0].values[0].rubric_id) {
                item.groupedValues.forEach(function (data) {
                    var rubricObj = JSON.parse(JSON.stringify(obj));
                    var learnerCount = this.getAverageScorelearnerCount(data);
                    rubricObj.rubricElement = data.definition;
                    rubricObj.weightage = data.weightage;
                    rubricObj.targetScore = data.rubric_target_score;
                    rubricObj.rubricAvgScore = data.averageScore;
                    rubricObj.learnersAbove = learnerCount.start;
                    rubricObj.learnersBelow = learnerCount.end;
                    exportData.push(rubricObj);
                },this);
            } else {
                exportData.push(obj);
            }
        },this);
         return exportData;
    },

});
