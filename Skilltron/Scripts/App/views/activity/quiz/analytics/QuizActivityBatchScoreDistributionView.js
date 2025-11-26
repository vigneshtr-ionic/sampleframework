Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizActivityBatchScoreDistributionView = React.createClass({
    propTypes:{
        quizScoreSummaryObject: React.PropTypes.any,
        ctrCls:React.PropTypes.string
    },
    getDefaultProps:function () {
        return {
            ctrCls: ""
        };
    },
    getInitialState: function () {
        return {
            quizParticipantMetrics: null,
            totalQuestionCount: 0,
            maximumScore: 0,
            moduleAudiences: null,
            notAttemptedParticipants: 0
        };
    },
    componentDidMount: function () {
        var chartEl = ReactDOM.findDOMNode(this.refs.quizParticipantScoreChart);
        var quizParticipantMetrics =  this.props.quizScoreSummaryObject.getQuizParticipantMetrics();
        var scoreRanges = [
            0, //"Zero"
            0, //"< 25%"
            0, //"25%-50%"
            0, //"50%-75%"
            0, //"75%-99%"
            0, //"100%",
            0  //"Not Attempted"
        ];
        quizParticipantMetrics.forEach(function (quizParticipant) {
            var scorePercentage = Math.floor(100 * quizParticipant.score /  this.props.quizScoreSummaryObject.getMaximumScore());
            if (scorePercentage <= 0) {
                scoreRanges[0]++;
            } else if (scorePercentage <= 25) {
                scoreRanges[1]++;
            } else if (scorePercentage <= 50) {
                scoreRanges[2]++;
            } else if (scorePercentage <= 75) {
                scoreRanges[3]++;
            } else if (scorePercentage <= 99) {
                scoreRanges[4]++;
            } else {
                scoreRanges[5]++;
            }
        }, this);

        this.props.quizScoreSummaryObject.getModuleAudiences().forEach(function (moduleAudience) {
            var participatedUser = quizParticipantMetrics.find(function (participantScoreDetail) {
                return participantScoreDetail.userId == moduleAudience.userId;
            });
            if (participatedUser == undefined) {
                scoreRanges[6]++;
            }
        }, this);

        var me = this;

        return new Highcharts.Chart({
            chart: {
                type: 'column',
                renderTo: chartEl,
                backgroundColor: null,
                style: {
                    fontFamily: 'inherit'
                }
            },
            title: {
                text: ''
            },
            xAxis: {
                type: 'category',
                opposite: Skilltron.app.AppHelper.isRtl()
            },
            yAxis: {
                title: {
                    text: S.getLocaleText("quizView.scoreDistribution.chartTitle")
                },
                allowDecimals: false,
                reversed: Skilltron.app.AppHelper.isRtl()
            },
            legend: {
                enabled: false
            },
            tooltip: {
                enabled: true,
                useHTML: true
            },
            exporting: {enabled: false},
            credits: {enabled: false},
            series: [{
                name: S.getLocaleText("quizView.scoreDistribution.chartSeriesText"),
                data: [
                    { name: "<= 0%", y: scoreRanges[0] },
                    { name: "1%-< 25%", y: scoreRanges[1] },
                    { name: "26%-50%", y: scoreRanges[2] },
                    { name: "51%-75%", y: scoreRanges[3] },
                    { name: "76%-99%", y: scoreRanges[4] },
                    { name: "100%", y: scoreRanges[5] },
                    { name: S.getLocaleText("common.notAttempted"), y: scoreRanges[6] },
                ]
            }]
        });
    },
    render:function () {
        var scoreReportDetailedView = "", notAttemptedParticipantsDisplay = "";
        return (
            <div className={"quiz-score-report {0}".format(this.props.ctrCls)}>
                <div className="panel-title text-center">{S.getLocaleText("quizView.scoreDistribution.distributionOfScoreTitle")}</div>
                <div ref="quizParticipantScoreChart" className="participant-score-chart"></div>

            </div>);
    }

});
