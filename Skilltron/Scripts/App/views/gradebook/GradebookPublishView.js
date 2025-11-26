Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");

SkilltronUI.view.gradebook.GradebookPublishView = React.createClass({

    ratingChart: null,

    propTypes: {
        gradebook: React.PropTypes.object,
        batchCollection: React.PropTypes.array,
        studentScoreCollection: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            viewState: 1 // 1 = fill score and 2 = view grade
        };
    },

    getInitialState: function () {
        return {
            isPublishOverlayShown: false
        };
    },

    componentDidMount: function () {
        this.ratingChart = this.getCharts();

    },

    componentWillUnmount: function () {
        if (this.ratingChart) {
            this.ratingChart.destroy();
        }
    },

    render: function () {
        return (
            <div className=" fill-score-view gradebook-publish-view">
                <div className="batch-scores-summary-chart-ctr">
                    <div ref="activityAnalyticschartContainer" className="step-content-view batch-summary-chart"/>
                    {this.renderConfirmationOverlay()}
                </div>
                <div className="button-ctr">
                    <AppButton buttonLabel={"gradebookView.publishLabel"}
                               clickHandler={this.displayPublishConfirmation}
                               buttonCls="save-gradebook action"
                               buttonIconCls="icon-save"/>
                </div>
            </div>
        );
    },
    getCharts: function () {
        var chartEl = ReactDOM.findDOMNode(this.refs.activityAnalyticschartContainer);
        var batchRow = this.props.studentScoreCollection.map(function (batch) {
            return "<span class='batch-name'>{0}</span><br>({1} {2})".format(batch.batchName, batch.scores.length, S.getLocaleText("common.students"));
        });
        var minMax = [];
        var average = [];
        this.props.studentScoreCollection.forEach(function (batch, i) {
            var min = Math.min.apply(Math, batch.scores);
            var max = Math.max.apply(Math, batch.scores);
            if (min === 0 && max === 0) {
                minMax.push([null, null]);
            } else {
                minMax.push([min, max]);
                average.push([i, Math.round(((min + max) / 2) * 100) / 100]);
            }
        });


        var chartHeight = batchRow.length * 70;
        if (chartHeight < 500) {
            chartHeight = null;
        }
        // chart.setSize(0,chartHeight);
        var chart = new Highcharts.chart({
            chart: {
                renderTo: chartEl,
                type: 'columnrange',
                inverted: true,
                backgroundColor: null,
                height: chartHeight,
                style: {
                    fontFamily: 'inherit'
                }
            },
            title: {
                text: ''
            },
            xAxis: {
                categories: [].concat(batchRow),
                className: 'batch-row',
                opposite: Skilltron.app.AppHelper.isRtl(),
                align: 'right',
                labels: {
                    style: {
                        fontWeight: "900",
                        textAlign: 'right'
                    },
                    useHTML: true
                }
            },
            yAxis: {
                title: {
                    text: S.getLocaleText("gradebookView.scorePercentageLabel")
                },
                gridLineWidth: 0,
                visible: false
            },
            legend: {
                enabled: false
            },
            exporting: {enabled: false},
            credits: {enabled: false},
            tooltip: {
                enabled: false,
                useHTML: true,
                valueSuffix: '%'
            },
            plotOptions: {
                columnrange: {
                    dataLabels: {
                        enabled: true,
                        formatter: function () {
                            return "{0} %".format(Math.round(this.y * 100) / 100);
                        }
                    },
                    pointWidth: 20
                    // groupPadding:1
                }
            },
            series:
                [{
                    name: S.getLocaleText("gradebookView.dataLabel"),
                    enableMouseTracking: false,
                    data: [].concat(minMax)
                }, {
                    marker: {
                        states: {
                            hover: {
                                enabled: false
                            }
                        },
                        height: 2,
                        width: 50,
                        symbol: "url(data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAQAAAAnOwc2AAAAEUlEQVR42mNkqGfAAIxDWRAAOIQFAap6xDkAAAAASUVORK5CYII=)",
                    },

                    dataLabels: {
                        enabled: true,
                        y: -25,
                        format: '{y} %'
                    },
                    tooltip: {
                        enabled: false
                    },
                    name: S.getLocaleText("gradebookView.meanLabel"),
                    type: "scatter",
                    data: [].concat(average)
                }
                ]
        });

        return chart;
    },

    renderConfirmationOverlay: function () {
        var toRender = "";
        if (this.state.isPublishOverlayShown) {
            var totalStudentCount = 0;
            this.props.studentScoreCollection.forEach(function (batchData) {
                totalStudentCount += batchData.scores.length;
            });
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("gradebookView.gradePublishConfirmationMsg")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.publish}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase negative-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.removePublishConfirmation}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    removePublishConfirmation: function () {
        this.setState({
            isPublishOverlayShown: false
        });
    },

    displayPublishConfirmation: function () {
        this.setState({
            isPublishOverlayShown: true
        });
    },

    publish: function () {
        var me = this;
        this.removePublishConfirmation();

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("gradebookView.publishingScoresMsg")
        });
        var publishGradebookOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/publishGradebook/{0}".format(this.props.gradebook.gradebookId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var quizAnalyticData = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.gradebook.setAsPublish();
            }
        });
        publishGradebookOperation.submitRequest();
    }

});
