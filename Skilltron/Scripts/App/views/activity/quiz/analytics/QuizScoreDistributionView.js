Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizScoreDistributionView = React.createClass({
    participantScoreChart: null,

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    getInitialState: function () {
        return {
            viewState: 1,
            quizParticipantMetrics: null,
            notAttemptedCount:0,
            totalParticipantCount:this.props.totalParticipantCount || 0
        }
    },

    componentDidMount: function () {
        Skilltron.app.LiveSessionsHelper.bind("corpFlow:liveClassActivitySubmitted", this.fetchQuizAnalyticsDetails);
        this.fetchQuizAnalyticsDetails();
    },

    componentWillReceiveProps: function (nextProps) {
        if(this.props.totalParticipantCount !== nextProps.totalParticipantCount){
            this.setState({
                totalParticipantCount: nextProps.totalParticipantCount
            },()=>{
                if(this.state.quizParticipantMetrics){
                    this.participantScoreChart = this.initializeParticipantScoreChart();
                }                
            });
        }
    },

    componentWillUnmount: function () {
        Skilltron.app.LiveSessionsHelper.unbind("corpFlow:liveClassActivitySubmitted", this.fetchQuizAnalyticsDetails);
        if (this.participantScoreChart != null) {
            this.participantScoreChart.destroy();
        }
    },

    showData: function () {
        return (
            <div className={"quiz-score-report {0}".format(this.props.ctrCls)}>
                <div className="panel-title with-more-btn text-center">
                  <div>{S.getLocaleText("quizView.scoreDistribution.distributionOfScoreTitle")}</div>
                  <AppButton buttonLabel="common.showMore" buttonCls="analytics-more-button"
                             buttonIconCls="icon-more"
                             clickHandler={this.props.onMoreClick}/>
                </div>
                <div ref="quizParticipantScoreChart" className="participant-score-chart"/>
            </div>);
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

    fetchQuizAnalyticsDetails: function () {
        if(Skilltron.app.AppHelper.learnerInsideLiveClass() && !this.props.quizId){ // this is done for live class use case when the skillmaster navigated to the user-attributes detail screen and launching the quiz.
            return;
        }
        var me = this;
        var getQuizAnalyticsDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getScoreAnalyticsById?quizId={0}".format(this.props.quizId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var resp = JSON.parse(data);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    quizParticipantMetrics: resp
                },function () {
                    me.participantScoreChart = me.initializeParticipantScoreChart();
                });
            }
            });
        getQuizAnalyticsDetails.submitRequest();
    },

    initializeParticipantScoreChart: function () {
        var chartEl = ReactDOM.findDOMNode(this.refs.quizParticipantScoreChart);
        var scoreRanges = [
            0, //S.getLocaleText("common.zero")
            0, //"< 25%"
            0, //"25%-50%"
            0, //"50%-75%"
            0, //"75%-99%"
            0, //"100%",
            0  //S.getLocaleText("common.notAttempted")
        ];
        scoreRanges[0] = this.state.quizParticipantMetrics.range1 === 0  && this.state.totalParticipantCount > 0? null : this.state.quizParticipantMetrics.range1;
        scoreRanges[1] = this.state.quizParticipantMetrics.range2 === 0  && this.state.totalParticipantCount > 0? null : this.state.quizParticipantMetrics.range2;
        scoreRanges[2] = this.state.quizParticipantMetrics.range3 === 0  && this.state.totalParticipantCount > 0? null : this.state.quizParticipantMetrics.range3;
        scoreRanges[3] = this.state.quizParticipantMetrics.range4 === 0  && this.state.totalParticipantCount > 0? null : this.state.quizParticipantMetrics.range4;
        scoreRanges[4] = this.state.quizParticipantMetrics.range5 === 0  && this.state.totalParticipantCount > 0? null : this.state.quizParticipantMetrics.range5;
        scoreRanges[5] = this.state.quizParticipantMetrics.range6 === 0  && this.state.totalParticipantCount > 0? null : this.state.quizParticipantMetrics.range6;
        scoreRanges[6] = this.state.quizParticipantMetrics.notAttempted === 0 && this.state.totalParticipantCount > 0? null : this.state.quizParticipantMetrics.notAttempted;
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
                labels: {
                    distance: 8
                },
                lineColor: "#ccd6eb",
                tickColor: "#ccd6eb",
                tickWidth: 1,
                reversed: Skilltron.app.AppHelper.isRtl()
            },
            yAxis: {
                title: {
                    text: S.getLocaleText("quizView.scoreDistribution.chartTitle")
                },
                allowDecimals: false,
                opposite: Skilltron.app.AppHelper.isRtl()
            },
            legend: {
                enabled: false,
                useHTML: true
            },
            tooltip: {
                enabled: true,
                useHTML: true
            },
            exporting: {enabled: false},
            credits: {enabled: false},
            plotOptions: {
                series: {
                    states: {
                        inactive: { opacity: 1 }
                    }
                }
            },
            series: [{
                minPointLength: this.state.totalParticipantCount > 0 ? null : 0,                
                name: S.getLocaleText("quizView.scoreDistribution.chartSeriesText"),
                data: [
                    {name: "&lt;= 0%", y: scoreRanges[0]}, //Used &lt; ('<' symbol) as suggested in HighCharts Forums (https://forum.highcharts.com/viewtopic.php?f=9&t=10121).
                    {name: "1%-25%", y: scoreRanges[1]},
                    {name: "26%-50%", y: scoreRanges[2]},
                    {name: "51%-75%", y: scoreRanges[3]},
                    {name: "76%-99%", y: scoreRanges[4]},
                    {name: "100%", y: scoreRanges[5]},
                    {name: S.getLocaleText("common.notAttempted"), y: scoreRanges[6]},
                ]
            }]
        });
    }
});
