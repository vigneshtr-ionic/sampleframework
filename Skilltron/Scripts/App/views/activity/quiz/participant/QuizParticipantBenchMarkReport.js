Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizParticipantBenchMarkReport = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        quizId:React.PropTypes.number.isRequired,
        goToScoreReport:React.PropTypes.func
    },
    getDefaultProps: function () {
        return {
            ctrCls: "",
            goToScoreReport: Utils.emptyFn
        };
    },
    componentDidMount:function () {
        var me = this;
        Skilltron.ui.quiz.QuizDataHelper.retrieveQuizAnalyticsForParticipant(this.props.quizId, function (data) {
            me.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                quizSummary: data,
                quizSummaryObject: new Skilltron.model.quiz.QuizParticipantAnalytics(data)
            });
            var scoreChartEl = ReactDOM.findDOMNode(me.refs.scoreChartContainer);
            me.scoreChart = new Highcharts.Chart(me.getChartData(scoreChartEl,"Score", "score", data, data.totalScore));

            var accuracyChartEl = ReactDOM.findDOMNode(me.refs.accuracyChartContainer);
            me.accuracyChart = new Highcharts.Chart(me.getChartData(accuracyChartEl,"Accuracy", "accuracy", data,100));

            var attemptedChartEl = ReactDOM.findDOMNode(me.refs.attemptedChartContainer);
            me.attemptedChart = new Highcharts.Chart(me.getChartData(attemptedChartEl,"Attempted Question", "attemptedQuestions", data, data.totalQuestions));

            var unattemptedChartEl = ReactDOM.findDOMNode(me.refs.unattemptedChartContainer);
            me.unattemptedChart = new Highcharts.Chart(me.getChartData(unattemptedChartEl,"Attempted Question", "unattemptedQuestions", data, data.totalQuestions));
        });
    },

    showData: function () {
        return (
            <div className={"quiz-benchmark-report " + this.props.ctrCls}>
                <div className="report-heading text-uppercase text-center">
                    Your Overall Rank
                </div>
                <SkilltronUI.view.quiz.QuizParticipantRank ctrCls="report-item-row" participantRank={this.state.quizSummary.participantRank} totalParticipants={this.state.quizSummary.numberofParticipants} quizSummaryObject={this.state.quizSummaryObject}/>
                <div className="report-heading text-uppercase text-center">
                    Your Relative Position
                </div>
                <div className="report-item-row  text-center">
                    <SkilltronUI.view.quiz.QuizParticipantRankPosition ctrCls="col-md-8 col-md-offset-2" quizSummaryObject={this.state.quizSummaryObject}/>
                </div>
                <div className="report-heading text-uppercase text-center">
                    Breakdown of your overall Rank
                </div>
                <div className="report-item-row  text-center">
                    <div className="chart-container">
                        <div ref="scoreChartContainer" title="Score" className="chart-display">
                        </div>

                        <div ref="accuracyChartContainer" title="Accuracy" className="chart-display">

                        </div>

                        <div ref="attemptedChartContainer" title="Attempted Questions" className="chart-display">

                        </div>

                        <div ref="unattemptedChartContainer" title="Unattempted Questions" className="chart-display">

                        </div>
                    </div>
                </div>
                <div className="action-buttons-container text-center">
                    <AppButton buttonLabel="Report" buttonIconCls="icon-previous"
                               clickHandler={this.props.goToScoreReport}/>
                </div>
            </div>);
    },
    getChartData:function (element,title,key, data,totalYValue) {
      return {
          chart: {
              type: "column",
              renderTo: element,
              backgroundColor: "transparent"
          },
          title: {
              text: " "
          },
          xAxis: {
              categories: [
                  "Your",
                  "Average",
                  "Topper"
              ],
              opposite: Skilltron.app.AppHelper.isRtl()
          },
          yAxis: {
              min: 0,
              gridLineWidth: 0,
              minorGridLineWidth: 0,
              max: totalYValue + 1,
              allowDecimals: false,
              labels:{
                enabled:false,
                  useHTML: true
              },
              title: {
                  text:""
              },
              stackLabels: {
                  style: {
                      color: 'black'
                  },
                  enabled: true,
                  verticalAlign: 'top',
                  align: 'center',
                  formatter: function () {
                      return key == "accuracy" ?  this.total + " %" : this.total;
                  }
              },
              reversed: Skilltron.app.AppHelper.isRtl()
          },
          exporting: { enabled: false },
          legend: { enabled: false },
          credits: { enabled: false },
          plotOptions: {
              series: {
                  stacking: 'normal'
              }
          },
          tooltip: {
              useHTML: true
          },
          series: [{
              name: title,
              data: [{y:data[key].participantMetric, color: "#7C51A1"},{y:data[key].averageMetric, color: "#D6D9DB"},{y:data[key].topperMetric, color: "#33A457"}],

          }]
      };  
    },
    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
            S.getLocaleText("quizView.learner.benchmarkReport.fetchingMessage"), true);
    },
    showEmptyData: function () {
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar",
            S.getLocaleText("quizView.learner.benchmarkReport.emptyMessage"));
    }
});
