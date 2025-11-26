Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.AdaptiveJourneySkillScoreView = React.createClass({

    skillScoreChart: null,

    propTypes:{
        ctrCls:React.PropTypes.string,
        positionStyle: React.PropTypes.object
    },
    getDefaultProps:function () {
        return {
            skillUserScores: [],
            ctrCls: "",
            positionStyle: {},
            showFullScreenButton: false,
            isFullScreen: false,
            onFullScreenToggle: Utils.emptyFn
        };
    },
    getInitialState: function () {
        return {

        };
    },
    componentDidMount: function () {
        var chartEl = ReactDOM.findDOMNode(this.refs.journeySkillScoreChart);
        var skillUserScores = this.props.skillUserScores;

        var scoreRanges = [
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
        ];

        scoreRanges.forEach(function (range,i) {
            var min =  i*10;
            var max = (i+1)*10;
            var rangeArr = skillUserScores.filter(function (score) {
                return score >= min && score < max;
            });
            scoreRanges[i] = rangeArr.length
        });


        var chartColors = {
            orange:{
                linearGradient: { x1: 0, y1: 0, x2: 0, y2: 1 },
                stops:  [
                    [0, '#ff900f'],
                    [1, '#f5bb79']
                ]
            },
            green:{
                linearGradient: { x1: 0, y1: 0, x2: 0, y2: 1 },
                stops:  [
                    [0, '#00b37d'],
                    [1, '#90fcdb']
                ]
            },
            red:{
                linearGradient: { x1: 0, y1: 0, x2: 0, y2: 1 },
                stops:  [
                    [0, '#c92434'],
                    [1, '#f37481']
                ]
            }
        }

        this.skillScoreChart = new Highcharts.chart({

            chart: {
                type: 'column',
                renderTo: chartEl,
                backgroundColor: null,
                style: {
                    fontFamily: 'inherit',
                },
                marginTop: 20
            },
            title: {
                text: skillUserScores.length == 1 ?  S.getLocaleText("skillDetailedView.journey.plan.totalLearner"):S.getLocaleText("skillDetailedView.journey.plan.totalLearners").format(skillUserScores.length),
                style: {
                    fontFamily: 'inherit',
                    fontSize : "14px",
                    fontWeight: 'bold',
                    color: "#000",
                    transform: "translateY(-10px)"
                }
            },
            xAxis: {
                title: {
                    text: S.getLocaleText("skillDetailedView.journey.plan.skillscore"),
                    align: "high",
                    style: {
                        fontFamily: 'inherit',
                        fontSize : "12px",
                        fontWeight: 'bold',
                        color: "#000"
                    }
                },
                labels: {
                    style: {
                        fontSize : "11px"
                    },
                    distance: 8
                },
                type: "category",
                tickLength: 0,
                opposite: Skilltron.app.AppHelper.isRtl(),
                categories:  ['0-10', '10-20', '20-30', '30-40', '40-50', '50-60', '60-70', '70-80', '80-90', '90-100'],
                lineColor: "#ccd6eb",
                tickColor: "#ccd6eb"
            },
            yAxis: {
                title: {
                    text: S.getLocaleText("skillDetailedView.journey.plan.userCount"),
                    align: "high",
                    style: {
                        fontFamily: 'inherit',
                        fontSize : "12px",
                        fontWeight: 'bold',
                        color: "#000"
                    }
                },
                stackLabels: {
                    style: {
                        fontFamily: 'inherit',
                        fontSize : "12px",
                        fontWeight: 'bold',
                        color: "#000"
                    },
                    formatter: function(){
                        var val = this.total;
                        if (val > 0) {
                            return val;
                        }
                        return '';
                    },
                    enabled: true,
                    verticalAlign: 'top'
                },
                labels: {
                    style: {
                        fontSize : "11px"
                    }
                },
                tickLength: 0,
                allowDecimals: false
            },
            legend: {
                enabled: false
            },
            tooltip: {
                enabled: false
            },
            plotOptions: {
                column: {
                    borderWidth: 0,
                    borderRadius: 0,
                    animation: false,
                    stacking: 'normal'
                },
                animation: false,
                enableMouseTracking: false,
            },
            exporting: {enabled: false},
            credits: {enabled: false},

            series: [{
                name: "users count",
                data: [
                    {  y: scoreRanges[0], color: chartColors.red },
                    {  y: scoreRanges[1], color: chartColors.red },
                    { y: scoreRanges[2], color: chartColors.red },
                    {  y: scoreRanges[3], color: chartColors.red },
                    {  y: scoreRanges[4], color: chartColors.orange },
                    { y: scoreRanges[5], color: chartColors.orange },
                    { y: scoreRanges[6], color: chartColors.green },
                    { y: scoreRanges[7], color: chartColors.green },
                    {  y: scoreRanges[8], color: chartColors.green },
                    {  y: scoreRanges[9], color: chartColors.green },
                ]
            }]
        });


    },

    componentWillUnmount: function () {
        if (this.skillScoreChart) {
            this.skillScoreChart.destroy();
        }
    },

    render:function () {
        return (
            <div className={"skill-score-chart-container {0}".format(this.props.ctrCls)} style={this.props.positionStyle}>
                <AppButton
                    buttonCls={"toggle-fullscreen-btn"}
                    buttonIconCls={this.props.isFullScreen ? "icon-exit-fullscreen-transparent" : "icon-fullscreen-transparent"}
                    clickHandler={this.props.onFullScreenToggle.bind(null,this.props.skillUserScores)}/>
                <div ref="journeySkillScoreChart" className="skill-score-chart"></div>
            </div>);
    }

});
