Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.LearnerActivityRatesDisplay = React.createClass({
    
    learnerEngagementChart: null,

    propTypes: {
        ctrCls: React.PropTypes.string,
        onMore: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onMore: Utils.emptyFn
        };
    },

    getInitialState: function(){
        return{
            isFetched: false,
            isDataAvailable: false
        }
    },

    componentDidMount: function () {
        this.learnerEngagementChart = this.initializelearnerEngagementChart();
        this.fetchDataForLearnerActivityRates();
    },

    componentWillUnmount: function () {
        if(this.learnerEngagementChart){
            this.learnerEngagementChart.destroy();
        }
    },

    fetchDataForLearnerActivityRates: function(){
        var me = this;
        var getLearnerActivityRates = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getLearnerActivityRates/{0}".format(me.props.skillId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {

                var learnerActivityRates = JSON.parse(data);
                if (learnerActivityRates.activeLearnersCount == 0 &&
                    learnerActivityRates.moderatelyActiveLearnersCount == 0 &&
                    learnerActivityRates.inActiveLearnersCount == 0) {
                        
                    me.setState({
                        isFetched: true
                    });
                } else {
                    me.setState({
                        isFetched: true,
                        isDataAvailable: true
                    },function(){
                        me.updateLearnerActivityRate(learnerActivityRates)
                    });
                }
            }
        });
        getLearnerActivityRates.submitRequest();
    },

    render: function(){

        var isDataAvailable = this.state.isFetched && this.state.isDataAvailable;
        var isEmptyData = this.state.isFetched && !this.state.isDataAvailable;

        return <div className={"analytics-widget-container half-page analytics-type "+ this.props.ctrCls}>
                    <div className="panel-title learner-engagement-title">
                        {S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.heading")}
                    </div>
                    <div className={"chartContainer learner-activity-rate {0}".format(isEmptyData?"empty-chart":"")} ref="learnerEngagementchartContainer" >
                    </div>
                    
                    { isDataAvailable && <div className="analytics-more-button-container">
                        <AppButton buttonLabel={S.getLocaleText("common.showMore")} buttonCls="analytics-more-button"
                                buttonIconCls="icon-more" clickHandler={this.props.onMore}/>
                    </div>}
                    {isEmptyData && <div className="empty-data-block text-center">
                                    {S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.emptyMessageText")}
                                </div>}
                </div>

    },

    getLegendText: function(learnerType, completionPercent){
        return '<div><div class="learner-type">'+learnerType+'</div><div class="completion-percent-text">('+completionPercent+')</div>'+'</div>'
    },

    updateLearnerActivityRate: function(learnerActivityRates){
        var chartPoint = [
            {
                name: this.getLegendText(S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.activeLearners.title"),
                                            S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.activeLearners.description")),
                y: learnerActivityRates.activeLearnersCount,
                color: "#61e473"
            },
            {
                name: this.getLegendText(S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.moderatelyActiveLearners.title"),
                                            S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.moderatelyActiveLearners.description")),
                y: learnerActivityRates.moderatelyActiveLearnersCount,
                color: "#ff7d3e"
            },
            {
                name: this.getLegendText(S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.inactiveLearners.title"),
                                            S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.inactiveLearners.description")),
                y: learnerActivityRates.inActiveLearnersCount,
                color: "#ff4950"
            },
            
        ];
        this.learnerEngagementChart.update({
            plotOptions: {
                series: {
                    point: {
                        events: {
                            legendItemClick: function () {
                                return true; 
                            }
                        }
                    }
                },
                pie:{
                    allowPointSelect: true,
                    cursor: 'pointer',
                    dataLabels:{
                        enabled: true,
                    }
                }
            },
            series:[{
                data: chartPoint,
                enableMouseTracking: true,
                states: {
                    hover: {
                        enabled: true
                    }
                }
            }]
        })
    },

    initializelearnerEngagementChart: function () {
        // Build the chart
        var chartEl = ReactDOM.findDOMNode(this.refs.learnerEngagementchartContainer);

        var chartPoint = [
            {
                name: this.getLegendText(S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.activeLearners.title"),
                                            S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.activeLearners.description")),
                y: 1,
                color: "#d8dedf"
            },
            {
                name: this.getLegendText(S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.moderatelyActiveLearners.title"),
                                            S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.moderatelyActiveLearners.description")),
                y: 0,
                color: "#d8dedf"
            },
            {
                name: this.getLegendText(S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.inactiveLearners.title"),
                                            S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.chartlegend.inactiveLearners.description")),
                y: 0,
                color: "#d8dedf"
            },
            
        ];

        return new Highcharts.Chart({
            chart: {
                plotBackgroundColor: '#fff',
                plotBorderWidth: null,
                plotShadow: false,
                type: 'pie',
                renderTo: chartEl,
                backgroundColor: '#FFF',
                style: {
                    fontFamily: 'inherit'
                }
            },
            exporting: {enabled: false},
            credits: {enabled: false},
            title: {
                text: ''
            },
            tooltip: {
                enabled: false
            },
            legend: {
                layout: 'vertical',
                align: 'right',
                verticalAlign:'middle',
                itemMarginTop: 9,
                itemMarginBottom: 9,
                rtl: Skilltron.app.AppHelper.isRtl(),
                width: 150,
                itemStyle: {
                    color: '#555',
                    fontSize: "12px",
                    fontWeight: 'bold',
                    textOverflow: 'clip',
                    "word-wrap": 'break-word'
                },
                itemHiddenStyle: {
                    "text-decoration": "none",
                    "color": "rgba(0,0,0,.3)"
                },
                useHTML: true
            },
            plotOptions: {
                series: {
                    point: {
                        events: {
                            legendItemClick: function () {
                                return false;
                            }
                        }
                    },
                    states: {
                        inactive: { opacity: 1 }
                    }
                },
                pie: {
                    allowPointSelect: false,
                    borderWidth: 0,
                    size: 180,
                    dataLabels: {
                        enabled: false,
                        allowOverlap: true,
                        distance: -15,
                        format: "{y}",
                        color: '#fff',
                        style: {
                            fontSize: "11px",
                            textShadow: false
                        }
                    },
                    showInLegend: true
                }
            },
            series: [{
                colorByPoint: true,
                data: chartPoint,
                innerSize: "65%",
                enableMouseTracking: false,
                states: {
                    hover: {
                        enabled: false
                    }
                }
            }]
        });
    }

});
