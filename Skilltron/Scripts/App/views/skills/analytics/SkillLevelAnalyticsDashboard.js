Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.SkillLevelAnalyticsDashboard = React.createClass({
    
    propTypes: {
        ctrCls: React.PropTypes.string,
        skill: React.PropTypes.object,
        skillId: React.PropTypes.number.isRequired,
        skillName: React.PropTypes.string,
        userContext: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        breadCrumbRenderer: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            breadCrumbRenderer: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var trainerAnalyticsViewMode = JSON.parse(sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_ANALYTICS_VIEW_MODE));
        return {
            viewState: trainerAnalyticsViewMode || 1, // 1. show analytics dashboard 2. drilldown of module completion rates 3. drilldown of learner activity rates 4. drilldown of modules break up
            selectedModuleForDrillDown: {},
            completionRatioLastUpdatedMessage: ""
        };
    },

    componentDidMount: function () {       
        this.getLastUpdatedTime();   
    },


    render: function(){
        var moduleDetailsAnalyticsOverlay = '';

        if (this.state.viewState !== 1) {
            var headerText = "", detailedListContainer = "";
            if (this.state.viewState === 2) {
                headerText = S.getLocaleText("skillDetailedView.analytics.moduleCompletionRates.drilldownHeading");
                detailedListContainer = (
                    <SkilltronUI.view.admin.CompletionRatioByPrograms user={this.props.user}
                                                                      skillId={this.props.skillId}
                                                                      skillName={this.props.skillName}
                                                                      completionRatioLastUpdatedMessage={this.state.completionRatioLastUpdatedMessage} />);
            } else if (this.state.viewState === 3) {
                headerText = S.getLocaleText("skillDetailedView.analytics.learnerActivityRates.drilldownHeading");
                detailedListContainer = (
                    <SkilltronUI.view.admin.CompletionRatioByUser user={this.props.user}
                                                                  skillId={this.props.skillId}
                                                                  completionRatioLastUpdatedMessage={this.state.completionRatioLastUpdatedMessage}/>);
            }
            else if (this.state.viewState === 4) {
                headerText = S.getLocaleText("skillDetailedView.analytics.moduleBreakup.details.drilldownHeading");
                detailedListContainer = (
                    <SkilltronUI.view.skills.ModulesBreakupDetails user={this.props.user} skillId={this.props.skillId}/>);
            }

            moduleDetailsAnalyticsOverlay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="white-overlay">
                    <div className="overlay-container text-left">
                        <div className="analytics-details-header text-center">
                            <div
                                className="analytics-details-title">{headerText}</div>
                            <AppButton clickHandler={this.hideDetailedView} buttonIconCls="icon-close-delete"
                                       buttonCls="overlay-close"/>
                        </div>
                        {detailedListContainer}
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }

        return (
            <div className={"skill-analytics " + this.props.ctrCls}>
                {this.props.breadCrumbRenderer()}
                
                <div
                    className={"skill-analytics-dashboard col-xs-12 {0}".format(this.state.viewState == 1 ? "" : "overlay-view")}>
                    <Scrollbars>
                    <div>
                    <SkilltronUI.view.skills.ModulesBreakupDisplay ctrCls="col-xs-12 col-md-6 first-row chart-widget"
                                                                   user={this.props.user}
                                                                   skillId={this.props.skillId}
                                                                   onMore={this.showModulesBreakUpDetails}/>

                    <SkilltronUI.view.skills.LearnerActivityRatesDisplay
                        ctrCls="col-xs-12 col-md-6 first-row chart-widget"
                        skillId={this.props.skillId} 
                        onMore={this.showActivityRateDetails}/>

                    <SkilltronUI.view.skills.ModuleCompletionAnalyticsDisplay
                        ctrCls="col-xs-12 chart-widget"
                        skillId={this.props.skillId}
                        user={this.props.user}
                        onMore={this.showDetailedModuleCompletionDetails}/>

                    <SkilltronUI.view.skills.BuzzAnalyticsForSkill ctrCls="col-xs-12 chart-widget"                                                                
                                                                   skillId={this.props.skillId}/>
                    </div>
                    </Scrollbars>
                    {moduleDetailsAnalyticsOverlay}
                </div>
                
            </div>
        );
    },

    updateTrainerAnalyticsViewState: function (viewMode) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_ANALYTICS_VIEW_MODE, viewMode);
    },

    showDetailedModuleCompletionDetails: function () {
        this.setState({
            viewState: 2
        }, function () {
            this.updateTrainerAnalyticsViewState(2);
        });
    },

    showActivityRateDetails: function () {
        this.setState({
            viewState: 3
        }, function () {
            this.updateTrainerAnalyticsViewState(3);
        });
    },

    hideDetailedView: function () {
        this.setState({
            viewState: 1
        }, function () {
            this.updateTrainerAnalyticsViewState(1);
        });
    },

    showModulesBreakUpDetails: function () {
        this.setState({
            viewState: 4
        }, function () {
            this.updateTrainerAnalyticsViewState(4);
        });
    },

    getLastUpdatedTime: function () {
        var me = this;
        var getCompletionRatioLastUpdated = new Heuristix.AjaxCaller({
            serviceUrl:Skilltron.app.AppHelper.getServerUrl("api/admin/getModuleAudienceCopyLastUpdated"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback:function(data){
                var response = JSON.parse(data);
                if(response !== null){
                    var localeTime = moment.utc(response).local().format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                    me.setState({
                        completionRatioLastUpdatedMessage: `${S.getLocaleText("analyticsView.completionRatioAnalytics.lastRefreshedTime").format(localeTime)} ${S.getLocaleText("analyticsView.completionRatioAnalytics.latestDataInfo")}`
                    });
                }
                else{
                    me.setState({
                        completionRatioLastUpdatedMessage: S.getLocaleText("analyticsView.completionRatioAnalytics.lastRefreshedGenericMessage")
                    });
                }

            }
        });
        getCompletionRatioLastUpdated.submitRequest();
    }
});
