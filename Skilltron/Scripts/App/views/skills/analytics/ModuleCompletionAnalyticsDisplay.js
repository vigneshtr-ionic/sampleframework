Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.ModuleCompletionAnalyticsDisplay = React.createClass({

    moduleCompletionRateCharts: [],
    colorCodes: ["#4a98ff", "#7c52ff", "#ce54ff", "#55e3c0","#fcbf49"],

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
            moduleCompletionDetails:[],
            isFetched: false,
            isDataAvailabe: false
        }
    },

    componentDidMount: function () {
        this.initializeModuleCompletionChart();
        this.fetchDataForModuleCompletionAnalyticDetails();
    },

    componentWillUnmount: function () {
        if (this.moduleCompletionRateCharts.length > 0) {
            this.moduleCompletionRateCharts.forEach(function (chart) {
                chart.destroy();
            })
        }
    },

    convertSecToMin: function (timeSecs) {
        if(!this.state.isFetched){
            return "..."
        }
        var humanizedDuration = Date.formatToHumanizedText(timeSecs);
        return humanizedDuration.length ? humanizedDuration : "-";
    },
    
    isArtefactsAvailable: function () {
        return this.props?.user?.isArtifactSearchV2Enabled() && this.props?.user?.isArtifactSearchEnabled()
    },

    render: function(){
        var me = this;
        var isDataAvailable = this.state.isFetched && this.state.isDataAvailable;
        var isEmptyData = this.state.isFetched && !this.state.isDataAvailable;
        var completionRates = [], averageTimesSpent = [];

        Skilltron.model.skill.SkillModule.getModuleTypesAndNames().map(function (m, index) {
        // Skip Artefacts for now. Will be included later
            if (m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.OJT) {
                return;
            }

            if (m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT && !me.isArtefactsAvailable()) {
                return;
            }
            var moduleData = (this.state.moduleCompletionDetails.find(function (data) {
                return data.moduleType === m.moduleType;
            }) || {completionPercentage: 0, averageTimeSpent: 0});

            completionRates.push(
                <div className="module-completion-rate" key={"completionRate-" + index}>
                    <div className="module-completion-title">{m.pluralTypeName}</div>
                    <div id={"chart-{0}".format(m.moduleType)} className="module-completion-graph"/>
                    <div className="completion-percent">{"{0}%".format(Math.round(moduleData.completionPercentage))}</div>
                </div>);

            averageTimesSpent.push(
                <div className="engagement-rate-items text-center" key={"timeSpent-" + index}>
                    <div className="time-spent-container" style={{backgroundColor: isDataAvailable?this.colorCodes[index]:"#d8dedf"}}>
                        <div className="time-spent">{this.convertSecToMin(moduleData.averageTimeSpent * 60)}</div>
                    </div>
                    <div className="module-type">{m.pluralTypeName}</div>
                </div>);
        }, this);

        return (
            <div className={"analytics-widget-container analytics-type module-completion-analytics-ctr " + this.props.ctrCls}>
                <div className="panel-title text-center">
                    {S.getLocaleText("skillDetailedView.analytics.moduleCompletionRates.heading")}
                </div>
                <div className={"chartContainer col-xs-12 col-lg-5 {0}".format(isEmptyData?"empty-chart":"")} ref="moduleCompletionRatesChart">
                    <div
                        className="panel-sub-title">{S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatio")}</div>
                    <div>{completionRates}</div>
                </div>
                <div className={"chartContainer col-xs-12 col-lg-7 {0}".format(isEmptyData?"empty-chart":"")} ref="moduleCompletionEngagementChart">
                    <div
                        className="panel-sub-title">{S.getLocaleText("documentActivityView.learnerAnalyticsView.averagetimespent")}
                        <span className="time-spent-rate">({S.getLocaleText("analyticsView.completionRatioAnalytics.secondsPerLearners")})</span>
                    </div>
                    <div className="engagement-rate">{averageTimesSpent}</div>
                </div>
                {isDataAvailable && <div className="analytics-more-button-container">
                    <AppButton buttonLabel={S.getLocaleText("common.showMore")} buttonCls="analytics-more-button"
                            buttonIconCls="icon-more" clickHandler={this.props.onMore}/>
                </div>}
                {isEmptyData && <div className="empty-data-block text-center">
                                {S.getLocaleText("skillDetailedView.analytics.moduleCompletionRates.emptyMessageText")}
                                </div>}
            </div>);

    },

    fetchDataForModuleCompletionAnalyticDetails: function () {
        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/skill/getModulesCompletionDetails?skillId={0}".format(me.props.skillId));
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
        var getModuleCompletionDetails = new Heuristix.AjaxCaller({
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
                var moduleCompletionDetails = JSON.parse(data);

                if (moduleCompletionDetails.length === 0) {
                    me.setState({
                        isFetched: true
                    });
                }else{
                    me.setState({
                        moduleCompletionDetails: moduleCompletionDetails, // This data has averageTimeSpent metrics in Mins
                        isFetched: true,
                        isDataAvailable: true
                    },function(){
                        me.updateModuleCompletionAnaltyics(moduleCompletionDetails);
                    });
                }
            }
        });
        getModuleCompletionDetails.submitRequest();
    },

    updateModuleCompletionAnaltyics: function(moduleCompletionDetails){

        var me = this;
        Skilltron.model.skill.SkillModule.getModuleTypesAndNames().forEach(function (m, index) {
            if (m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.OJT) {
                return;
            }

            if (m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT && !me.isArtefactsAvailable()) {
                return;
            }

            var moduleCompletionRate = (moduleCompletionDetails.find(function (data) {
                return data.moduleType === m.moduleType;
            }) || {completionPercentage: 0}).completionPercentage;
            me.moduleCompletionRateCharts[index].animate(moduleCompletionRate/100, {
                duration: 250,
                step: function (state, circle) {
                    circle.path.setAttribute("stroke", me.colorCodes[index]);
                    circle.setText("");
                }
            });
        })
    },

    initializeModuleCompletionChart: function(){
        var me = this;
        Skilltron.model.skill.SkillModule.getModuleTypesAndNames().forEach(function (m, index) {
            // Skip Artefacts for now. Will be included later
            if (m.moduleType  === Skilltron.model.skill.SkillModule.ModuleTypes.OJT) {
                return;
            }

            if (m.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT && !me.isArtefactsAvailable()) {
                return;
            } 
        
            this.moduleCompletionRateCharts[index] = new ProgressBar.Line("#chart-{0}".format(m.moduleType), {
                color: "#000000",
                strokeWidth: 5,
                trailColor: "#d8dedf",
                trailWidth: 5,
                duration: 500,
                easing: 'easeInOut',
                svgStyle: {
                    height: "20px",
                    strokeLinecap: "round",
                    borderRadius: "50px"
                }
            });
        }, this);
    },

});
