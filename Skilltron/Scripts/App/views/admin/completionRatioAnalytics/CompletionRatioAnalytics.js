Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.CompletionRatioAnalytics = React.createClass({
    // mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
    },

    getInitialState: function () {
        return {
            viewState: 1,
            userDefinedFields: this.props.user.organizationalMetaDataFields,
            completionRatioLastUpdatedMessage:""
        };
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    componentDidMount: function () {
        this.getLastUpdatedTime();
    },

    render: function () {
        var tabs = [
            {
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.tabs.dashboardLabel"),
                data: 1,
                ctrCls: "Feedback dashboard-tab",
                active: this.state.viewState === 1
            },
            {
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.tabs.byLearnerAttributesLabel"),
                data: 2,
                ctrCls: "Feedback attributes-tab",
                active: this.state.viewState === 2,
                disabled: this.state.userDefinedFields.length === 0
            },
            {
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.tabs.byProgramsLabel"),
                data: 3,
                ctrCls: "Feedback program-tab",
                active: this.state.viewState === 3,
                disabled: this.state.userDefinedFields.length === 0
            },
            {
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.tabs.byLearnerLabel"),
                data: 4,
                ctrCls: "Feedback learner-tab",
                active: this.state.viewState === 4,
                disabled: this.state.userDefinedFields.length === 0
            },
            {
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.tabs.byModulesLabel"),
                data: 5,
                ctrCls: "Feedback module-tab",
                active: this.state.viewState === 5,
                disabled: this.state.userDefinedFields.length === 0
            }
        ], renderUI;

        if (this.state.userDefinedFields.length > 0) {
            switch(this.state.viewState) {
                case 2:
                    renderUI = (
                        <Scrollbars className="text-center tab-analytics-ctr ">
                            <SkilltronUI.view.admin.CompletionRatioByUserDefinedFields user={this.props.user} userDefinedFields={this.state.userDefinedFields} completionRatioLastUpdatedMessage={this.state.completionRatioLastUpdatedMessage} />
                        </Scrollbars>
                    );
                    break;
                case 3:
                    renderUI = (
                        <Scrollbars className="text-center tab-analytics-ctr ">
                            <SkilltronUI.view.admin.CompletionRatioByPrograms user={this.props.user} userDefinedFields={this.state.userDefinedFields} completionRatioLastUpdatedMessage={this.state.completionRatioLastUpdatedMessage} isCompletionReport={true} />
                        </Scrollbars>
                    );
                    break;
                case 4:
                    renderUI = (
                        <Scrollbars className="text-center tab-analytics-ctr ">
                            <SkilltronUI.view.admin.CompletionRatioByUser user={this.props.user} userDefinedFields={this.state.userDefinedFields} completionRatioLastUpdatedMessage={this.state.completionRatioLastUpdatedMessage} showClearFilterAlert={false}/>
                        </Scrollbars>
                    );
                    break;
                case 5:
                    renderUI = (<SkilltronUI.view.admin.CompletionRatioByModules user={this.props.user} userDefinedFields={this.state.userDefinedFields} />);
                    break;
                default:
                    renderUI = (<SkilltronUI.view.admin.CompletionRatioAndLevelDetailsView user={this.props.user} userDefinedFields={this.state.userDefinedFields} completionRatioLastUpdatedMessage={this.state.completionRatioLastUpdatedMessage} />);
            }
        }

        return (
            <div className="completion-ratio-analytics">
            <TabbedComponent
        ctrCls="analytics-tabs landing-page-tab-switcher center-tab-switch new-tabs-container center-tab-switch"
        tabs={tabs}
        onTabSelection={this.changeViewState}/>
        {renderUI}
    </div>
    );
    },

    changeViewState: function (tabNumber) {
        this.setState({
            viewState: tabNumber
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
                        completionRatioLastUpdatedMessage: `${S.getLocaleText("analyticsView.completionRatioAnalytics.lastRefreshedTimeConcise").format(localeTime)} ${S.getLocaleText("analyticsView.completionRatioAnalytics.latestDataInfo")}`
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
