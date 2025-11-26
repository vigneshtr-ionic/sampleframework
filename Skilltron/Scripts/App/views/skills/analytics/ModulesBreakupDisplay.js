Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.ModulesBreakupDisplay = React.createClass({

    moduleBreakUpChart: null,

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
        return {
            isFetched: false,
            isDataAvailable: false
        }
    },
   
    componentDidMount: function () {
        this.moduleBreakUpChart = this.initializeModuleBreakUpChart();
        this.fetchDataForModulesBreakUp(); 
    },

    componentWillUnmount: function () {
        if (this.moduleBreakUpChart) {
            this.moduleBreakUpChart.destroy();
        }
    },

    fetchDataForModulesBreakUp: function () {
        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/skill/getModulesBreakUpDetails?skillId={0}".format(me.props.skillId));
        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Report loading",
            host: window.location.host,
            level: "INFO",
            logSender: "Skill Analytics Report",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                serviceUrl: urlWithParams,
                url: window.location.href,
                reportLevel: "",
                reportPage: 1
            }
        })
        var startTime = new Date();
        var getModulesBreakupDetails = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Report loaded",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "Skill Analytics Report",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        serviceUrl: urlWithParams,
                        url: window.location.href,
                        reportLevel: "",
                        reportPage: 1
                    }
                })
                var modulesBreakUpDetails = JSON.parse(data);
                var anyModulesPresent = modulesBreakUpDetails.some(function (m) {
                    return m.count > 0;
                });
                if(anyModulesPresent){
                    me.setState({
                        isFetched: true,
                        isDataAvailabe: true
                    }, function(){
                        me.updateModuleBreakUp(modulesBreakUpDetails)
                    })
                    
                }else{
                    me.setState({
                        isFetched: true
                    })
                }
            }
        });
        getModulesBreakupDetails.submitRequest();
    },

    render: function(){
        
        var isDataAvailable = this.state.isFetched && this.state.isDataAvailabe;
        var isEmptyData = this.state.isFetched && !this.state.isDataAvailabe;

        return <div className={"analytics-widget-container half-page analytics-type "+ this.props.ctrCls}>
                            <div className="panel-title">
                                {S.getLocaleText("skillDetailedView.analytics.moduleBreakup.heading")}
                            </div>
                            <div className={"chartContainer {0}".format(isEmptyData?"empty-chart":"")} ref="moduleBreakUpChartContainer" />
                            {/* {isDataAvailable && <div className="analytics-more-button-container">
                                <AppButton buttonLabel={S.getLocaleText("common.showMore")} buttonCls="analytics-more-button"
                                        buttonIconCls="icon-more" clickHandler={this.props.onMore}/>
                            </div>} */}
                            {isEmptyData && <div className="empty-data-block text-center">
                                {S.getLocaleText("skillDetailedView.analytics.moduleBreakup.emptyMessageText")}
                                </div>}
                        </div>
    },

    isArtefactsAvailable: function () {
        return this.props?.user?.isArtifactSearchV2Enabled() && this.props?.user?.isArtifactSearchEnabled()
    },

    updateModuleBreakUp: function(modulesBreakUpDetails){
        var chartPoint = [
            {
                name: S.getLocaleText("skillDetailedView.moduletypes.selfpaced_n"),
                y: (modulesBreakUpDetails.find(function (m) {
                    return m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
                }) || { count: 0}).count,
                color: "#4a98ff"
            },
            {
                name: S.getLocaleText("skillDetailedView.moduletypes.live_n"),
                y: (modulesBreakUpDetails.find(function (m) {
                    return m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE;
                }) || { count: 0}).count,
                color: "#7c52ff"
            },
            {
                name: S.getLocaleText("skillDetailedView.moduletypes.moocModule_n"),
                y: (modulesBreakUpDetails.find(function (m) {
                    return m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC;
                }) || { count: 0}).count,
                color: "#ce54ff"
            },
            {
                name: S.getLocaleText("skillDetailedView.moduletypes.classroom_n"),
                y: (modulesBreakUpDetails.find(function (m) {
                    return m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
                }) || { count: 0}).count,
                color: "#55e3c0"
            }
        ];

        if (this.isArtefactsAvailable()) {
                chartPoint.push({
                    name: S.getLocaleText("skillDetailedView.moduletypes.artifact_n"),
                    y: (modulesBreakUpDetails.find(function (m) {
                        return m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT;
                    }) || { count: 0}).count,
                    color: "#fcbf49"
                });
            }

        this.moduleBreakUpChart.update({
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

    initializeModuleBreakUpChart: function () {
        // Build the chart
        var chartEl = ReactDOM.findDOMNode(this.refs.moduleBreakUpChartContainer);

        
        var chartPoint=[
            {
                name: S.getLocaleText("skillDetailedView.moduletypes.selfpaced_n"),
                y: 1,
                color: "#d8dedf"
            },
            {
                name: S.getLocaleText("skillDetailedView.moduletypes.live_n"),
                y: 0,
                color: "#d8dedf"
            },
            {
                name: S.getLocaleText("skillDetailedView.moduletypes.moocModule_n"),
                y: 0,
                color: "#d8dedf"
            },
            {
                name: S.getLocaleText("skillDetailedView.moduletypes.classroom_n"),
                y: 0,
                color: "#d8dedf"
            }
        ]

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
                itemStyle: {
                    color: '#555',
                    fontWeight: 'bold',
                    fontSize: "12px"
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
                        distance: -15,
                        format: "{y}",
                        color: '#fff',
                        allowOverlap: true,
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
