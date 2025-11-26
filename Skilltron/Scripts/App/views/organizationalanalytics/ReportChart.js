Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.ReportChart = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        selectedManagerType: React.PropTypes.number,
        chartCounts: React.PropTypes.object,
        loadingState: React.PropTypes.number,
        labelFormat: React.PropTypes.string,
        maxAxis: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        chartHeading: React.PropTypes.string,
        toolTipTitleValue: React.PropTypes.string,
        onDataSelection: React.PropTypes.func,
        categories: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            labelFormat: '{point.y:.1f}',
            maxAxis: null,
            onDataSelection: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            updateKey: new Date().valueOf(),
            contentChart: null,
            chartData: [
                {
                    name: "direct",
                    color: "#0095c0",
                    data: this.props.chartCounts.direct
                },
                {
                    name: "all",
                    color: "#475ea2",
                    data: this.props.chartCounts.overall
                }],
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        };
    },

    componentDidMount: function () {
        this.plotChart();
    },

    render: function () {
        var iconInfo = (<span className={"info-icon"} data-placement="auto-right" title={this.props.toolTipTitleValue}><AppIcon iconCls="icon-info" /></span>);
        return <div className={"{0} chart-container assessment-chart".format(this.props.ctrCls)}>
            <div className={"chart-heading"}>
                {this.props.chartHeading} {iconInfo}
            </div>
            <div className={"org-chart content-chart"} key={this.state.updateKey}
                 ref="reportChartElement"
                 onClick={this.clickHandler}/>
        </div>
    },

    plotChart: function () {
        var me = this,
        chartEl = ReactDOM.findDOMNode(this.refs.reportChartElement);
        var contentChart = new Highcharts.Chart({
            chart: {
                type: 'column',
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
                visible: false,
                min: 0,
                max: me.props.maxAxis,
                opposite: Skilltron.app.AppHelper.isRtl()
            },
            xAxis: {
                type: 'category',
                categories: this.props.categories,
                labels: {
                    useHTML: true,
                    distance: 5
                },
                lineColor: "#ccd6eb",
                tickColor: "#ccd6eb",
                tickWidth: 1,
                reversed: Skilltron.app.AppHelper.isRtl()
            },
            legend: {
                rtl: Skilltron.app.AppHelper.isRtl(),
                enabled: false,
                useHTML: true
            },
            plotOptions: {
                series: {
                    point: {
                        events: {
                            click: function () {
                                me.props.onDataSelection(this.category , (this.color == "#475ea2" ? 2 : 1));
                            }
                        }
                    },
                    borderWidth: 0,
                    dataLabels: {
                        enabled: true,
                        verticalAlign: 'bottom',
                        format: this.props.labelFormat,
                        style: {
                            textShadow: false
                        },
                        useHTML: true,
                        /*formatter: function () {
                            return '<span style="color:' + this.point.color + '">' + this.point.y + '</span>';
                        }*/
                    },
                    states: {
                        inactive: { opacity: 1 }
                    },
                    cursor: "pointer"
                }
            },
            series: this.state.chartData
        });
        this.setState({
            contentChart: contentChart
        }, function () {
            if (this.props.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
                contentChart.showLoading();
            }
        });
    }
});
