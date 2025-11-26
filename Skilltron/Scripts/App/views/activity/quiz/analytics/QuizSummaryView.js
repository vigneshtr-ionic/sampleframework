Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizSectionWiseAccuracy = React.createClass({
    participantScoreChart: null,

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    getInitialState: function () {
        return {
            analyticsData: []
        }
    },

    componentDidMount: function () {
        this.fetchQuizAttemptDetails();
    },
    showData: function () {
        var columns = [
            {
                key: "sectionName",
                name: S.getLocaleText("quizView.quizAnalytics.sectionName"),
                cls: "col-sm-3 col-xs-12 fixed-width quiz-section-view-detail break-long-text user-name half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "easy",
                name: S.getLocaleText("quizView.quizAnalytics.easyLabel"),
                cls: "col-sm-2 col-xs-12 fixed-width break-long-text user-name",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 ctrCls="live-session-progress"
                                                                 trailAccent="accent1"
                                                                 progressElementType="Line"
                                                                 trailColor={"#fff"}
                                                                 strokeWidth={20}
                                                                 value={data.easy}
                                                                 identifier={"section_wise_easy_summary_{0}".format(data.index)}
                        />
                    );
                }
            },
            {
                key: "medium",
                name: S.getLocaleText("quizView.quizAnalytics.mediumLabel"),
                cls: "col-sm-2 col-xs-12  fixed-width break-long-text user-name",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 ctrCls="live-session-progress"
                                                                 trailAccent="accent1"
                                                                 trailColor={"#fff"}
                                                                 progressElementType="Line"
                                                                 strokeWidth={20}
                                                                 value={data.medium}
                                                                 identifier={"section_wise_medium_summary_{0}".format(data.index)}
                        />
                    );
                }
            },
            {
                key: "difficult",
                name: S.getLocaleText("quizView.quizAnalytics.difficultLabel"),
                cls: "col-sm-2 col-xs-12 fixed-width break-long-text user-name",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 ctrCls="live-session-progress"
                                                                 trailAccent="accent1"
                                                                 progressElementType="Line"
                                                                 strokeWidth={20}
                                                                 trailColor={"#fff"}
                                                                 value={data.difficult}
                                                                 identifier={"section_wise_difficult_summary_{0}".format(data.index)}
                        />
                    );
                }
            },
            {
                key: "overallY",
                name: S.getLocaleText("quizView.quizAnalytics.overallLabel"),
                cls: "col-sm-2 col-xs-12 fixed-width break-long-text user-name",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 ctrCls="live-session-progress"
                                                                 trailAccent="accent1"
                                                                 progressElementType="Line"
                                                                 strokeWidth={20}
                                                                 trailColor={"#fff"}
                                                                 value={data.overallY}
                                                                 identifier={"section_wise_overall_summary_{0}".format(data.index)}
                        />
                    );
                }
            }
        ]
        return (
            <div className={"col-xs-8 col-xs-offset-3 quiz-section-view-detail-wrapper"}>
                <SkilltronUI.util.SearchWidget key={1}
                                               nonSelectable={true}
                                               identifierColumn="index"
                                               title={S.getLocaleText("quizView.quizAnalytics.sectionAccuracyTitle")}
                                               rowsData={this.state.analyticsData}
                                               columns={columns}
                                               hideBottomButtons={true}
                                               ctrCls="quiz-section-view-detail"
                                               editable={false}
                                               searchable={false}
                                               sortColumn= {"sectionName"}
                                               />
            </div>
        );
    },

    showDetails: function () {

    },
    showEmptyData: function () {
        return (<SkilltronUI.util.EmptyDataView ctrCls="quiz-score-report col-xs-12"
                                                iconCls="icon-flashcards"
                                                displayMsg={S.getLocaleText("quizView.scoreDistribution.emptyMessage")}/>);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("quizView.scoreDistribution.fetchingSectionMessage"),
            containerCls = " fetching-message quiz-score-report col-xs-12";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    fetchQuizAttemptDetails: function () {
        var me = this;
        var getQuizAnalyticsDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getNewQuizSectionAttemptsById/{0}".format(this.props.quizId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var quizAnalyticData = JSON.parse(data);
                me.getsectionWiseAnalytics(quizAnalyticData);
/*                var quizSummary = new Skilltron.model.quiz.QuizSectionSummary(quizAnalyticData);
                me.setState({
                    analyticsData: quizSummary.getSectionWiseSummary(),
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                })*/
            }
        });
        getQuizAnalyticsDetails.submitRequest();
    },

    getsectionWiseAnalytics: function (quizAnalyticData) {
        var sectionWiseSummary = [];
        var groupedBySection = quizAnalyticData.groupBy(function (item) {
            return item.sectionName;
        });

        groupedBySection.forEach(function (item,index) {
            var participantDetails = item.values;
            var sectionName = JSON.parse(item.key);
            var accuracy = {"easy":0, "medium":0, "difficult":0,"sectionName":sectionName, index:index};
            var rightCount = [0,0,0];
            var attemptedOverall = [0,0,0];
            participantDetails.forEach(function (data) {
                switch (data.difficultyLevel) {
                    case  Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY:
                        accuracy.easy = data.totalCount > 0 ? (data.correctCount / data.totalCount) * 100 : 0;
                        rightCount[0] = data.correctCount;
                        attemptedOverall[0] = data.totalCount;
                        break;
                    case  Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM:
                        accuracy.medium = data.totalCount > 0 ? (data.correctCount / data.totalCount) * 100 : 0;
                        rightCount[1] = data.correctCount;
                        attemptedOverall[1] = data.totalCount;
                        break;
                    case  Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT:
                        accuracy.difficult = data.totalCount > 0 ? (data.correctCount / data.totalCount) * 100 : 0;
                        rightCount[2] = data.correctCount;
                        attemptedOverall[2] = data.totalCount;
                        break;

                }
            });
            var overallAttempted = attemptedOverall[0] + attemptedOverall[1] + attemptedOverall[2];
            var overallCorrect = rightCount[0] + rightCount[1] + rightCount[2];
            accuracy["overallY"] =  overallAttempted > 0 ? (overallCorrect /overallAttempted) * 100 : 0;
            accuracy["rightCount"] = rightCount;
            accuracy["attempted"] = attemptedOverall;
            sectionWiseSummary.push(accuracy)
        },this);

        var overAllX = {sectionName:"Overall", "easy":0, "medium":0, "difficult": 0};
        var overallAttempted = [0, 0, 0];
        var overallCorrect =  [0,0,0];

        sectionWiseSummary.forEach(function (item) {
            overallAttempted[0] += item.attempted[0]
            overallAttempted[1] += item.attempted[1]
            overallAttempted[2] += item.attempted[2]

            overallCorrect[0] += item.rightCount[0]
            overallCorrect[1] += item.rightCount[1]
            overallCorrect[2] += item.rightCount[2]
        });
        var overallAttemptedY = overallAttempted[0] + overallAttempted[1] + overallAttempted[2];
        var overallCorrectY = overallCorrect[0] + overallCorrect[1] + overallCorrect[2];
        overAllX.easy = overallAttempted[0] > 0 ? (overallCorrect[0] / overallAttempted[0]) *100 : 0;
        overAllX.medium = overallAttempted[1] > 0 ? (overallCorrect[1] / overallAttempted[1]) *100 : 0;
        overAllX.difficult = overallAttempted[2] > 0 ? (overallCorrect[2] / overallAttempted[2]) *100 : 0;
        overAllX.overallY =  overallAttemptedY > 0 ? (overallCorrectY/overallAttemptedY) * 100 : 0;
        sectionWiseSummary.push(overAllX);
        this.setState({
            analyticsData: sectionWiseSummary,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        })
    }
});
