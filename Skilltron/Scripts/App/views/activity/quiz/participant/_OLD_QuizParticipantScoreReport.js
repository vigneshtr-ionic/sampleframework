Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizParticipantScoreReport = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        questions: React.PropTypes.array.isRequired,
        onReview: React.PropTypes.func,
        showReview:React.PropTypes.bool,
        onDone: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onReview: Utils.emptyFn,
            onDone: Utils.emptyFn
        };
    },

    scoreChart: null,

    componentDidMount: function () {
        var chartEl = ReactDOM.findDOMNode(this.refs.chartContainer);
        var chartData = this.analyseQuestionAnswers();

        this.scoreChart = new Highcharts.Chart({
            chart: {
                type: "bar",
                renderTo: chartEl
            },
            title: {
                text: ""
            },
            xAxis: {
                categories: [
                    S.getLocaleText("quizView.learner.scorereport.difficultyLevelCategories.easy"),
                    S.getLocaleText("quizView.learner.scorereport.difficultyLevelCategories.medium"),
                    S.getLocaleText("quizView.learner.scorereport.difficultyLevelCategories.difficult")
                ],
                opposite: Skilltron.app.AppHelper.isRtl()
            },
            yAxis: {
                min: 0,
                max: Math.maxOfArray(chartData.QuestionsInLevel),
                allowDecimals: false,
                title: {
                    text: S.getLocaleText("quizView.learner.scorereport.numberOfQuestions")
                },
                reversed: Skilltron.app.AppHelper.isRtl()
            },
            exporting: { enabled: false },
            legend: { enabled: false },
            credits: { enabled: false },
            plotOptions: {
                series: { stacking: 'normal' }
            },
            series: [{
                name: 'WrongCounts',
                data: chartData.WrongCounts,
                color: "red"
            },{
                name: 'RightCounts',
                data: chartData.RightCounts,
                color: "green"
            }]
        });
    },

    componentWillUnmount: function () {
        this.scoreChart.destroy();
    },

    render: function () {
        var summaryData = this.analyseQuestionAnswers();

        return (
            <div className={(this.props.ctrCls || "") + " quiz-score-report"}>
                <div className="report-heading text-center text-uppercase">
                    {S.getLocaleText("quizView.learner.scorereport.heading")}
                </div>
                <div className="report-item-row text-center">
                    {S.getLocaleText("quizView.learner.scorereport.youScored")}
                    <SkilltronUI.view.quiz.ScoreDisplay score={summaryData.participantScore}
                                                        totalScore={summaryData.totalScore} />
                    {S.getLocaleText("quizView.points")}
                </div>
                <div className="row report-item-row">
                    <div className="score-display-item col-sm-offset-2 col-sm-4 text-center">
                        <SkilltronUI.view.quiz.ScoreDisplay cls="correct"
                                                            score={summaryData.rightCount}
                                                            totalScore={this.props.questions.length} />
                        <div className="score-display-text">
                            {S.getLocaleText("quizView.learner.scorereport.answersRight")}
                        </div>
                    </div>
                    <div className="score-display-item col-sm-4 text-center">
                        <SkilltronUI.view.quiz.ScoreDisplay cls="incorrect"
                                                            score={this.props.questions.length - summaryData.rightCount}
                                                            totalScore={this.props.questions.length} />
                        <div className="score-display-text">
                            {S.getLocaleText("quizView.learner.scorereport.answersWrong")}
                        </div>
                    </div>
                </div>
                <div ref="chartContainer" className="score-chart-container col-md-offset-3 col-md-6"></div>
                <div className="action-buttons-container text-center">
                    {this.props.showReview ? <AppButton buttonLabel="quizView.learner.scorereport.reviewButton" clickHandler={this.props.onReview}/> :""}
                    <AppButton buttonLabel="common.doneButton" buttonIconCls="icon-okay" clickHandler={this.props.onDone}/>
                </div>
            </div>);
    },

    analyseQuestionAnswers: function () {
        var breakdown = {
            rightCount: 0,
            score: 0,
            RightCounts: [0, 0, 0],
            WrongCounts: [0, 0, 0],
            QuestionsInLevel: [0, 0 , 0]
        };

        this.props.questions.forEach(function (questionAnswer, i) {
            var level = questionAnswer.getDifficultyLevel(), levelIndex = level - 1;
            breakdown.QuestionsInLevel[levelIndex]++;
            if (questionAnswer.isRight()) {
                breakdown.RightCounts[levelIndex]++;
                breakdown.rightCount++;
            } else {
                breakdown.WrongCounts[levelIndex]++;
            }
        });
        breakdown.participantScore = (breakdown.RightCounts[0] * 1) + (breakdown.RightCounts[1] * 2) + (breakdown.RightCounts[2] * 3);
        breakdown.totalScore = ((breakdown.RightCounts[0] + breakdown.WrongCounts[0]) * 1) +
            ((breakdown.RightCounts[1] + breakdown.WrongCounts[1]) * 2) +
            ((breakdown.RightCounts[2] + breakdown.WrongCounts[2]) * 3);

        return breakdown;
    }
});