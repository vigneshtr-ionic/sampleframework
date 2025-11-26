Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.survey");

SkilltronUI.view.survey.SurveyAnalyticsChart = React.createClass({
    ratingChart: null,
    propTypes: {
        groupedData: React.PropTypes.array,
        questionType: React.PropTypes.string,
        chartType: React.PropTypes.string,
        differentiateColors: React.PropTypes.bool,
        isAggregatedResponseAvailable: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            chartType: "bar",
            differentiateColors: true,
            isAggregatedResponseAvailable: false
        }
    },

    componentDidMount: function () {
        this.ratingChart = this.initChart();
    },

    render: function () {
        return <div className={"individual-rating " + this.props.questionType} ref="starRating"/>;
    },

    initChart: function () {
        var chartPointData = [];
        if (this.props.questionType === "rating") {
            chartPointData = this.getStartRatingPoints();
        }
        else if (this.props.questionType === "agree_multiple_choice"
            || this.props.questionType === "satisfied_multiple_choice" || this.props.questionType === "yes_no" || this.props.questionType === "quality_multiple_choice") {
            chartPointData = this.getChoiceRatingPoints();
        }

        // Build the chart
        var chartEl = ReactDOM.findDOMNode(this.refs.starRating);
        return new Highcharts.Chart({
            chart: {
                type: this.props.chartType,
                renderTo: chartEl,
                backgroundColor: '#FFF',
                style: {
                    fontFamily: 'inherit'
                }
            },
            exporting: {enabled: false},
            credits: {enabled: false},
            tooltip: {enabled: false},
            title: {
                text: ''
            },
            yAxis: {
                labels: {
                    enabled: false
                },
                minPadding: 0,
                maxPadding: 0.05,
                min: 0,
                minRange : 0.1,
                visible: false,
                opposite: Skilltron.app.AppHelper.isRtl()
            },
            xAxis: {
                type: 'category',
                labels: {
                    useHTML: true
                },
                lineColor: "#ccd6eb",
                tickColor: "#ccd6eb",
                reversed: Skilltron.app.AppHelper.isRtl()
            },
            legend: {
                rtl: Skilltron.app.AppHelper.isRtl(),
                enabled: false,
                useHTML: true
            },
            plotOptions: {
                series: {
                    borderWidth: 0,
                    dataLabels: {
                        enabled: true,
                        style: {
                            textShadow: false
                        },
                        useHTML: true,
                        /*formatter: function () {
                            return '<span style="color:' + this.point.color + '">' + this.point.y + '</span>';
                        }*/
                    }
                }
            },
            series: [{
                colorByPoint: true,
                data: chartPointData
            }]
        });
    },

    getStartRatingPoints: function () {
        var chartPointData = [];
        this.props.groupedData.forEach(function (group) {
            var chartPoint = {};
            chartPoint.name = "{0} Star".format(group.key);
            chartPoint.y = this.props.isAggregatedResponseAvailable ? group.values : group.values.length;
            if (this.props.differentiateColors) {
                if (this.props.groupedData.length > 5) {
                    if (parseInt(group.key) >= 1 && parseInt(group.key) <= 4) {
                        chartPoint.color = "#c92434";
                    }
                    else if (parseInt(group.key) >= 5 && parseInt(group.key) <= 6) {
                        chartPoint.color = "#ff900f";
                    }
                    else if (parseInt(group.key) >= 7 && parseInt(group.key) <= 10) {
                        chartPoint.color = "#00b37d";
                    }
                }
                else {
                    if (parseInt(group.key) >= 1 && parseInt(group.key) <= 2) {
                        chartPoint.color = "#c92434";
                    }
                    else if (parseInt(group.key) > 2 && parseInt(group.key) < 4) {
                        chartPoint.color = "#ff900f";
                    }
                    else if (parseInt(group.key) >= 4 && parseInt(group.key) <= 5) {
                        chartPoint.color = "#00b37d";
                    }
                }
            } else {
                chartPoint.color = "#2f96ea";
            }
            chartPointData.push(chartPoint);
        }, this);
        return chartPointData;
    },

    getChoiceRatingPoints: function () {
        var chartPointData = [];
        this.props.groupedData.forEach(function (group) {
            var chartPoint = {};
            chartPoint.y = this.props.isAggregatedResponseAvailable ? group.values : group.values.length;
            var key = JSON.parse(group.key);
            chartPoint.name = key;
            if (this.props.questionType === "agree_multiple_choice") {
                if (key === S.getLocaleText("moduleSurvey.surveyQuestion.options.agreeType.disagree") || key === S.getLocaleText("moduleSurvey.surveyQuestion.options.agreeType.stronglyDisagree")) {
                    chartPoint.color = "#c92434";
                } else if (key === S.getLocaleText("moduleSurvey.surveyQuestion.options.agreeType.stronglyAgree") || key === S.getLocaleText("moduleSurvey.surveyQuestion.options.agreeType.agree")) {
                    chartPoint.color = "#00b37d";
                }
            }
            else if (this.props.questionType === "satisfied_multiple_choice") {
                if ((key === S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.dissatisfied")) || (key === S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.veryDissatisfied"))) {
                    chartPoint.color = "#c92434";
                } else if (key === S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.satisfied") || key === S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.verySatisfied")) {
                    chartPoint.color = "#00b37d";
                }
                else if (key === S.getLocaleText("moduleSurvey.surveyQuestion.options.satisfiedType.neutral")) {
                    chartPoint.color = "#ff900f";
                }
            }
            else if (this.props.questionType === "quality_multiple_choice") {
                if (key === S.getLocaleText("moduleSurvey.surveyQuestion.options.qualityType.poor") || key === "Average") {
                    chartPoint.color = "#c92434";
                }
                else if (key && (key === S.getLocaleText("moduleSurvey.surveyQuestion.options.qualityType.good") || key.toLowerCase() === "very good")) {
                    chartPoint.color = "#ff900f";
                }
                else if (key === S.getLocaleText("moduleSurvey.surveyQuestion.options.qualityType.excellent")) {
                    chartPoint.color = "#00b37d";
                }
            }
            else if (this.props.questionType === "yes_no") {
                var isNoKeyType = this.props.isAggregatedResponseAvailable ? key === "no" : !key;
                if (isNoKeyType) {
                    chartPoint.color = "#c92434";
                    chartPoint.name = "No";
                } else {
                    chartPoint.color = "#00b37d";
                    chartPoint.name = "Yes";
                }
            }
            chartPointData.push(chartPoint);
        }, this);
        return chartPointData;
    }
});